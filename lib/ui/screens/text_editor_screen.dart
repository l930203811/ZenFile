import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import '../../services/preferences_service.dart';
import 'package:provider/provider.dart';
import 'package:charset/charset.dart';
import '../../core/icon_fonts/broken_icons.dart';
import '../../core/restricted_path_variant.dart';
import '../../providers/file_manager_provider.dart';
import 'html_viewer_screen.dart';
import 'markdown_viewer_screen.dart';
import '../../services/intent_handler_service.dart';
import '../../services/root_shizuku_service.dart';
import 'internal_file_picker_screen.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';

class CodeTextEditingController extends TextEditingController {
  String language;
  bool isDark;
  double fontSize;

  // Caching variables for high performance scrolling
  String? _lastParsedText;
  String? _lastParsedLanguage;
  bool? _lastParsedIsDark;
  double? _lastParsedFontSize;
  TextSpan? _lastParsedSpan;

  CodeTextEditingController({
    this.language = 'plain',
    this.isDark = true,
    this.fontSize = 14.0,
    super.text,
  });

  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style, required bool withComposing}) {
    final defaultStyle = style ?? TextStyle(fontFamily: 'monospace', fontSize: fontSize, height: 1.45);
    
    // Bypasses highlighting for large files to guarantee buttery smooth 60fps/120fps scrolling and editing
    final isTooLargeForHighlight = text.length > 50000;
    final effectiveLanguage = isTooLargeForHighlight ? 'plain' : language;

    if (effectiveLanguage == 'plain' || text.isEmpty) {
      return TextSpan(text: text, style: defaultStyle);
    }

    // Cache hit: immediately return cached span during scrolling/selection/caret blink
    if (text == _lastParsedText &&
        effectiveLanguage == _lastParsedLanguage &&
        isDark == _lastParsedIsDark &&
        fontSize == _lastParsedFontSize &&
        _lastParsedSpan != null) {
      return _lastParsedSpan!;
    }

    final commentColor = isDark ? const Color(0xFF7F848E) : const Color(0xFF808080);
    final stringColor = isDark ? const Color(0xFF98C379) : const Color(0xFF008000);
    final keywordColor = isDark ? const Color(0xFFC678DD) : const Color(0xFF0000FF);
    final numberColor = isDark ? const Color(0xFFD19A66) : const Color(0xFFFF8C00);
    final tagColor = isDark ? const Color(0xFF61AFEF) : const Color(0xFF008080);
    final attrColor = isDark ? const Color(0xFFE5C07B) : const Color(0xFFA52A2A);

    RegExp regExp;
    if (effectiveLanguage == 'html' || effectiveLanguage == 'xml') {
      regExp = RegExp(
        r'(?<comment><!--[\s\S]*?-->)|(?<string>"[^"]*"|\x27[^\x27]*\x27)|(?<tag><\/?[\w\-_:]+)|(?<attr>\b[\w\-_:]+)(?=\s*=)',
        multiLine: true,
      );
    } else if (effectiveLanguage == 'json') {
      regExp = RegExp(
        r'(?<string>"[^"]*")|(?<number>\b-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?\b)|(?<keyword>\b(?:true|false|null)\b)',
        multiLine: true,
      );
    } else {
      regExp = RegExp(
        r'(?<comment>\/\*[\s\S]*?\*\/|\/\/.*$|#.*$)|(?<string>"[^"\\]*(?:\\.[^"\\]*)*"|\x27[^\x27\\]*(?:\\.[^\x27\\]*)*\x27)|(?<number>\b\d+(?:\.\d+)?\b)|(?<keyword>\b(?:class|import|package|void|public|private|protected|static|final|const|let|var|function|def|return|if|elif|else|while|for|switch|case|break|continue|true|false|null|new|this|super|extends|implements|async|await|override)\b|\B\.(?:class|super|source|field|method|end method|registers|param|local|line)\b)',
        multiLine: true,
      );
    }

    final matches = regExp.allMatches(text);
    final spans = <TextSpan>[];
    int lastEnd = 0;

    String? getGroup(RegExpMatch m, String name) {
      try {
        if (m.groupNames.contains(name)) {
          return m.namedGroup(name);
        }
      } catch (_) {}
      return null;
    }

    for (final m in matches) {
      if (m.start > lastEnd) {
        spans.add(TextSpan(text: text.substring(lastEnd, m.start), style: defaultStyle));
      }

      TextStyle tokenStyle = defaultStyle;
      if (getGroup(m, 'comment') != null) {
        tokenStyle = defaultStyle.copyWith(color: commentColor, fontStyle: FontStyle.italic);
      } else if (getGroup(m, 'string') != null) {
        tokenStyle = defaultStyle.copyWith(color: stringColor);
      } else if (getGroup(m, 'keyword') != null) {
        tokenStyle = defaultStyle.copyWith(color: keywordColor, fontWeight: FontWeight.bold);
      } else if (getGroup(m, 'number') != null) {
        tokenStyle = defaultStyle.copyWith(color: numberColor);
      } else if (getGroup(m, 'tag') != null) {
        tokenStyle = defaultStyle.copyWith(color: tagColor, fontWeight: FontWeight.bold);
      } else if (getGroup(m, 'attr') != null) {
        tokenStyle = defaultStyle.copyWith(color: attrColor);
      }

      spans.add(TextSpan(text: m.group(0), style: tokenStyle));
      lastEnd = m.end;
    }

    if (lastEnd < text.length) {
      spans.add(TextSpan(text: text.substring(lastEnd), style: defaultStyle));
    }

    final resultSpan = TextSpan(children: spans);
    
    // Save to cache
    _lastParsedText = text;
    _lastParsedLanguage = effectiveLanguage;
    _lastParsedIsDark = isDark;
    _lastParsedFontSize = fontSize;
    _lastParsedSpan = resultSpan;

    return resultSpan;
  }
}

class TextEditorScreen extends StatefulWidget {
  /// 文本文件路径；为 null 时打开空编辑器（可从顶部加号按钮新建或导入文本文件）。
  final String? filePath;

  const TextEditorScreen({super.key, this.filePath});

  @override
  State<TextEditorScreen> createState() => _TextEditorScreenState();
}

class _TextEditorScreenState extends State<TextEditorScreen> {
  late CodeTextEditingController _controller;
  final ScrollController _textScrollController = ScrollController();
  final ScrollController _lineScrollController = ScrollController();

  final TextEditingController _findController = TextEditingController();
  final TextEditingController _replaceController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isModified = false;

  bool _showFindReplace = false;
  bool _wordWrap = PreferencesService.getEditorWordWrap();
  /// 打开文档**永远是查看（只读）模式**。
  ///
  /// 曾经把上次会话的编辑/阅读模式持久化到 `editor_read_only`，结果用户只想
  /// 扫一眼文档，打开就是可编辑状态，随手一划就改了内容（还有还原不回去的风险）。
  /// 现在固定从只读进入，要改必须**主动**点右上角锁按钮切到编辑模式。
  bool _readOnly = true;
  bool _showLineNumbers = PreferencesService.getEditorShowLineNumbers();
  String _selectedLanguage = 'auto'; // auto, plain, html, xml, json, dart, java, js, python, cpp, css, smali, markdown
  int _currentLineCount = 1;

  double _fontSize = 14.0;
  double _baseFontSize = 14.0;
  bool _zoomLocked = false;

  final List<String> _history = [];
  final List<String> _redoHistory = [];
  Timer? _debounceTimer;

  final List<String> _quickSymbols = [
    '\t', '{', '}', '[', ']', '(', ')', '<', '>', '/', '\\', '=', '"', '\x27', ':', ';', ',', '.', '+', '-', '*', '&', '|', '!'
  ];

  late String _currentFilePath;

  @override
  void initState() {
    super.initState();
    // Normalize path to collapse double slashes（空编辑器时路径为空串）
    final rawPath = widget.filePath ?? '';
    String norm = rawPath.replaceAll(RegExp(r'/+'), '/');
    if (rawPath.startsWith('/') && !norm.startsWith('/')) {
      norm = '/$norm';
    }
    _currentFilePath = norm;

    _controller = CodeTextEditingController(fontSize: _fontSize);
    _detectLanguage();
    
    _textScrollController.addListener(() {
      if (_lineScrollController.hasClients && _textScrollController.hasClients) {
        final offset = _textScrollController.offset;
        if (_lineScrollController.offset != offset) {
          _lineScrollController.jumpTo(offset);
        }
      }
    });

    _controller.addListener(_onTextChanged);
    _loadFile();
  }

  void _detectLanguage() {
    final ext = p.extension(_currentFilePath).toLowerCase();
    switch (ext) {
      case '.html':
      case '.htm':
        _selectedLanguage = 'html';
        break;
      case '.xml':
        _selectedLanguage = 'xml';
        break;
      case '.json':
        _selectedLanguage = 'json';
        break;
      case '.dart':
        _selectedLanguage = 'dart';
        break;
      case '.java':
        _selectedLanguage = 'java';
        break;
      case '.js':
      case '.ts':
        _selectedLanguage = 'js';
        break;
      case '.py':
        _selectedLanguage = 'python';
        break;
      case '.cpp':
      case '.c':
      case '.h':
        _selectedLanguage = 'cpp';
        break;
      case '.css':
        _selectedLanguage = 'css';
        break;
      case '.smali':
        _selectedLanguage = 'smali';
        break;
      case '.md':
        _selectedLanguage = 'markdown';
        break;
      default:
        _selectedLanguage = 'plain';
        break;
    }
    _controller.language = _selectedLanguage;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.isDark = Theme.of(context).brightness == Brightness.dark;
  }

  void _onTextChanged() {
    if (_isLoading) return;
    final int newLines = _controller.text.split('\n').length;
    if (newLines != _currentLineCount) {
      _currentLineCount = newLines;
      if (mounted) setState(() {});
    }

    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), () {
      if (_history.isEmpty || _history.last != _controller.text) {
        _history.add(_controller.text);
        if (_history.length > 50) _history.removeAt(0); // Max 50 undo steps
        _redoHistory.clear();
      }
      if (!_isModified && mounted) {
        setState(() {
          _isModified = true;
        });
      }
    });
  }

  void _undo() {
    if (_history.length > 1) {
      final current = _history.removeLast();
      _redoHistory.add(current);
      final previous = _history.last;
      
      _controller.removeListener(_onTextChanged);
      _controller.text = previous;
      _currentLineCount = previous.split('\n').length;
      _controller.selection = TextSelection.collapsed(offset: previous.length);
      _controller.addListener(_onTextChanged);
      setState(() {});
    }
  }

  void _redo() {
    if (_redoHistory.isNotEmpty) {
      final next = _redoHistory.removeLast();
      _history.add(next);
      
      _controller.removeListener(_onTextChanged);
      _controller.text = next;
      _currentLineCount = next.split('\n').length;
      _controller.selection = TextSelection.collapsed(offset: next.length);
      _controller.addListener(_onTextChanged);
      setState(() {});
    }
  }

  /// 文本编辑器能安全打开的文件上限。超过后整文件 readAsBytes + 全量解码 +
  /// 单 TextField 文本布局会烧死 UI 线程导致 ANR。
  ///
  /// 历史值为 10MB，但 issue #113（3.9.6）的 ANR tombstone 显示主线程在 libapp.so
  /// 里持续 realloc/memcpy——单个 TextField 渲染上百万字符时，文本换行布局本身就是
  /// O(n) 且极重，即使跳过语法高亮（>5 万字符已跳过）仍会卡死 5 秒触发 ANR。
  /// 降到 2MB：约 200 万字符以内仍流畅；超过则拒绝并提示改用外部查看器，
  /// 避免"打开就卡顿闪退"。
  static const int _maxTextFileBytes = 2 * 1024 * 1024;

  /// 读文件前若干字节做二进制嗅探：NUL 字节占比超阈值即判定为二进制。
  /// 二进制当文本解码会产生海量乱码，塞进编辑器同样卡死，必须提前拦下。
  static bool _looksBinary(List<int> head) {
    if (head.isEmpty) return false;
    int nul = 0;
    for (final b in head) {
      if (b == 0) nul++;
    }
    return nul / head.length > 0.05;
  }

  /// 无法用文本编辑器打开时：弹提示并退回上一页，绝不进入加载/渲染流程。
  void _rejectAndPop() {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(L10n.of(context).ui_text_editor_unopenable)),
      );
      Navigator.of(context).pop();
    }
  }

  Future<void> _loadFile() async {
    if (_currentFilePath.isEmpty) {
      // 空编辑器（「新建文本」入口）：没有文件可读，本来就是要写东西，
      // 因此不受「打开文档一律只读」的约束。
      // 这里在首帧之前调用，直接改字段即可（setState 在 initState 阶段无意义）。
      _isLoading = false;
      _readOnly = false;
      return;
    }
    try {
      final provider = context.read<FileManagerProvider>();

      // ── 大小 / 二进制防线（issue #84）──
      // 在整文件读入内存之前先 stat 大小；超限直接拒绝，避免大文件卡死。
      // 受限路径走 shell 通道 stat，普通路径直接 File.stat。
      final isRestricted = provider.isRestrictedPath(_currentFilePath);
      int? fileSize;
      try {
        if (isRestricted) {
          final item = await RootShizukuService.statItem(
            _currentFilePath,
            useRoot: provider.useRootMode,
          );
          fileSize = item?.size;
        } else {
          final f = File(_currentFilePath);
          if (await f.exists()) fileSize = await f.length();
        }
      } catch (_) {}
      if (fileSize != null && fileSize > _maxTextFileBytes) {
        _rejectAndPop();
        return;
      }

      // 二进制嗅探：读前 4KB，含大量 NUL 即拒绝。
      // 普通路径直接流式读 head；受限路径在下面拷到临时文件后再嗅探。
      if (!isRestricted) {
        try {
          final head = await File(_currentFilePath).openRead().take(4096).first;
          if (_looksBinary(head)) {
            _rejectAndPop();
            return;
          }
        } catch (_) {}
      }
      String content;
      if (provider.isRestrictedPath(_currentFilePath)) {
        final tempDir = Directory('/storage/emulated/0/.nfile_temp');
        if (!tempDir.existsSync()) {
          tempDir.createSync(recursive: true);
        }
        final tempFile = File(p.join(tempDir.path, 'temp_read_${DateTime.now().millisecondsSinceEpoch}.txt'));
        var shellCopied = false;
        try {
          await RootShizukuService.copyItem(_currentFilePath, tempFile.path, useRoot: provider.useRootMode);
          shellCopied = tempFile.existsSync();
        } catch (e) {
          debugPrint('Shell/SAF read failed for restricted file: $e');
        }
        // shell/SAF 通道不可用或失败时，回退零宽字符变体直拷（Dart IO）。
        if (!shellCopied) {
          await tryCopyViaRestrictedVariants(_currentFilePath, tempFile.path);
        }
        // 受限路径的二进制嗅探：刚才跳过，这里在临时文件上补做。
        if (await tempFile.exists()) {
          final head = await tempFile.openRead().take(4096).first;
          if (_looksBinary(head)) {
            try { await tempFile.delete(); } catch (_) {}
            _rejectAndPop();
            return;
          }
        }
        content = _decodeBytesWithFallback(await tempFile.readAsBytes());
        try {
          await tempFile.delete();
        } catch (_) {}
      } else {
        final file = File(_currentFilePath);
        content = _decodeBytesWithFallback(await file.readAsBytes());
      }
      
      _controller.removeListener(_onTextChanged);
      _controller.text = content;
      _currentLineCount = content.split('\n').length;
      _history.add(content);
      _controller.addListener(_onTextChanged);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.of(context).e20(e))));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// 尝试多种编码解码字节，优先 UTF-8，回退到 GBK/GB18030，最后 Latin1
  static String _decodeBytesWithFallback(List<int> bytes) {
    try {
      return utf8.decode(bytes, allowMalformed: false);
    } catch (_) {}
    try {
      final content = utf8.decode(bytes, allowMalformed: true);
      // 逐字符计数替代 '\uFFFD'.allMatches()：后者对整段字符串做正则扫描并
      // 产生大量 match 对象，百万字符时明显拖慢主线程（issue #113 ANR）。
      var replacementCount = 0;
      for (int i = 0; i < content.length; i++) {
        if (content.codeUnitAt(i) == 0xFFFD) replacementCount++;
      }
      if (replacementCount <= bytes.length * 0.01) return content;
    } catch (_) {}
    try {
      final decoded = gbk.decode(bytes);
      if (decoded.isNotEmpty) return decoded;
    } catch (_) {}
    return const Latin1Decoder().convert(bytes);
  }

  Future<void> _saveFile() async {
    if (_currentFilePath.isEmpty) {
      // 空编辑器没有可写路径：走"另存为"选择保存位置
      await _saveAsFile();
      return;
    }
    setState(() => _isSaving = true);
    try {
      final provider = context.read<FileManagerProvider>();
      if (provider.isRestrictedPath(_currentFilePath)) {
        final tempDir = Directory('/storage/emulated/0/.nfile_temp');
        if (!tempDir.existsSync()) {
          tempDir.createSync(recursive: true);
        }
        final tempFile = File(p.join(tempDir.path, 'temp_save_${DateTime.now().millisecondsSinceEpoch}.txt'));
        await tempFile.writeAsString(_controller.text);
        var saved = false;
        try {
          await RootShizukuService.copyItem(tempFile.path, _currentFilePath, useRoot: provider.useRootMode);
          saved = true;
        } catch (e) {
          debugPrint('Shell/SAF write failed for restricted file: $e');
        }
        // shell/SAF 通道不可用或失败时，回退零宽字符变体直写（Dart IO）。
        if (!saved) {
          saved = await tryWriteViaRestrictedVariants(tempFile.path, _currentFilePath);
        }
        if (!saved) {
          // 两条通道都失败：抛出由外层 catch 提示，不假装保存成功。
          throw Exception('Failed to save restricted file: $_currentFilePath');
        }
        try {
          await tempFile.delete();
        } catch (_) {}
      } else {
        final file = File(_currentFilePath);
        await file.writeAsString(_controller.text);
      }

      try {
        if (mounted) {
          context.read<FileManagerProvider>().updateFileInList(_currentFilePath);
        }
      } catch (_) {}

      if (IntentHandlerService.isIncomingCacheFile(_currentFilePath)) {
        final success = await IntentHandlerService.saveContentUriFile(_currentFilePath, _controller.text);
        if (!success) {
          throw Exception("Failed to save changes back to external storage.");
        }
      }

      if (mounted) {
        setState(() => _isModified = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.of(context).msg24c6ab0f)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.of(context).e9(e))));
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  /// 从文件选择器导入一个文本文件到当前编辑器（空编辑器的主要打开方式）。
  Future<void> _importFile() async {
    final paths = await InternalFilePickerScreen.show(
      context,
      rootPath: _currentFilePath.isEmpty
          ? context.read<FileManagerProvider>().rootPath
          : p.dirname(_currentFilePath),
    );
    if (paths == null || paths.isEmpty || !mounted) return;
    final newPath = paths.first;
    setState(() {
      _currentFilePath = newPath;
      _isModified = false;
      _history.clear();
      _redoHistory.clear();
    });
    _detectLanguage();
    await _loadFile();
  }

  Future<void> _createNewFile() async {
    final currentDir = p.dirname(_currentFilePath);
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final newPath = p.join(currentDir, 'untitled_$timestamp.txt');

    try {
      final file = File(newPath);
      await file.writeAsString('');
      if (mounted) {
        _controller.removeListener(_onTextChanged);
        setState(() {
          _currentFilePath = newPath;
          _controller.text = '';
          _currentLineCount = 1;
          _isModified = false;
          _history.clear();
          _redoHistory.clear();
          _history.add('');
          // 新建空文件是「要开始写」，直接进入编辑模式；显示偏好（换行 / 行号）
          // 保持用户既有设置，不因新建文件被重置。
          _readOnly = false;
          _selectedLanguage = 'plain';
          _controller.language = 'plain';
        });
        _controller.addListener(_onTextChanged);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(L10n.of(context).ui_new_txt)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _saveAsFile() async {
    try {
      // 弹窗让用户选择保存目录（空编辑器默认从根目录选）
      final selectedDir = await InternalFilePickerScreen.show(
        context,
        rootPath: _currentFilePath.isEmpty
            ? context.read<FileManagerProvider>().rootPath
            : p.dirname(_currentFilePath),
        pickDirectory: true,
      );
      if (selectedDir == null || selectedDir.isEmpty || !mounted) return;

      final destDir = selectedDir.first;
      final defaultName = _currentFilePath.isEmpty
          ? 'untitled'
          : p.basenameWithoutExtension(_currentFilePath);

      // 弹窗让用户输入文件名
      final fileNameController = TextEditingController(text: defaultName);
      final fileName = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(L10n.of(context).ui_save_as),
          content: TextField(
            controller: fileNameController,
            autofocus: true,
            decoration: InputDecoration(
              labelText: L10n.of(context).ui_file_name,
              hintText: defaultName,
              suffixText: '.txt',
            ),
            onSubmitted: (value) => Navigator.pop(ctx, value.trim()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(L10n.of(context).ui_cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, fileNameController.text.trim()),
              child: Text(L10n.of(context).ui_confirm),
            ),
          ],
        ),
      );
      fileNameController.dispose();

      if (fileName == null || fileName.isEmpty || !mounted) return;

      var newPath = p.join(destDir, '$fileName.txt');

      // 如果目标文件已存在，自动重命名
      int counter = 1;
      while (File(newPath).existsSync()) {
        newPath = p.join(destDir, '$fileName($counter).txt');
        counter++;
      }

      final provider = context.read<FileManagerProvider>();
      if (provider.isRestrictedPath(newPath)) {
        final tempDir = Directory('/storage/emulated/0/.nfile_temp');
        if (!tempDir.existsSync()) {
          tempDir.createSync(recursive: true);
        }
        final tempFile = File(p.join(tempDir.path, 'temp_saveas_${DateTime.now().millisecondsSinceEpoch}.txt'));
        await tempFile.writeAsString(_controller.text);
        await RootShizukuService.copyItem(tempFile.path, newPath, useRoot: provider.useRootMode);
        try {
          await tempFile.delete();
        } catch (_) {}
      } else {
        final file = File(newPath);
        await file.writeAsString(_controller.text);
      }

      if (mounted) {
        setState(() {
          _currentFilePath = newPath;
          _isModified = false;
        });
        try {
          context.read<FileManagerProvider>().updateFileInList(newPath);
        } catch (_) {}
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${L10n.of(context).ui_save_as}: $destDir')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  void _insertSymbol(String symbol) {
    if (_readOnly) return;
    final text = _controller.text;
    final selection = _controller.selection;
    if (selection.isValid) {
      final newText = text.replaceRange(selection.start, selection.end, symbol);
      final newOffset = selection.start + symbol.length;
      _controller.text = newText;
      _controller.selection = TextSelection.collapsed(offset: newOffset);
    } else {
      _controller.text = text + symbol;
      _controller.selection = TextSelection.collapsed(offset: _controller.text.length);
    }
  }

  void _findNext() {
    final query = _findController.text;
    if (query.isEmpty) return;
    final text = _controller.text;
    final start = _controller.selection.end;
    int idx = text.indexOf(query, start);
    if (idx == -1) idx = text.indexOf(query, 0); // Wrap around
    if (idx != -1) {
      _controller.selection = TextSelection(baseOffset: idx, extentOffset: idx + query.length);
    }
  }

  void _replace() {
    if (_readOnly) return;
    final query = _findController.text;
    final replacement = _replaceController.text;
    if (query.isEmpty) return;
    final selection = _controller.selection;
    if (selection.isValid && _controller.text.substring(selection.start, selection.end) == query) {
      final text = _controller.text;
      final newText = text.replaceRange(selection.start, selection.end, replacement);
      _controller.text = newText;
      _controller.selection = TextSelection.collapsed(offset: selection.start + replacement.length);
      _findNext();
    } else {
      _findNext();
    }
  }

  void _replaceAll() {
    if (_readOnly) return;
    final query = _findController.text;
    final replacement = _replaceController.text;
    if (query.isEmpty) return;
    final text = _controller.text;
    final count = query.allMatches(text).length;
    if (count > 0) {
      _controller.text = text.replaceAll(query, replacement);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.of(context).count3(count))));
    }
  }

  void _showSyntaxPicker() {
    final languages = [
      {'key': 'plain', 'name': L10n.of(context).msgffb01e5b},
      {'key': 'html', 'name': 'HTML'},
      {'key': 'xml', 'name': 'XML'},
      {'key': 'json', 'name': 'JSON'},
      {'key': 'dart', 'name': 'Dart'},
      {'key': 'java', 'name': 'Java'},
      {'key': 'js', 'name': 'JavaScript / TS'},
      {'key': 'python', 'name': 'Python'},
      {'key': 'cpp', 'name': 'C / C++'},
      {'key': 'css', 'name': 'CSS'},
      {'key': 'smali', 'name': 'Smali'},
      {'key': 'markdown', 'name': 'Markdown'},
    ];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(L10n.of(context).msg7902d9c0, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                itemCount: languages.length,
                itemBuilder: (context, index) {
                  final lang = languages[index];
                  final isSelected = lang['key'] == _selectedLanguage;
                  return ListTile(
                    title: Text(lang['name']!),
                    trailing: isSelected ? Icon(Broken.tick_circle, color: Theme.of(context).colorScheme.primary) : null,
                    onTap: () {
                      setState(() {
                        _selectedLanguage = lang['key']!;
                        _controller.language = lang['key']!;
                      });
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _controller.dispose();
    _textScrollController.dispose();
    _lineScrollController.dispose();
    _findController.dispose();
    _replaceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lineCount = _currentLineCount;
    final bool isKeyboardVisible = MediaQuery.of(context).viewInsets.bottom > 0;

    final lowerPath = _currentFilePath.toLowerCase();
    final isHtml = lowerPath.endsWith('.html') || lowerPath.endsWith('.htm');
    final isMd = lowerPath.endsWith('.md') || lowerPath.endsWith('.markdown');

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _currentFilePath.isEmpty
                  ? L10n.of(context).ui_new_txt
                  : p.basename(_currentFilePath),
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              '$_selectedLanguage • $lineCount ${L10n.of(context).msg_editor_lines}${_isModified ? ' (${L10n.of(context).msg_editor_modified})' : ''}',
              style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          const SizedBox(width: 12),
          IconButton(
            icon: const Icon(Broken.rotate_left),
            tooltip: L10n.of(context).ui_undo,
            onPressed: _history.length > 1 ? _undo : null,
          ),
          IconButton(
            icon: const Icon(Broken.rotate_right_1),
            tooltip: L10n.of(context).ui_redo,
            onPressed: _redoHistory.isNotEmpty ? _redo : null,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Broken.add_circle),
            tooltip: L10n.of(context).ui_new_txt,
            onSelected: (value) async {
              if (value == 'new') {
                await _createNewFile();
              } else if (value == 'import') {
                await _importFile();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'new',
                child: Row(
                  children: [
                    const Icon(Broken.add_square, size: 18),
                    const SizedBox(width: 12),
                    Text(L10n.of(context).ui_text_editor_new_file),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'import',
                child: Row(
                  children: [
                    const Icon(Broken.import, size: 18),
                    const SizedBox(width: 12),
                    Text(L10n.of(context).ui_text_editor_import),
                  ],
                ),
              ),
            ],
          ),
          IconButton(
            icon: Icon(_readOnly ? Broken.edit : Broken.lock_1),
            tooltip: _readOnly ? L10n.of(context).msg349ab61d : L10n.of(context).msg96f0ad7d,
            onPressed: () {
              // ⚠️ 只切换模式本身：
              // - 不再把模式写回偏好（下次打开一律只读）；
              // - 不再连带改「自动换行 / 显示行号」—— 这两项是用户自己的显示
              //   偏好（默认换行开、行号关），只在三点菜单里显式切换时才落盘，
              //   否则切一次模式就把用户的设置冲掉了。
              setState(() => _readOnly = !_readOnly);
            },
          ),
          IconButton(
            icon: Icon(_showFindReplace ? Broken.search_zoom_out : Broken.search_normal),
            tooltip: L10n.of(context).msgc856a077,
            onPressed: () => setState(() => _showFindReplace = !_showFindReplace),
          ),
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            PopupMenuButton<String>(
              icon: const Icon(Broken.save_2),
              tooltip: L10n.of(context).msg7f2c95cd,
              onSelected: (value) {
                if (value == 'save') {
                  _saveFile();
                } else if (value == 'save_as') {
                  _saveAsFile();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'save',
                  child: Row(
                    children: [
                      const Icon(Broken.save_2, size: 18),
                      const SizedBox(width: 12),
                      Text(L10n.of(context).ui_save),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'save_as',
                  child: Row(
                    children: [
                      const Icon(Broken.document_copy, size: 18),
                      const SizedBox(width: 12),
                      Text(L10n.of(context).ui_save_as),
                    ],
                  ),
                ),
              ],
            ),
          PopupMenuButton<String>(
            icon: const Icon(Broken.more),
            tooltip: L10n.of(context).msg3007c452,
            onSelected: (value) async {
              if (value == 'html_preview') {
                if (context.mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => HtmlViewerScreen(
                        filePath: _currentFilePath,
                        initialContent: _controller.text,
                      ),
                    ),
                  );
                }
              } else if (value == 'md_preview') {
                if (context.mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MarkdownViewerScreen(
                        filePath: _currentFilePath,
                        initialContent: _controller.text,
                      ),
                    ),
                  );
                }
              } else if (value == 'reset_zoom') {
                setState(() {
                  _fontSize = 14.0;
                  _controller.fontSize = 14.0;
                });
              } else if (value == 'lock_zoom') {
                setState(() => _zoomLocked = !_zoomLocked);
              } else if (value == 'word_wrap') {
                setState(() => _wordWrap = !_wordWrap);
                PreferencesService.saveEditorWordWrap(_wordWrap);
              } else if (value == 'toggle_line_numbers') {
                setState(() => _showLineNumbers = !_showLineNumbers);
                PreferencesService.saveEditorShowLineNumbers(_showLineNumbers);
              } else if (value == 'syntax') {
                _showSyntaxPicker();
              }
            },
            itemBuilder: (context) => [
              if (isHtml)
                PopupMenuItem(
                  value: 'html_preview',
                  child: Row(children: [Icon(Broken.global, size: 18, color: Colors.blueAccent), SizedBox(width: 12), Text(L10n.of(context).html, style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent))]),
                ),
              if (isMd)
                PopupMenuItem(
                  value: 'md_preview',
                  child: Row(children: [Icon(Broken.document_text, size: 18, color: Colors.blueAccent), const SizedBox(width: 12), Text(L10n.of(context).markdown, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent))]),
                ),
              PopupMenuItem(
                value: 'reset_zoom',
                child: Row(children: [const Icon(Broken.search_zoom_in_1, size: 18), const SizedBox(width: 12), Text(L10n.of(context).msgDefaultZoom(_fontSize.toInt()))]),
              ),
              PopupMenuItem(
                value: 'lock_zoom',
                child: Row(children: [Icon(_zoomLocked ? Broken.lock_1 : Broken.unlock, size: 18), SizedBox(width: 12), Text(_zoomLocked ? L10n.of(context).msg084e9388 : L10n.of(context).msgLockZoom)]),
              ),
              PopupMenuItem(
                value: 'word_wrap',
                child: Row(children: [Icon(_wordWrap ? Broken.textalign_justifycenter : Broken.textalign_left, size: 18), SizedBox(width: 12), Text(_wordWrap ? L10n.of(context).msgf387265a : L10n.of(context).msg1045ba75)]),
              ),
              PopupMenuItem(
                value: 'toggle_line_numbers',
                child: Row(children: [Icon(_showLineNumbers ? Broken.eye_slash : Broken.eye, size: 18), SizedBox(width: 12), Text(_showLineNumbers ? L10n.of(context).msg0cee3cd1 : L10n.of(context).msgc31f9440)]),
              ),
              PopupMenuItem(
                value: 'syntax',
                child: Row(children: [Icon(Broken.code, size: 18), const SizedBox(width: 12), Text(L10n.of(context).selectedlanguage(_selectedLanguage))]),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Find and Replace Toolbar
                if (_showFindReplace)
                  Container(
                    padding: const EdgeInsets.all(8),
                    color: theme.colorScheme.surface,
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(Broken.search_normal, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: SizedBox(
                                height: 36,
                                child: TextField(
                                  controller: _findController,
                                  decoration: InputDecoration(
                                    hintText: L10n.of(context).find_hint,
                                    border: OutlineInputBorder(),
                                    contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                                  ),
                                  onSubmitted: (_) => _findNext(),
                                ),
                              ),
                            ),
                            IconButton(icon: const Icon(Broken.arrow_right_3), onPressed: _findNext),
                          ],
                        ),
                        if (!_readOnly) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(Broken.edit, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: SizedBox(
                                  height: 36,
                                  child: TextField(
                                    controller: _replaceController,
                                    decoration: InputDecoration(
                                      hintText: L10n.of(context).msg0dac421f,
                                      border: OutlineInputBorder(),
                                      contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(onPressed: _replace, child: Text(L10n.of(context).msg_overwrite_file)),
                              const SizedBox(width: 6),
                              ElevatedButton(onPressed: _replaceAll, child: Text(L10n.of(context).msg52709ae1)),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),

                // Editor and Gutter wrapped in GestureDetector for Pinch-to-Zoom
                Expanded(
                  child: GestureDetector(
                    onScaleStart: (_) {
                      if (_zoomLocked) return;
                      _baseFontSize = _fontSize;
                    },
                    onScaleUpdate: (details) {
                      if (_zoomLocked || details.scale == 1.0) return;
                      final newSize = (_baseFontSize * details.scale).clamp(8.0, 48.0);
                      if ((newSize - _fontSize).abs() > 0.5) {
                        setState(() {
                          _fontSize = newSize;
                          _controller.fontSize = newSize;
                        });
                      }
                    },
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Line Numbers Gutter
                        if (_showLineNumbers)
                          Container(
                            width: 48,
                            padding: const EdgeInsets.only(top: 12, right: 8),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              border: Border(right: BorderSide(color: theme.dividerColor.withValues(alpha: 0.2))),
                            ),
                            child: ListView.builder(
                              controller: _lineScrollController,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: lineCount,
                              itemBuilder: (context, i) => Text(
                                '${i + 1}',
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: _fontSize,
                                  height: 1.45,
                                  color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                                ),
                              ),
                            ),
                          ),

                        // Code Editor TextField
                        Expanded(
                          child: _wordWrap
                              ? _buildTextField(theme)
                              : SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  physics: const BouncingScrollPhysics(),
                                  child: SizedBox(
                                    width: MediaQuery.of(context).size.width * 2.5,
                                    child: _buildTextField(theme),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Quick Symbols / Shortcut Bar (MH-TextEditor style)
                if (!_readOnly && isKeyboardVisible)
                  Container(
                    height: 44,
                    color: theme.colorScheme.surface,
                    child: Row(
                      children: [
                        Container(width: 1, height: 24, color: theme.dividerColor.withValues(alpha: 0.2)),
                        Expanded(
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: _quickSymbols.length,
                            itemBuilder: (context, index) {
                              final sym = _quickSymbols[index];
                              return InkWell(
                                onTap: () => _insertSymbol(sym),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                  alignment: Alignment.center,
                                  child: Text(
                                    sym == '\t' ? L10n.of(context).msg4ecba8f6 : sym,
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.bold,
                                      fontSize: sym == '\t' ? 12 : 16,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }


  Widget _buildTextField(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: TextField(
        controller: _controller,
        scrollController: _textScrollController,
        scrollPhysics: const BouncingScrollPhysics(),
        maxLines: null,
        expands: true,
        readOnly: _readOnly,
        textAlignVertical: TextAlignVertical.top,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: _fontSize,
          height: 1.45,
        ),
        decoration: const InputDecoration(
          border: InputBorder.none,
          contentPadding: EdgeInsets.only(top: 12, bottom: 48),
        ),
      ),
    );
  }
}
