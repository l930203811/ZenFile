import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/icon_fonts/broken_icons.dart';
import '../../../providers/file_manager_provider.dart';
import '../../../core/utils.dart';
import '../../../services/app_manager_service.dart';
import '../../../services/file_analyzer_service.dart';
import '../../../services/preferences_service.dart';
import '../media_category_screen.dart';
import '../../../models/media_type.dart';
import 'app_manager_screen.dart';
import 'file_analyzer_panel.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';
import '../../widgets/circled_back_button.dart';

class StorageAnalyzerScreen extends StatefulWidget {
  final String? initialVolumePath;
  const StorageAnalyzerScreen({super.key, this.initialVolumePath});

  @override
  State<StorageAnalyzerScreen> createState() => _StorageAnalyzerScreenState();
}

class _StorageAnalyzerScreenState extends State<StorageAnalyzerScreen> with SingleTickerProviderStateMixin {
  bool _isScanning = true;

  /// 扫描防重入：AppBar 刷新按钮可被连点，且进入页面时会自动后台重扫，
  /// 不拦住会出现两路并发遍历同一棵树。
  bool _scanInFlight = false;

  int _appsSize = 0;
  int _imagesSize = 0;
  int _videosSize = 0;
  int _audioSize = 0;
  int _docsSize = 0;
  int _apkSize = 0;
  int _systemSize = 0;
  int _totalUsedSize = 0;
  int _totalStorageSize = 0;

  final GlobalKey<FileAnalyzerPanelState> _panelKey = GlobalKey<FileAnalyzerPanelState>();

  /// 垃圾清理已并入文件分析器的「垃圾清理」维度（雷达扫描时一并分析），
  /// 这里不再单独维护垃圾体积与清理入口。
  late AnimationController _radialController;

  @override
  void initState() {
    super.initState();
    _radialController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    // 先尝试用上次的扫描结果秒开，再在后台静默重扫校正 ⇒ 关掉应用再进来
    // 不再从零遍历（用户反馈的「每次都花太长时间」）。
    final cached = PreferencesService.getSpaceScanCache();
    if (_isCacheUsable(cached)) {
      _applyCache(cached!);
      _isScanning = false;
      _radialController.forward();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startStorageScan(silent: true);
      });
    } else {
      // ⚠️ 不能在 initState 里同步调 _startStorageScan：其内部 L10n.of(context)
      // 会在 initState 完成前注册 inherited 依赖（dependOnInheritedWidget 断言，
      // debug 红屏）。推迟到首帧后再启动。
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startStorageScan();
      });
    }
  }

  /// 缓存是否可用：路径一致 + 未超过 24 小时。（超时后仍会后台重扫覆盖。）
  bool _isCacheUsable(Map<String, dynamic>? c) {
    if (c == null) return false;
    final path = widget.initialVolumePath ?? '/storage/emulated/0';
    if ((c['path'] as String? ?? '') != path) return false;
    final ts = c['updatedAt'] as int? ?? 0;
    if (ts <= 0) return false;
    final age = DateTime.now().millisecondsSinceEpoch - ts;
    return age < const Duration(hours: 24).inMilliseconds;
  }

  void _applyCache(Map<String, dynamic> c) {
    _appsSize = c['apps'] as int? ?? 0;
    _imagesSize = c['images'] as int? ?? 0;
    _videosSize = c['videos'] as int? ?? 0;
    _audioSize = c['audio'] as int? ?? 0;
    _docsSize = c['docs'] as int? ?? 0;
    _apkSize = c['apks'] as int? ?? 0;
    _systemSize = c['system'] as int? ?? 0;
    _totalUsedSize = c['totalUsed'] as int? ?? 0;
    _totalStorageSize = c['total'] as int? ?? 0;
    _recalcSystemSize();
  }

  void _recalcSystemSize() {
    final classified =
        _imagesSize + _videosSize + _audioSize + _docsSize + _apkSize;
    _systemSize = max(0, _totalUsedSize - classified);
  }

  /// 文件分析器单次扫描同时统计出的分类体积，直接用于刷新总览扇形图。
  void _onAnalyzerSizes(AnalyzerCategorySizes sizes) {
    if (!mounted) return;
    setState(() {
      _imagesSize = sizes.images;
      _videosSize = sizes.videos;
      _audioSize = sizes.audio;
      _docsSize = sizes.docs;
      _apkSize = sizes.apks;
      // _appsSize 是应用总占用（含 /data），与文件分类口径重叠，
      // 不参与扇形图分类求和；系统/其他 = 已用总量 - 上述五类文件体积。
      _systemSize = max(
        0,
        _totalUsedSize -
            (_imagesSize + _videosSize + _audioSize + _docsSize + _apkSize),
      );
    });
    unawaited(
      PreferencesService.saveSpaceScanCache({
        'path': widget.initialVolumePath ?? '/storage/emulated/0',
        'apps': _appsSize,
        'images': _imagesSize,
        'videos': _videosSize,
        'audio': _audioSize,
        'docs': _docsSize,
        'apks': _apkSize,
        'system': _systemSize,
        'totalUsed': _totalUsedSize,
        'total': _totalStorageSize,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      }),
    );
  }

  @override
  void dispose() {
    _radialController.dispose();
    super.dispose();
  }

  /// 执行一次完整扫描。
  ///
  /// [silent] 为 true 时不切到「扫描中」视图（页面上已有缓存数据），
  /// 扫描完成后原地刷新数字，用于「秒开 + 后台校正」。
  Future<void> _startStorageScan({bool silent = false}) async {
    if (!mounted || _scanInFlight) return;
    _scanInFlight = true;
    final provider = context.read<FileManagerProvider>();
    final path = widget.initialVolumePath ?? '/storage/emulated/0';

    if (!silent) {
      setState(() => _isScanning = true);
    }

    try {
      // 1. 实时重取总容量 / 已用容量。
      //    此前这里只读 provider 的内存快照（仅在启动与首页下拉刷新时更新），
      //    所以在本页点刷新按钮永远显示打开应用那一刻的旧值，重启应用才正确。
      try {
        await provider.updateStorageSpace();
      } catch (_) {}
      _totalStorageSize = provider.totalStorageBytes > 0
          ? provider.totalStorageBytes
          : 128 * 1024 * 1024 * 1024;
      _totalUsedSize = provider.usedStorageBytes > 0
          ? provider.usedStorageBytes
          : 84 * 1024 * 1024 * 1024;

      // 2. 应用占用。原生 getInstalledApps 会对每个包做 queryStatsForPackage /
      //    loadLabel / getPackageInfo（逐包 IPC），一次调用已是秒级开销；
      //    这里原先调用两次（includeSystem false + true）⇒ 白跑一遍全部包。
      //    includeSystem:true 的返回已包含全部，直接在 Dart 侧求和即可。
      try {
        final allApps = await AppManagerService.getInstalledApps(
          includeSystem: true,
        );
        int appsSum = 0;
        for (final app in allApps) {
          appsSum += app.apkSize;
        }
        _appsSize = appsSum;
      } catch (_) {
        _appsSize = 0;
      }

      // 3. 分类体积与 9 个分析维度共用「文件分析器」的同一次全盘遍历，
      //    这里不再另起一遍 Directory.list(recursive: true)，避免重复扫盘。
      //    本次仅刷新容量与应用占用，分类体积由 _onAnalyzerSizes 回调更新。
      _recalcSystemSize();

      // 4. 落缓存，供下次进入秒开
      unawaited(
        PreferencesService.saveSpaceScanCache({
          'path': path,
          'apps': _appsSize,
          'images': _imagesSize,
          'videos': _videosSize,
          'audio': _audioSize,
          'docs': _docsSize,
          'apks': _apkSize,
          'system': _systemSize,
          'totalUsed': _totalUsedSize,
          'total': _totalStorageSize,
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
        }),
      );
    } finally {
      _scanInFlight = false;
      if (mounted) {
        setState(() {
          _isScanning = false;
        });
        _radialController.forward(from: 0);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: theme.colorScheme.surface,
        leading: const CircledBackButton(),
        title: Text(
          L10n.of(context).msga22ddaae,
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              unawaited(_startStorageScan(silent: true));
              _panelKey.currentState?.startScan();
            },
            tooltip: L10n.of(context).msgaae779d4,
          ),
        ],
      ),
      // ES 式布局：容量总览在顶部 → 分类明细（可折叠）→ 吸顶的类别 Chip 栏
      // （垃圾清理/大文件/重复文件…，右侧为扫描/重新扫描入口）→ 雷达扫描卡片
      // → 分析结果。雷达卡片位于类别栏下方，扫描完成后整块消失。
      // 一次扫描同时产出全部维度，切换 Chip 不再重扫。
      body: FileAnalyzerPanel(
        key: _panelKey,
        initialVolumePath: widget.initialVolumePath,
        overviewBuilder: (ctx) => _buildOverviewCard(ctx),
        headerBuilder: (ctx) => _buildCategoryDetails(ctx),
        onSizesChanged: _onAnalyzerSizes,
        onDataChanged: () => unawaited(_startStorageScan(silent: true)),
      ),
    );
  }

  /// ES 式「总分析」卡片：环形占比 + 六类图例 + 可用/已用容量。
  Widget _buildOverviewCard(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = L10n.of(context);
    final usedPercent = _totalStorageSize > 0
        ? (_totalUsedSize / _totalStorageSize) * 100
        : 0.0;
    final freeSize = max(0, _totalStorageSize - _totalUsedSize);
    // 与圆环扇形严格一一对应：绿色「安装包」取真实 .apk 体积，
    // 应用总占用（含 /data）不再冒充安装包，归入「系统/其他」。
    final legend = <(String, int, Color)>[
      (l10n.cat_images, _imagesSize, const Color(0xFF38BDF8)),
      (l10n.cat_documents, _docsSize, const Color(0xFFFACC15)),
      (l10n.cat_audios, _audioSize, const Color(0xFFFB7185)),
      (l10n.msg03070d08, _apkSize, const Color(0xFF4ADE80)),
      (l10n.cat_videos, _videosSize, const Color(0xFF94A3B8)),
      (l10n.msgc8d9e0f1, _systemSize, const Color(0xFFCBD5E1)),
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                l10n.msga5e5bf71,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.initialVolumePath ?? '/storage/emulated/0',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.textTheme.bodySmall?.color
                        ?.withValues(alpha: 0.5),
                  ),
                ),
              ),
              if (_isScanning)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 100,
                height: 100,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _radialController,
                      builder: (context, child) {
                        return CustomPaint(
                          size: const Size(100, 100),
                          painter: StorageRadialPainter(
                            apks: _apkSize,
                            images: _imagesSize,
                            videos: _videosSize,
                            audio: _audioSize,
                            docs: _docsSize,
                            system: _systemSize,
                            total: _totalStorageSize,
                            animationVal: _radialController.value,
                            isDark: theme.brightness == Brightness.dark,
                          ),
                        );
                      },
                    ),
                    Text(
                      '${usedPercent.toStringAsFixed(0)}%',
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var row = 0; row < 3; row++) ...[
                      if (row > 0) const SizedBox(height: 6),
                      Row(
                        children: [
                          for (var col = 0; col < 2; col++) ...[
                            if (col > 0) const SizedBox(width: 8),
                            Expanded(
                              child: _buildLegendItem(
                                theme,
                                legend[row * 2 + col],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.msgf5a6b7c8(FileUtils.formatBytes(freeSize, 2)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.textTheme.bodySmall?.color
                        ?.withValues(alpha: 0.55),
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  l10n.msga6b7c8d9(
                    FileUtils.formatBytes(_totalUsedSize, 2),
                    usedPercent.toStringAsFixed(1),
                  ),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.textTheme.bodySmall?.color
                        ?.withValues(alpha: 0.55),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 图例两行排布（类别名 + 体积右对齐），绝不因宽度不足被省略号截断。
  Widget _buildLegendItem(ThemeData theme, (String, int, Color) entry) {
    final (label, bytes, color) = entry;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          FileUtils.formatBytes(bytes, 1),
          maxLines: 1,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.95),
          ),
        ),
      ],
    );
  }

  /// 分类明细（可折叠）：默认收起，展开后列出各分类体积并可跳转分类页。
  Widget _buildCategoryDetails(BuildContext context) {
    final l10n = L10n.of(context);
    return _CollapsibleSection(
      title: l10n.msg652be256,
      child: Column(
        children: [
          _buildCategoryCard(
            context: context,
            title: l10n.cat_apps,
            size: _appsSize,
            color: const Color(0xFF4ADE80),
            icon: Broken.mobile,
            theme: Theme.of(context),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AppManagerScreen()),
              );
            },
          ),
          _buildCategoryCard(
            context: context,
            title: l10n.cat_images,
            size: _imagesSize,
            color: const Color(0xFF38BDF8),
            icon: Broken.image,
            theme: Theme.of(context),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MediaCategoryScreen(mediaType: MediaType.images),
                ),
              );
            },
          ),
          _buildCategoryCard(
            context: context,
            title: l10n.cat_videos,
            size: _videosSize,
            color: const Color(0xFF94A3B8),
            icon: Broken.video,
            theme: Theme.of(context),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MediaCategoryScreen(mediaType: MediaType.videos),
                ),
              );
            },
          ),
          _buildCategoryCard(
            context: context,
            title: l10n.cat_audios,
            size: _audioSize,
            color: const Color(0xFFFB7185),
            icon: Broken.music,
            theme: Theme.of(context),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MediaCategoryScreen(mediaType: MediaType.audios),
                ),
              );
            },
          ),
          _buildCategoryCard(
            context: context,
            title: l10n.cat_documents,
            size: _docsSize,
            color: const Color(0xFFFACC15),
            icon: Broken.document,
            theme: Theme.of(context),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MediaCategoryScreen(mediaType: MediaType.documents),
                ),
              );
            },
          ),
          _buildCategoryCard(
            context: context,
            title: l10n.msgc8d9e0f1,
            size: _systemSize,
            color: const Color(0xFFCBD5E1),
            icon: Broken.category_2,
            theme: Theme.of(context),
            onTap: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryCard({
    required BuildContext context,
    required String title,
    required int size,
    required Color color,
    required IconData icon,
    required ThemeData theme,
    required VoidCallback onTap,
  }) {
    final l10n = L10n.of(context);
    final double proportion = _totalStorageSize > 0 ? (size / _totalStorageSize) : 0.0;
    final String percentStr = (proportion * 100).toStringAsFixed(1);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.06)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                        ),
                        Text(
                          FileUtils.formatBytes(size, 2),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: proportion,
                        backgroundColor: color.withValues(alpha: 0.1),
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                        minHeight: 5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.msgb7c8d9e0(percentStr),
                      style: TextStyle(
                        color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.5),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              if (title != L10n.of(context).msgc8d9e0f1) ...[
                const SizedBox(width: 12),
                Icon(
                  Broken.arrow_right_3,
                  size: 16,
                  color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.4),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class StorageRadialPainter extends CustomPainter {
  final int apks;
  final int images;
  final int videos;
  final int audio;
  final int docs;
  final int system;
  final int total;
  final double animationVal;
  final bool isDark;

  StorageRadialPainter({
    required this.apks,
    required this.images,
    required this.videos,
    required this.audio,
    required this.docs,
    required this.system,
    required this.total,
    required this.animationVal,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double center = size.width / 2;
    final double radius = min(size.width, size.height) / 2 - 8;
    final Rect rect = Rect.fromCircle(center: Offset(center, center), radius: radius);

    // 底圈表示「可用空间」；上方彩色扇形按各分类占总容量比例绘制，
    // 全部彩色段之和 = 中心显示的总占用率（如 88%），颜色与图例严格一一对应。
    final Paint trackPaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.07)
          : Colors.black.withValues(alpha: 0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13;

    canvas.drawCircle(Offset(center, center), radius, trackPaint);

    if (total <= 0) return;

    final double factor = animationVal * 2 * pi;
    const double gap = 0.018;
    double startAngle = -pi / 2;

    void drawSegment(int segmentSize, Color color) {
      if (segmentSize <= 0) return;
      final double rawSweep = (segmentSize / total) * factor;
      if (rawSweep <= 0.001) return;
      final double g = rawSweep > gap * 3 ? gap * animationVal : 0;
      final Paint segmentPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(rect, startAngle + g, rawSweep - g * 2, false, segmentPaint);
      startAngle += rawSweep;
    }

    // 与 _buildOverviewCard 的图例顺序/配色完全一致。
    drawSegment(images, const Color(0xFF38BDF8));
    drawSegment(docs, const Color(0xFFFACC15));
    drawSegment(audio, const Color(0xFFFB7185));
    drawSegment(apks, const Color(0xFF4ADE80));
    drawSegment(videos, const Color(0xFF94A3B8));
    drawSegment(system, const Color(0xFFCBD5E1));
  }

  @override
  bool shouldRepaint(covariant StorageRadialPainter oldDelegate) {
    return oldDelegate.animationVal != animationVal ||
        oldDelegate.apks != apks ||
        oldDelegate.images != images ||
        oldDelegate.videos != videos ||
        oldDelegate.audio != audio ||
        oldDelegate.docs != docs ||
        oldDelegate.system != system ||
        oldDelegate.total != total ||
        oldDelegate.isDark != isDark;
  }
}

/// 通用折叠区块：标题行可点击展开/收起内容（默认收起）。
class _CollapsibleSection extends StatefulWidget {
  final String title;
  final Widget child;

  const _CollapsibleSection({required this.title, required this.child});

  @override
  State<_CollapsibleSection> createState() => _CollapsibleSectionState();
}

class _CollapsibleSectionState extends State<_CollapsibleSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.6),
                  ),
                ],
              ),
            ),
          ),
          if (_expanded) ...[
            Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.08)),
            widget.child,
          ],
        ],
      ),
    );
  }
}
