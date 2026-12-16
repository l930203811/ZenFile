import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'preferences_service.dart';

/// 单个歌词字/词
class LyricWord {
  final Duration timestamp;
  final String text;

  LyricWord({required this.timestamp, required this.text});

  @override
  String toString() => 'LyricWord(${timestamp.inMilliseconds}ms: "$text")';
}

/// 单行歌词
class LyricLine {
  final Duration timestamp;
  final String text;
  final List<LyricWord>? words;

  LyricLine({
    required this.timestamp,
    required this.text,
    this.words,
  });

  bool get hasWordTimestamps => words != null && words!.isNotEmpty;

  @override
  String toString() => 'LyricLine(${timestamp.inMilliseconds}ms: $text)';
}

/// 时间戳匹配信息
class _TimestampMatch {
  final int start;
  final int end;
  final Duration duration;

  _TimestampMatch(this.start, this.end, this.duration);
}

/// LRC 歌词解析器
/// 支持:
/// - 传统格式: [00:12.34]歌词文本
/// - 多时间戳: [00:12.34][01:23.45]重复歌词
/// - 逐字时间戳(卡拉OK): [00:12.34]这[00:12.56]是[00:12.78]歌词
/// - Enhanced LRC: [00:12.34]<00:12.34>这<00:12.56>是<00:12.78>歌词
/// - 毫秒制逐字(KRC明文变体): [795,4678]你(795,285)离(1080,282)歌词
///   行戳 [起始毫秒,行时长毫秒]，字戳 (起始毫秒,字时长毫秒)；
///   酷狗 KRC 明文 / 汽水音乐等导出的 FLAC/MP3 内嵌歌词常见此格式
/// - 酷我 .lrcx 逐字: [00:57.504]<4080,3540>北<8700,3540>方
///   行戳 [mm:ss.xxx]，字戳 <起点,数值>，起点单位 0.1ms（÷10 为毫秒）
/// - 元数据标签: [ti:], [ar:], [al:], [by:], [offset:]
class LyricParser {
  /// 方括号时间戳: [mm:ss.xx] 或 [mm:ss.xxx]
  static final _bracketTimeRegex =
      RegExp(r'\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]');

  /// 尖括号时间戳: <mm:ss.xx> (Enhanced LRC 逐字格式)
  static final _angleTimeRegex =
      RegExp(r'<(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?>');

  /// 毫秒制行时间戳: [起始毫秒,行时长毫秒]（KRC 明文变体）
  static final _msLineRegex = RegExp(r'\[(\d{1,7}),(\d{1,7})\]');

  /// 毫秒制逐字时间戳: 字(起始毫秒,字时长毫秒)
  static final _msWordRegex = RegExp(r'\((\d{1,7}),(\d{1,7})\)');

  /// 酷我 .lrcx 逐字时间戳: 字<起点,数值>（尖括号 + 数字对，
  /// 与 Enhanced LRC 的 <mm:ss.xx> 天然区分开）。行时间戳是 [mm:ss.xxx]，
  /// 字起点为「相对行首的 0.1 毫秒」（数值 ÷10 才是毫秒，见 parse 注释）；
  /// 第二个数字语义因源文件而异，逐字只用起点。解析后经
  /// [_sanitizeKuwoWords] 做最小边界校正。
  static final _kuwoWordRegex = RegExp(r'<(-?\d{1,8}),(-?\d{1,8})>');

  /// 解析时间戳字符串为 Duration
  static Duration _parseTimeStr(String minutes, String seconds, String? fraction) {
    final mins = int.parse(minutes);
    final secs = int.parse(seconds);
    final fracStr = fraction ?? '0';

    int frac;
    if (fracStr.length == 2) {
      frac = int.parse(fracStr) * 10; // 转为毫秒
    } else if (fracStr.length == 3) {
      frac = int.parse(fracStr);
    } else {
      frac = int.tryParse(fracStr) ?? 0;
    }

    return Duration(minutes: mins, seconds: secs, milliseconds: frac);
  }

  /// 在原始行中查找所有方括号时间戳
  static List<_TimestampMatch> _findAllBracketTimestamps(String line) {
    final result = <_TimestampMatch>[];
    for (final m in _bracketTimeRegex.allMatches(line)) {
      final dur = _parseTimeStr(m.group(1)!, m.group(2)!, m.group(3));
      result.add(_TimestampMatch(m.start, m.end, dur));
    }
    return result;
  }

  /// 在原始行中查找所有尖括号时间戳
  static List<_TimestampMatch> _findAllAngleTimestamps(String line) {
    final result = <_TimestampMatch>[];
    for (final m in _angleTimeRegex.allMatches(line)) {
      final dur = _parseTimeStr(m.group(1)!, m.group(2)!, m.group(3));
      result.add(_TimestampMatch(m.start, m.end, dur));
    }
    return result;
  }

  /// 清理文本中的所有时间戳残留（安全网）
  static final _cleanupBracketRegex = RegExp(r'\[[^\]]*\]');
  static final _cleanupAngleRegex = RegExp(r'<[^>]*>');
  static String _cleanText(String text) {
    return text
        .replaceAll(_cleanupBracketRegex, '')
        .replaceAll(_cleanupAngleRegex, '')
        .trim();
  }

  /// 解析 LRC 文件内容，返回按时间排序的歌词行列表。
  static List<LyricLine> parse(String content) {
    final lines = <LyricLine>[];
    final kuwoLines = <LyricLine>[];
    int offsetMs = 0;

    for (final rawLine in content.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      // 检查 offset 元数据
      final offsetMatch = RegExp(r'\[offset:\s*(-?\d+)\]').firstMatch(line);
      if (offsetMatch != null) {
        offsetMs = int.tryParse(offsetMatch.group(1)!) ?? 0;
        continue;
      }

      // 跳过其他元数据标签
      if (RegExp(r'^\[(ti|ar|al|by|length|re|ve):').hasMatch(line)) {
        continue;
      }

      // 毫秒制逐字格式（KRC 明文变体）: [795,4678]你(795,285)离(1080,282)…
      // 行戳 [起始ms,行时长ms]，字戳 (起始ms,字时长ms)，字文本在字戳之前。
      final msLineMatches = _msLineRegex.allMatches(line).toList();
      if (msLineMatches.isNotEmpty) {
        final lineMs =
            int.parse(msLineMatches.first.group(1)!) + offsetMs;
        final firstStampEnd = msLineMatches.first.end;
        final wordMatches = _msWordRegex
            .allMatches(line)
            .where((w) => w.start >= firstStampEnd)
            .toList();

        if (wordMatches.isNotEmpty) {
          // 逐字行：每段「字戳前的文本」就是该戳对应的词
          final words = <LyricWord>[];
          int prevEnd = firstStampEnd;
          for (final w in wordMatches) {
            if (w.start < prevEnd) continue;
            final wordText = _cleanText(line.substring(prevEnd, w.start));
            prevEnd = w.end;
            if (wordText.isEmpty) continue;
            words.add(LyricWord(
              timestamp: Duration(
                milliseconds: int.parse(w.group(1)!) + offsetMs,
              ),
              text: wordText,
            ));
          }
          // 尾部剩余文本（最后一个字戳之后）：并入最后一个词
          final tail = _cleanText(line.substring(prevEnd));
          if (tail.isNotEmpty && words.isNotEmpty) {
            words[words.length - 1] = LyricWord(
              timestamp: words.last.timestamp,
              text: words.last.text + tail,
            );
          }
          if (words.isEmpty) continue;
          lines.add(LyricLine(
            timestamp: Duration(milliseconds: lineMs),
            text: words.map((w) => w.text).join(),
            words: words,
          ));
        } else {
          // 纯行戳行: [795,4678]歌词文本（无逐字）
          final text = _cleanText(line);
          if (text.isEmpty) continue;
          lines.add(LyricLine(
            timestamp: Duration(milliseconds: lineMs),
            text: text,
          ));
        }
        continue;
      }

      // 查找方括号时间戳
      final bracketTimes = _findAllBracketTimestamps(line);
      if (bracketTimes.isEmpty) continue;

      // 酷我 .lrcx 逐字行: [00:57.504]<4080,3540>北<8700,3540>方…
      // 字戳前置标注其后的字/词，起点相对行时间戳。
      // ⚠️ 单位是关键：酷我 lrcx 字戳的数字是「0.1 毫秒」（百分之一毫秒的十倍），
      // 不是毫秒。实测 7 份真实样本（南方姑娘/成都/不孝有三/春雨里/梦里水乡/
      // 泪海/小小的太阳）中，字戳值 ÷10 后 369/370 行全部落在各自行窗口内且
      // 绝大多数严格递增；若不除直接当毫秒用会放大 10 倍、大面积越界。
      // 早期版本正是因此误判为坏数据而退化成「行内均匀分布」，导致逐字变成
      // 机械均分而非真实时间轴 —— 这里按真实单位还原。
      // ⚠️ 必须用 >=：酷我 lrcx 的第一个字戳标签紧贴行时间戳之后
      //（如 `[00:57.504]<4080,4080>北`，标签 start == 行时间戳 end）。
      // 若用 >，首字戳会被过滤掉 ⇒ 每个字戳标签后的第一个字永远进不了 words，
      // 表现为「每句歌词的第一个字不显示」。
      final kuwoMatches = _kuwoWordRegex
          .allMatches(line)
          .where((m) => m.start >= bracketTimes.last.end)
          .toList();
      if (kuwoMatches.isNotEmpty) {
        final lineMs = bracketTimes.first.duration.inMilliseconds;
        final words = <LyricWord>[];
        for (int i = 0; i < kuwoMatches.length; i++) {
          final m = kuwoMatches[i];
          final textStart = m.end;
          final textEnd = i + 1 < kuwoMatches.length
              ? kuwoMatches[i + 1].start
              : line.length;
          final wordText = _cleanText(line.substring(textStart, textEnd));
          if (wordText.isEmpty) continue;
          words.add(LyricWord(
            timestamp: Duration(
              milliseconds: lineMs +
                  ((int.tryParse(m.group(1)!) ?? 0) / 10).round() +
                  offsetMs,
            ),
            text: wordText,
          ));
        }
        if (words.isNotEmpty) {
          final lyricLine = LyricLine(
            timestamp: Duration(milliseconds: lineMs + offsetMs),
            text: words.map((w) => w.text).join(),
            words: words,
          );
          kuwoLines.add(lyricLine);
          lines.add(lyricLine);
          continue;
        }
        // 字戳存在但没解析出文本 ⇒ 按普通行继续走（下方逻辑会清掉标签）。
      }

      // 查找尖括号时间戳（Enhanced LRC 逐字格式）
      final angleTimes = _findAllAngleTimestamps(line);

      // 纯文本：移除所有时间戳标签（双重清理确保无残留）
      final rawText = _cleanText(line);

      if (rawText.isEmpty) continue;

      // 判断是否是逐字格式
      // Enhanced LRC (有尖括号) 一定是逐字
      // 纯方括号格式需要区分: 逐字 vs 多时间戳行
      //   逐字: [00:01.00]这[00:01.50]是[00:02.00]歌 (时间戳分散在文字中)
      //   多时间戳行: [00:01.00][00:05.00]这是歌词 (时间戳连续在行首)
      bool isWordByWord = false;
      if (angleTimes.isNotEmpty) {
        isWordByWord = true;
      } else if (bracketTimes.length > 1) {
        // 检查相邻方括号时间戳之间是否有文字
        // 如果所有相邻时间戳之间都没有文字，则是多时间戳行（非逐字）
        // 如果有文字，则是逐字格式
        bool hasTextBetweenTimestamps = false;
        for (int i = 0; i < bracketTimes.length - 1; i++) {
          final textBetween = line
              .substring(bracketTimes[i].end, bracketTimes[i + 1].start)
              .trim();
          if (textBetween.isNotEmpty) {
            hasTextBetweenTimestamps = true;
            break;
          }
        }
        isWordByWord = hasTextBetweenTimestamps;
      }

      List<LyricWord>? words;

      if (isWordByWord) {
        if (angleTimes.isNotEmpty) {
          // Enhanced LRC 格式:
          //   标准格式: [mm:ss.xx]行文本<mm:ss.xx>字<mm:ss.xx>字
          //   紧凑格式: [mm:ss.xx]<mm:ss.xx>字<mm:ss.xx>字
          // 从尖括号后提取逐字文本
          words = <LyricWord>[];

          final allTimes = <_TimestampMatch>[
            ...bracketTimes,
            ...angleTimes,
          ]..sort((a, b) => a.start.compareTo(b.start));

          for (int i = 0; i < angleTimes.length; i++) {
            final ts = angleTimes[i];
            int textStart = ts.end;
            int textEnd = line.length;
            for (final t in allTimes) {
              // ⚠️ 必须 >=：零字符间隔的连续标签（`<01:02.670><01:03.030>难`，
              // 气口写法）里前一空标签的 end 恰等于后一标签的 start，用 `>`
              // 会越过后一标签把「难」包进空标签的词里 —— 同一个字产出两份
              // （叠词，「不孝有三」实测）。>= 时相邻标签立即截断：空标签产出
              // 空词被下方跳过，实字标签正常单份。
              if (t.start >= textStart) {
                textEnd = t.start;
                break;
              }
            }
            final wordText = _cleanText(line.substring(textStart, textEnd));
            if (wordText.isNotEmpty) {
              words.add(LyricWord(
                timestamp: Duration(
                  milliseconds: ts.duration.inMilliseconds + offsetMs,
                ),
                text: wordText,
              ));
            }
          }
        } else {
          // 纯方括号逐字格式:
          //   标准逐字: [mm:ss.xx]字[mm:ss.xx]字[mm:ss.xx]字
          //   行文本+逐字混合: [mm:ss.xx]行文本[mm:ss.xx]字[mm:ss.xx]字
          // 对于混合格式：第一个时间戳后如果是完整行文本（长度 > 单字且后续时间戳之间都是单字），
          // 则跳过第一个文本段，从第二个时间戳开始提取逐字。
          words = <LyricWord>[];

          final wordTexts = <String>[];
          for (int i = 0; i < bracketTimes.length; i++) {
            final ts = bracketTimes[i];
            int textStart = ts.end;
            int textEnd = line.length;
            if (i + 1 < bracketTimes.length) {
              textEnd = bracketTimes[i + 1].start;
            }
            final wordText = _cleanText(line.substring(textStart, textEnd));
            wordTexts.add(wordText);
          }

          // 检测是否为"行文本+逐字"混合格式：
          // 第一个文本段长度 > 1，且后续所有文本段长度都 <= 1（或数量上明显是逐字结构）
          bool isMixedFormat = false;
          if (wordTexts.length >= 3 && wordTexts.first.length > 1) {
            final restAllSingleChar = wordTexts
                .skip(1)
                .every((w) => w.length <= 2); // 允许2字符（如英文单词、数字）
            final firstEqualsRestJoined =
                wordTexts.first == wordTexts.skip(1).join('');
            isMixedFormat = restAllSingleChar || firstEqualsRestJoined;
          }

          final startIdx = isMixedFormat ? 1 : 0;
          for (int i = startIdx; i < bracketTimes.length; i++) {
            final wordText = wordTexts[i];
            if (wordText.isNotEmpty) {
              words.add(LyricWord(
                timestamp: Duration(
                  milliseconds: bracketTimes[i].duration.inMilliseconds + offsetMs,
                ),
                text: wordText,
              ));
            }
          }
        }
      }

      // 逐字格式的行文本：从 words 拼接，避免 Enhanced LRC 标准格式
      // 中"行文本+逐字文本"被同时包含在 rawText 里导致叠词
      final lineText = isWordByWord && words != null && words.isNotEmpty
          ? words.map((w) => w.text).join('')
          : rawText;

      // 多时间戳行: 为每个时间戳创建一个 LyricLine（相同文本，不同时间）
      // 逐字格式: 只用第一个时间戳作为行时间戳
      if (isWordByWord) {
        final lyricLine = LyricLine(
          timestamp: Duration(
            milliseconds: bracketTimes.first.duration.inMilliseconds + offsetMs,
          ),
          text: lineText,
          words: words != null && words.isNotEmpty ? words : null,
        );
        _logParsedLine(line, bracketTimes, angleTimes, lineText, lyricLine);
        lines.add(lyricLine);
      } else {
        // 多时间戳行: 每个时间戳生成一行
        for (final ts in bracketTimes) {
          final lyricLine = LyricLine(
            timestamp: Duration(
              milliseconds: ts.duration.inMilliseconds + offsetMs,
            ),
            text: rawText,
            words: null,
          );
          _logParsedLine(line, bracketTimes, angleTimes, rawText, lyricLine);
          lines.add(lyricLine);
        }
      }
    }

    lines.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    _sanitizeKuwoWords(lines, kuwoLines);
    if (kDebugMode) {
      final wordByWordCount = lines.where((l) => l.hasWordTimestamps).length;
      debugPrint('[LrcParse] total=${lines.length} wordByWordLines=$wordByWordCount');
    }
    return lines;
  }

  /// 酷我 .lrcx 逐字时间戳轻量校正。
  ///
  /// 字戳在 parse() 里已按真实单位（0.1ms）换算成相对行首的毫秒，
  /// 绝大多数直接可用。这里只做最小修正，绝不改写真实时间轴：
  /// ① 负数 / 越出窗口起点的个别字 → clamp 进 [0, window)；
  /// ② 重复或不递增的字戳（部分合成文件字戳相同）→ 强制至少 +1ms，
  ///    保证逐字高亮单调推进、不会出现多个字同一帧齐亮。
  /// 仅当窗口本身非法（<=0）这种极端情况才退化为均匀分布兜底。
  static void _sanitizeKuwoWords(
    List<LyricLine> lines,
    List<LyricLine> kuwoLines,
  ) {
    if (kuwoLines.isEmpty) return;
    final kuwoSet = Set<LyricLine>.identity();
    kuwoSet.addAll(kuwoLines);
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (!kuwoSet.contains(line) || !line.hasWordTimestamps) continue;
      final words = line.words!;
      final n = words.length;
      final lineMs = line.timestamp.inMilliseconds;
      // 末行没有「下一行」作窗口终点：取固定兜底与最后字戳的较大者，
      // 避免把本就正常的末行字戳 clamp 掉。
      final lastStamp = words.last.timestamp.inMilliseconds - lineMs;
      final windowEnd = i + 1 < lines.length
          ? lines[i + 1].timestamp.inMilliseconds
          : lineMs + (lastStamp + 1000 > 8000 ? lastStamp + 1000 : 8000);
      final window = windowEnd - lineMs;
      if (window <= 0) continue; // 非法窗口：保留原字戳，不做均分

      final rawStarts = words
          .map((w) => w.timestamp.inMilliseconds - lineMs)
          .toList();
      final starts = List<int>.from(rawStarts);
      var prev = -1;
      for (int k = 0; k < n; k++) {
        var s = starts[k];
        if (s < 0) s = 0;
        if (s > window - 1) s = window - 1;
        if (s <= prev) s = prev + 1;
        // 极端：超出窗口（大量字被后续 +1 顶到窗口外）才整体均分兜底。
        if (s >= window) {
          for (int j = 0; j < n; j++) {
            starts[j] = window * j ~/ n;
          }
          prev = -1;
          break;
        }
        starts[k] = s;
        prev = s;
      }
      lines[i] = LyricLine(
        timestamp: line.timestamp,
        text: line.text,
        words: [
          for (int k = 0; k < n; k++)
            LyricWord(
              timestamp: Duration(milliseconds: lineMs + starts[k]),
              text: words[k].text,
            ),
        ],
      );
    }
  }

  /// 调试日志输出
  static void _logParsedLine(String line, List<_TimestampMatch> bracketTimes,
      List<_TimestampMatch> angleTimes, String rawText, LyricLine lyricLine) {
    if (!kDebugMode) return;
    final displayLine = line.length > 80 ? '${line.substring(0, 80)}...' : line;
    debugPrint('[LrcParse] line="$displayLine"');
    debugPrint('[LrcParse]   brackets=${bracketTimes.length} angles=${angleTimes.length} text="$rawText" wordByWord=${lyricLine.hasWordTimestamps}');
    if (lyricLine.hasWordTimestamps) {
      debugPrint('[LrcParse]   words=${lyricLine.words!.map((w) => '"${w.text}"@${w.timestamp.inMilliseconds}ms').join(', ')}');
    }
  }

  /// 从文件路径加载并解析 LRC 歌词
  static List<LyricLine>? loadFromFile(String lrcPath) {
    try {
      final file = File(lrcPath);
      if (!file.existsSync()) return null;
      final bytes = file.readAsBytesSync();
      String content;
      try {
        content = utf8.decode(bytes);
      } catch (_) {
        try {
          content = const Utf8Decoder(allowMalformed: true).convert(bytes);
        } catch (_) {
          content = systemEncoding.decode(bytes);
        }
      }
      final lines = parse(content);
      return lines.isEmpty ? null : lines;
    } catch (_) {
      return null;
    }
  }

  /// 根据音频文件路径自动查找同名 .lrc 歌词文件
  static ({List<LyricLine> lyrics, String sourcePath})? loadLyricForAudio(String audioPath) {
    try {
      final savedLrcPath = PreferencesService.getLyricMapping(audioPath);
      if (savedLrcPath != null) {
        final lyrics = loadFromFile(savedLrcPath);
        if (lyrics != null) return (lyrics: lyrics, sourcePath: savedLrcPath);
      }
    } catch (_) {}

    final dir = p.dirname(audioPath);
    final baseName = p.basenameWithoutExtension(audioPath);

    for (final ext in ['.lrc', '.LRC', '.lrcx', '.LRCX']) {
      final lrcPath = p.join(dir, '$baseName$ext');
      final lyrics = loadFromFile(lrcPath);
      if (lyrics != null) return (lyrics: lyrics, sourcePath: lrcPath);
    }

    try {
      final directory = Directory(dir);
      if (directory.existsSync()) {
        final baseLower = baseName.toLowerCase();
        for (final entry in directory.listSync(followLinks: false)) {
          if (entry is! File) continue;
          final entryName = p.basename(entry.path);
          final entryExt = p.extension(entryName).toLowerCase();
          if (entryExt != '.lrc' && entryExt != '.lrcx') continue;
          final entryBase = p.basenameWithoutExtension(entryName);
          if (entryBase.toLowerCase() == baseLower) {
            final lyrics = loadFromFile(entry.path);
            if (lyrics != null) return (lyrics: lyrics, sourcePath: entry.path);
          }
        }
      }
    } catch (_) {}

    return null;
  }

  /// 根据音频文件路径自动查找同名 .lrc 歌词文件
  static List<LyricLine>? autoLoadForAudio(String audioPath) {
    return loadLyricForAudio(audioPath)?.lyrics;
  }

  /// 根据当前播放位置找到对应的歌词行索引
  static int findCurrentLineIndex(List<LyricLine> lines, Duration position) {
    if (lines.isEmpty) return -1;
    final posMs = position.inMilliseconds;

    int left = 0;
    int right = lines.length - 1;
    int result = -1;

    while (left <= right) {
      final mid = (left + right) ~/ 2;
      if (lines[mid].timestamp.inMilliseconds <= posMs) {
        result = mid;
        left = mid + 1;
      } else {
        right = mid - 1;
      }
    }

    return result;
  }

  /// 在逐字歌词行中找到当前应该高亮的字索引
  static int findCurrentWordIndex(LyricLine line, Duration position) {
    if (!line.hasWordTimestamps) return -1;

    final posMs = position.inMilliseconds;
    final words = line.words!;

    for (int i = words.length - 1; i >= 0; i--) {
      if (words[i].timestamp.inMilliseconds <= posMs) {
        return i;
      }
    }

    return -1;
  }
}
