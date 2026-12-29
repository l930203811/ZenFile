import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:provider/provider.dart';
import '../../../providers/media_provider.dart';
import '../../../services/media_thumbnail_service.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';

class AudioArtworkCache {
  static final Map<int, Uint8List?> _cache = {};
  static final Map<int, Future<Uint8List?>> _pending = {};

  /// 按本地文件路径读取音频**内嵌封面**（不依赖 MediaStore id）。
  ///
  /// 用于两类此前拿不到封面的场景：
  /// 1. 从文件管理器 / 快传直接打开、未被媒体库收录的音频（id 不可靠）；
  /// 2. 播放页的模糊背景（需要字节，而不是 MediaStore 的 Uri）。
  ///
  /// remote:// / http(s) / content:// 一律跳过：原生解码只认真实本地文件，
  /// 对这些路径调用只会白跑一次 MethodChannel。
  static final Map<String, Uint8List?> _pathCache = {};
  static final Map<String, Future<Uint8List?>> _pathPending = {};

  static Future<Uint8List?> getArtworkByPath(String path) {
    if (path.isEmpty ||
        path.startsWith('remote://') ||
        path.startsWith('http://') ||
        path.startsWith('https://') ||
        path.startsWith('content://')) {
      return Future.value(null);
    }
    if (_pathCache.containsKey(path)) return Future.value(_pathCache[path]);
    final pending = _pathPending[path];
    if (pending != null) return pending;
    final future = _loadArtworkBytes(path);
    _pathPending[path] = future;
    return future.then((bytes) {
      _pathCache[path] = bytes;
      _pathPending.remove(path);
      return bytes;
    }).catchError((Object _) {
      // 读失败也缓存 null，避免切歌来回时反复触发原生解码。
      _pathCache[path] = null;
      _pathPending.remove(path);
      return null;
    });
  }

  /// 加载封面字节：原生提取优先，FLAC / OGG 由 Dart 解析兜底。
  ///
  /// 为什么需要 Dart 兜底：Android 提取器对 FLAC PICTURE 块 / OGG 的
  /// `METADATA_BLOCK_PICTURE` 支持残缺，且部分 ROM 在 `setDataSource`
  /// 阶段就抛异常——原生链路在开头就失败时，容器解析兜底根本执行不到。
  /// 这里用 dart:io 直接解析容器元数据，不依赖提取器行为，稳定可靠。
  static Future<Uint8List?> _loadArtworkBytes(String path) async {
    final native = await MediaThumbnailService.generateAudioThumbnail(path);
    if (native != null) return native;
    final lower = path.toLowerCase();
    if (lower.endsWith('.flac')) return _parseFlacPicture(path);
    if (lower.endsWith('.ogg') || lower.endsWith('.opus')) {
      return _parseOggPicture(path);
    }
    if (lower.endsWith('.wav')) return _parseWavPicture(path);
    return null;
  }

  /// 解析 FLAC 内嵌封面：遍历头部 metadata blocks，取 PICTURE(type=6) 块。
  /// 只读元数据区（几十 KB），按需 seek，不搬运整段音频数据。
  static Future<Uint8List?> _parseFlacPicture(String path) async {
    final RandomAccessFile raf;
    try {
      raf = File(path).openSync();
    } catch (_) {
      return null;
    }
    try {
      final magic = raf.readSync(4);
      const fLaC = [0x66, 0x4C, 0x61, 0x43]; // "fLaC"
      if (magic.length < 4) return null;
      for (var i = 0; i < 4; i++) {
        if (magic[i] != fLaC[i]) return null;
      }
      while (true) {
        final header = raf.readSync(4);
        if (header.length < 4) return null;
        final isLast = (header[0] & 0x80) != 0;
        final type = header[0] & 0x7F;
        final len = (header[1] << 16) | (header[2] << 8) | header[3];
        if (len <= 0 || len > 64 * 1024 * 1024) return null;
        if (type == 6) {
          // PICTURE 块：直接读入并解析（一般只有几十 KB）。
          final body = raf.readSync(len);
          if (body.length < len) return null;
          final pic = _parseFlacPictureBody(body);
          if (pic != null) return pic;
        } else {
          // 其它块 seek 跳过，不载入内存。
          raf.setPositionSync(raf.positionSync() + len);
        }
        if (isLast) break;
      }
      return null;
    } catch (_) {
      return null;
    } finally {
      try {
        raf.closeSync();
      } catch (_) {}
    }
  }

  /// 从 FLAC PICTURE block body 提取图片字节。
  /// body 结构：pictureType(4) / mimeLen(4) / mime / descLen(4) / desc /
  /// width(4) / height(4) / depth(4) / colors(4) / imgLen(4) / 图片数据。
  static Uint8List? _parseFlacPictureBody(Uint8List body) {
    int off = 0;
    int be32() {
      if (off + 4 > body.length) throw const FormatException('truncated');
      final v = (body[off] << 24) |
          (body[off + 1] << 16) |
          (body[off + 2] << 8) |
          body[off + 3];
      off += 4;
      return v;
    }

    try {
      be32(); // pictureType（首个 PICTURE 块直接采用，绝大多数文件只有一个）
      final mimeLen = be32();
      off += mimeLen;
      final descLen = be32();
      off += descLen;
      off += 16; // width / height / depth / colors
      final imgLen = be32();
      if (imgLen <= 0 || off + imgLen > body.length) return null;
      return Uint8List.sublistView(body, off, off + imgLen);
    } catch (_) {
      return null;
    }
  }

  /// OGG / Opus：在头部窗口内搜 `METADATA_BLOCK_PICTURE=<base64>`。
  /// 尽力而为（不重构跨页数据）；Ogg 页会把长包切开，失败时返回 null。
  static Future<Uint8List?> _parseOggPicture(String path) async {
    try {
      final f = File(path);
      final size = f.lengthSync();
      if (size < 32) return null;
      final raf = f.openSync();
      try {
        final head = raf.readSync(size < 1048576 ? size : 1048576);
        const key = 'METADATA_BLOCK_PICTURE=';
        final s = latin1.decode(head);
        final i = s.indexOf(key);
        if (i < 0) return null;
        var e = i + key.length;
        while (e < s.length &&
            s[e] != '\n' &&
            s[e] != '\r' &&
            s.codeUnitAt(e) != 0) {
          e++;
        }
        final b64 = s.substring(i + key.length, e).trim();
        if (b64.isEmpty) return null;
        final pic = base64.decode(b64);
        if (pic.length < 32) return null;
        return _parseFlacPictureBody(pic);
      } finally {
        try {
          raf.closeSync();
        } catch (_) {}
      }
    } catch (_) {
      return null;
    }
  }

  /// WAV 内嵌封面：解析 RIFF/WAVE 容器里的 `id3 ` chunk（ID3v2 APIC 帧）。
  ///
  /// WAV 本身没有图片块，Mp3tag / Foobar2000 等通常把 ID3v2 标签整个塞进一个
  /// `id3 ` chunk；Android 原生 MediaExtractor 对 WAV 的 id3 chunk 支持不一致，
  /// 故按 RIFF 结构自行解析，只读元数据区，不搬运整段音频数据。
  static Future<Uint8List?> _parseWavPicture(String path) async {
    final RandomAccessFile raf;
    try {
      raf = File(path).openSync();
    } catch (_) {
      return null;
    }
    try {
      final head = raf.readSync(12);
      if (head.length < 12) return null;
      if (ascii.decode(head.sublist(0, 4)) != 'RIFF' ||
          ascii.decode(head.sublist(8, 12)) != 'WAVE') {
        return null;
      }
      final fileLen = raf.lengthSync();
      while (raf.positionSync() + 8 <= fileLen) {
        final chunkHead = raf.readSync(8);
        if (chunkHead.length < 8) break;
        final fourCC = ascii.decode(chunkHead.sublist(0, 4));
        final size = chunkHead[4] |
            (chunkHead[5] << 8) |
            (chunkHead[6] << 16) |
            (chunkHead[7] << 24);
        final dataStart = raf.positionSync();
        if ((fourCC == 'id3 ' || fourCC == 'ID3 ') &&
            size > 0 &&
            size <= 8 * 1024 * 1024) {
          final tag = raf.readSync(size);
          if (tag.length < size) return null;
          final pic = _parseId3v2Apic(tag);
          if (pic != null) return pic;
        }
        final next = dataStart + size + (size.isOdd ? 1 : 0);
        if (next <= dataStart || next > fileLen) break;
        raf.setPositionSync(next);
      }
      return null;
    } catch (_) {
      return null;
    } finally {
      try {
        raf.closeSync();
      } catch (_) {}
    }
  }

  /// 从 ID3v2.3 / v2.4 标签中取第一个 APIC（内嵌封面）帧的图片字节。
  static Uint8List? _parseId3v2Apic(Uint8List tag) {
    if (tag.length < 10 || ascii.decode(tag.sublist(0, 3)) != 'ID3') {
      return null;
    }
    final major = tag[3];
    if (major != 3 && major != 4) return null;
    final flags = tag[4];
    final tagSize = _synchsafe32(tag, 6);
    if (tagSize <= 0) return null;
    var end = 10 + tagSize;
    if (end > tag.length) end = tag.length;
    var off = 10;
    // 扩展头（0x40 标志）：前 4 字节 synchsafe 含自身长度。
    if ((flags & 0x40) != 0 && off + 4 <= end) {
      final extSize = _synchsafe32(tag, off);
      if (extSize < 4) return null;
      off += extSize;
    }
    // 全局 unsynchronisation（0xFF 0x00 → 0xFF），v2.3 常见。
    final body = (flags & 0x80) != 0
        ? _deUnsync(Uint8List.sublistView(tag, off, end))
        : Uint8List.sublistView(tag, off, end);
    var p = 0;
    while (p + 10 <= body.length) {
      final id = ascii.decode(body.sublist(p, p + 4));
      if (id.isEmpty || id.codeUnitAt(0) == 0) break; // padding
      final frameSize =
          major == 4 ? _synchsafe32(body, p + 4) : _be32(body, p + 4);
      if (frameSize <= 0 || p + 10 + frameSize > body.length) break;
      final frame = Uint8List.sublistView(body, p + 10, p + 10 + frameSize);
      if (id == 'APIC') {
        final pic = _parseApicFrame(frame);
        if (pic != null) return pic;
      }
      p += 10 + frameSize;
    }
    return null;
  }

  static int _be32(Uint8List b, int o) =>
      (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];

  static int _synchsafe32(Uint8List b, int o) =>
      ((b[o] & 0x7F) << 21) |
      ((b[o + 1] & 0x7F) << 14) |
      ((b[o + 2] & 0x7F) << 7) |
      (b[o + 3] & 0x7F);

  static Uint8List _deUnsync(Uint8List src) {
    final out = <int>[];
    for (var i = 0; i < src.length; i++) {
      out.add(src[i]);
      if (src[i] == 0xFF && i + 1 < src.length && src[i + 1] == 0x00) i++;
    }
    return Uint8List.fromList(out);
  }

  /// APIC 帧：encoding(1) / mime(以 0 结尾) / picType(1) / desc(以 0 结尾) / 图片。
  static Uint8List? _parseApicFrame(Uint8List frame) {
    if (frame.length < 8) return null;
    final enc = frame[0];
    final unit = (enc == 1 || enc == 2) ? 2 : 1;
    int skipTerminated(int pos) {
      while (pos + unit <= frame.length) {
        var allZero = true;
        for (var k = 0; k < unit; k++) {
          if (frame[pos + k] != 0) allZero = false;
        }
        if (allZero) return pos + unit;
        pos += unit;
      }
      return -1;
    }

    final afterMime = skipTerminated(1);
    if (afterMime < 0 || afterMime + 1 > frame.length) return null;
    final afterDesc = skipTerminated(afterMime + 1); // +1 = pictureType
    if (afterDesc < 0 || afterDesc >= frame.length) return null;
    return Uint8List.sublistView(frame, afterDesc);
  }

  static Future<Uint8List?> getArtwork(int audioId) async {
    if (_cache.containsKey(audioId)) return _cache[audioId];
    if (_pending.containsKey(audioId)) return _pending[audioId];

    final audioQuery = OnAudioQuery();
    final future = audioQuery.queryArtwork(
      audioId,
      ArtworkType.AUDIO,
      size: 600,
      quality: 100,
    );
    _pending[audioId] = future;
    try {
      final data = await future;
      final usable = (data != null && data.isNotEmpty) ? data : null;
      // ⚠️ 空字节数组不能缓存成「有效封面」：on_audio_query 在部分 ROM /
      // Android 17 上无封面时返回 0 字节数组（而非 null）。若缓存它，播放页
      // 缓存命中分支只判 null 就会拿空数组去 Image.memory → 显示默认图标，
      // 而后台通知链路判了 isNotEmpty 会走 path 兜底 → 出现「前台全丢、后台正常」。
      // 统一按 null 缓存，让调用方都走按路径读内嵌封面的兜底。
      _cache[audioId] = usable;
      _pending.remove(audioId);
      return usable;
    } catch (_) {
      _pending.remove(audioId);
      return null;
    }
  }
}

class AudioArtworkWidget extends StatefulWidget {
  final int audioId;
  final String? audioPath;
  final Color accentColor;
  final bool isPlaying;
  final VoidCallback? onDoubleTap;
  final VoidCallback? onLongPress;

  /// 封面尺寸上限（逻辑像素）。播放页在「单行歌词」模式下，按视口高度减去
  /// 歌词槽与下方信息区后传入，避免封面恒按宽度取 360dp 而与标题/歌手重叠。
  /// null = 沿用原来的按宽高较小者自适应（横屏/其它布局）。
  final double? maxSize;

  /// 是否让封面横向铺满可用宽度（竖屏单行歌词模式）。
  /// true 时封面宽度 = 父级可用宽度，高度 = min(可用宽度, maxSize)，
  /// 配合 BoxFit.cover 居中裁剪，消除左右留白且不压住下方信息区。
  /// false（默认）= 正方形封面，横屏/沉浸态沿用原逻辑。
  final bool fillWidth;

  const AudioArtworkWidget({
    super.key,
    required this.audioId,
    this.audioPath,
    required this.accentColor,
    required this.isPlaying,
    this.onDoubleTap,
    this.onLongPress,
    this.maxSize,
    this.fillWidth = false,
  });

  @override
  State<AudioArtworkWidget> createState() => _AudioArtworkWidgetState();
}

class _AudioArtworkWidgetState extends State<AudioArtworkWidget>
    with SingleTickerProviderStateMixin {
  double _tiltX = 0.0;
  double _tiltY = 0.0;
  late AnimationController _revertController;
  late Animation<double> _revertAnimX;
  late Animation<double> _revertAnimY;

  Uint8List? _artworkBytes;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _revertController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _loadArtwork();
  }

  @override
  void didUpdateWidget(covariant AudioArtworkWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.audioId != widget.audioId || oldWidget.audioPath != widget.audioPath) {
      _loadArtwork();
    }
  }

  Future<void> _loadArtwork() async {
    int resolvedId = widget.audioId;

    if (widget.audioPath != null) {
      try {
        final mediaProvider = Provider.of<MediaProvider>(context, listen: false);
        final match = mediaProvider.audios.cast<SongModel?>().firstWhere(
          (s) => s?.data == widget.audioPath,
          orElse: () => null,
        );
        if (match != null) {
          resolvedId = match.id;
        }
      } catch (_) {}

      if (resolvedId == widget.audioId && (resolvedId <= 100 || resolvedId == 0)) {
        try {
          final songs = await OnAudioQuery().querySongs(
            sortType: null,
            orderType: OrderType.ASC_OR_SMALLER,
            uriType: UriType.EXTERNAL,
            ignoreCase: true,
          );
          for (final s in songs) {
            if (s.data == widget.audioPath) {
              resolvedId = s.id;
              break;
            }
          }
        } catch (_) {}
      }
    }

    Uint8List? data;
    if (resolvedId != 0) {
      final cached = AudioArtworkCache._cache[resolvedId];
      if (cached != null && cached.isNotEmpty) {
        if (mounted) {
          setState(() {
            _artworkBytes = cached;
            _isLoading = false;
          });
        }
        return;
      }
      if (mounted) setState(() => _isLoading = true);
      data = await AudioArtworkCache.getArtwork(resolvedId);
    }
    // MediaStore 侧拿不到封面（文件未被媒体库收录 / 记录里没有内嵌图）时，
    // 按真实路径直接读内嵌封面兜底 —— 与锁屏 / 通知栏同一条路径链路，
    // FLAC / OGG 等提取器读不出的格式也由这里的容器解析兜底覆盖。
    if ((data == null || data.isEmpty) &&
        widget.audioPath != null &&
        widget.audioPath!.isNotEmpty) {
      data = await AudioArtworkCache.getArtworkByPath(widget.audioPath!);
    }
    if (mounted) {
      setState(() {
        _artworkBytes = data;
        _isLoading = false;
      });
    }
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_revertController.isAnimating) _revertController.stop();
    setState(() {
      _tiltX += details.delta.dy * -0.005;
      _tiltY += details.delta.dx * 0.005;
      _tiltX = _tiltX.clamp(-0.2, 0.2);
      _tiltY = _tiltY.clamp(-0.2, 0.2);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    _revertAnimX = Tween<double>(begin: _tiltX, end: 0.0).animate(
      CurvedAnimation(parent: _revertController, curve: Curves.easeOutBack),
    );
    _revertAnimY = Tween<double>(begin: _tiltY, end: 0.0).animate(
      CurvedAnimation(parent: _revertController, curve: Curves.easeOutBack),
    );
    _revertController.addListener(_revertListener);
    _revertController.forward(from: 0);
  }

  void _revertListener() {
    if (!mounted) return;
    setState(() {
      _tiltX = _revertAnimX.value;
      _tiltY = _revertAnimY.value;
    });
  }

  @override
  void dispose() {
    _revertController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 使用 LayoutBuilder 获取父级约束，同时考虑宽度和高度
    // 横屏时可用高度较小，封面尺寸应按高度计算避免溢出
    return LayoutBuilder(
      builder: (context, constraints) {
        final availW = constraints.maxWidth;
        final availH = constraints.maxHeight;
        // 高度上限：单行歌词模式下父级把「视口高 − 歌词槽 − 信息区」传入，
        // 防止封面溢出压住标题/歌手行。下限 120：极端矮屏也留可见封面。
        final cap = widget.maxSize;
        double heightCap;
        if (cap != null && cap > 0) {
          heightCap = cap < 120.0 ? 120.0 : cap;
        } else {
          // 取宽高较小者作为基准（横屏/沉浸态的正方形封面）：高 ~400 → 340。
          final base = availW < availH ? availW : availH;
          heightCap = (base * 0.85).clamp(180.0, 360.0);
        }

        // 铺满模式（竖屏单行歌词）：宽度铺满可用宽度、消除左右留白；高度取
        // min(可用宽度, 高度上限) 保证不压下方信息区，BoxFit.cover 居中裁剪不变形。
        // 正方形模式（横屏/沉浸态）：宽高都取高度上限，行为与原来一致。
        final double artW;
        final double artH;
        if (widget.fillWidth && availW.isFinite && availW > 0) {
          artW = availW;
          final h = artW < heightCap ? artW : heightCap;
          artH = h < 120.0 ? 120.0 : h;
        } else {
          artW = heightCap;
          artH = heightCap;
        }

        return GestureDetector(
          onPanUpdate: _onPanUpdate,
          onPanEnd: _onPanEnd,
          onDoubleTap: widget.onDoubleTap,
          onLongPress: widget.onLongPress,
          child: AnimatedScale(
            scale: widget.isPlaying ? 1.02 : 0.98,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutBack,
            child: Transform(
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.001)
                ..rotateX(_tiltX)
                ..rotateY(_tiltY),
              alignment: Alignment.center,
              child: Container(
                width: artW,
                height: artH,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: widget.accentColor.withValues(alpha: widget.isPlaying ? 0.35 : 0.15),
                      blurRadius: 40,
                      spreadRadius: 8,
                      offset: const Offset(0, 16),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 20,
                      spreadRadius: 2,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Container(
                    color: widget.accentColor.withValues(alpha: 0.12),
                    child: _isLoading
                        ? Center(
                            child: CircularProgressIndicator(
                              color: widget.accentColor,
                              strokeWidth: 2,
                            ),
                          )
                        : _artworkBytes != null
                            ? Image.memory(
                                _artworkBytes!,
                                fit: BoxFit.cover,
                                width: artW,
                                height: artH,
                                gaplessPlayback: true,
                                errorBuilder: (context, error, stackTrace) => _defaultArtworkIcon(artH),
                              )
                            : _defaultArtworkIcon(artH),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _defaultArtworkIcon(double size) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.music_note_rounded, size: size * 0.3, color: widget.accentColor.withValues(alpha: 0.8)),
          const SizedBox(height: 12),
          Text(
            L10n.of(context).msg5bf1fb72,
            style: TextStyle(
               color: widget.accentColor.withValues(alpha: 0.6),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
