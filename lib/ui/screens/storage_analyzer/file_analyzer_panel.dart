import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/utils.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../services/file_analyzer_config.dart';
import '../../../services/file_analyzer_service.dart';
import '../../../services/junk_clean_service.dart';
import '../../../services/preferences_service.dart';
import '../internal_file_picker_screen.dart';
import 'radar_scan_card.dart';

/// ES 式「文件分析器」内嵌面板。
///
/// 顶部为容量总览 + 扫描目录 + 全部 9 个维度 Chip（吸顶），点击 Chip 直接在
/// 「存储分析」页展示结果，不进入子页面；**全流程只做一次全盘扫描**，
/// 切换类别 / 排序 / 大文件阈值均在本地内存完成，不再每次点击重新扫盘。
class FileAnalyzerPanel extends StatefulWidget {
  final String? initialVolumePath;
  final AnalyzerDimension? initialDimension;

  /// 顶部容量总览卡片（由存储分析页提供，置于吸顶类别栏上方）。
  final Widget Function(BuildContext context)? overviewBuilder;

  /// 总览卡片下方、雷达扫描区上方的附加区块（分类明细折叠区等）。
  final Widget Function(BuildContext context)? headerBuilder;

  /// 列表末尾的附加卡片。
  final Widget Function(BuildContext context)? footerBuilder;

  /// 一次扫描同时统计出的容量分类体积，用于刷新总览扇形图。
  final void Function(AnalyzerCategorySizes sizes)? onSizesChanged;

  /// 清理完成后回调，用于刷新容量总览。
  final VoidCallback? onDataChanged;

  const FileAnalyzerPanel({
    super.key,
    this.initialVolumePath,
    this.initialDimension,
    this.overviewBuilder,
    this.headerBuilder,
    this.footerBuilder,
    this.onSizesChanged,
    this.onDataChanged,
  });

  @override
  State<FileAnalyzerPanel> createState() => FileAnalyzerPanelState();
}

class FileAnalyzerPanelState extends State<FileAnalyzerPanel> {
  AnalyzerConfig _config = PreferencesService.getAnalyzerConfig();
  late AnalyzerDimension _dimension =
      widget.initialDimension ?? AnalyzerDimension.junk;
  AnalyzerFullResult? _full;
  bool _scanning = false;
  bool _done = false;
  bool _cleaning = false;
  int _scanned = 0;
  int _hashed = 0;
  Duration _elapsed = Duration.zero;
  DateTime _lastTick = DateTime.fromMillisecondsSinceEpoch(0);
  final Map<AnalyzerDimension, Set<String>> _selections = {};

  /// 扫描代数：停止扫描或重新扫描时 +1，用于丢弃迟到的旧扫描结果。
  int _scanGen = 0;

  @override
  void initState() {
    super.initState();
    // 不再进入页面就自动扫盘：扫描由雷达卡片的「开始扫描分析」触发，
    // 垃圾清理与大文件/重复文件等维度共享同一次扫描。
  }

  @override
  void dispose() {
    FileAnalyzerService.cancelActive();
    super.dispose();
  }

  List<String> get _effectiveRoots {
    if (_config.roots.isNotEmpty) return _config.roots;
    if (widget.initialVolumePath != null && widget.initialVolumePath!.isNotEmpty) {
      return [widget.initialVolumePath!];
    }
    return const [];
  }

  AnalyzerConfig get _effectiveConfig => AnalyzerConfig(
        roots: _effectiveRoots,
        largeFileThreshold: _config.largeFileThreshold,
        sort: _config.sort,
      );

  Future<void> _saveConfig(AnalyzerConfig config) async {
    _config = config;
    await PreferencesService.saveAnalyzerConfig(config);
  }

  /// 触发一次全盘扫描，产出所有维度（含垃圾清理）与容量分类体积。
  Future<void> startScan() async {
    if (!mounted) return;
    final gen = ++_scanGen;
    FileAnalyzerService.cancelActive();
    final startedAt = DateTime.now();
    setState(() {
      _scanning = true;
      _done = false;
      _scanned = 0;
      _hashed = 0;
      _selections.clear();
    });
    final full = await FileAnalyzerService.scanAll(
      config: _effectiveConfig,
      onProgress: (scanned, hashed) {
        if (!mounted || gen != _scanGen) return;
        final now = DateTime.now();
        if (now.difference(_lastTick).inMilliseconds < 150) return;
        _lastTick = now;
        setState(() {
          _scanned = scanned;
          _hashed = hashed;
        });
      },
    );
    // 扫描已被停止或被新扫描取代：丢弃迟到的结果。
    if (!mounted || gen != _scanGen) return;
    setState(() {
      _scanning = false;
      _done = true;
      _full = full;
      _scanned = full.scanned;
      _elapsed = DateTime.now().difference(startedAt);
    });
    widget.onSizesChanged?.call(full.sizes);
  }

  /// 停止当前扫描：终止 isolate 并丢弃其结果；若此前已有扫描数据则保留旧结果。
  void stopScan() {
    if (!_scanning) return;
    _scanGen++;
    FileAnalyzerService.cancelActive();
    if (!mounted) return;
    setState(() {
      _scanning = false;
      _done = _full != null;
    });
  }

  Future<void> _pickRoots() async {
    final picked = await InternalFilePickerScreen.show(
      context,
      rootPath: '/storage/emulated/0',
      pickDirectory: true,
    );
    if (picked == null || picked.isEmpty || !mounted) return;
    await _saveConfig(AnalyzerConfig(
      roots: picked,
      largeFileThreshold: _config.largeFileThreshold,
      sort: _config.sort,
    ));
    unawaited(startScan());
  }

  String _dimensionLabel(L10n l10n, AnalyzerDimension dim) => switch (dim) {
        AnalyzerDimension.junk => l10n.junk_clean_title,
        AnalyzerDimension.largeFiles => l10n.analyzer_dim_large,
        AnalyzerDimension.duplicates => l10n.analyzer_dim_duplicate,
        AnalyzerDimension.emptyFiles => l10n.analyzer_dim_empty_file,
        AnalyzerDimension.emptyFolders => l10n.analyzer_dim_empty_folder,
        AnalyzerDimension.apks => l10n.analyzer_dim_apk,
        AnalyzerDimension.archives => l10n.analyzer_dim_archive,
        AnalyzerDimension.tempFiles => l10n.analyzer_dim_temp,
        AnalyzerDimension.similarImages => l10n.analyzer_dim_similar_image,
        AnalyzerDimension.similarVideos => l10n.analyzer_dim_similar_video,
      };

  /// 当前维度的条目（本地阈值过滤 + 本地排序，不触发扫盘）。
  List<AnalyzerItem> get _items {
    var items = _full?.results[_dimension]?.items ?? const <AnalyzerItem>[];
    if (_dimension == AnalyzerDimension.largeFiles) {
      items = items.where((e) => e.size >= _config.largeFileThreshold).toList();
    } else {
      items = List<AnalyzerItem>.from(items);
    }
    final grouped = _dimension == AnalyzerDimension.duplicates ||
        _dimension == AnalyzerDimension.similarImages ||
        _dimension == AnalyzerDimension.similarVideos;
    return _sortItems(items, _config.sort, grouped);
  }

  static List<AnalyzerItem> _sortItems(
    List<AnalyzerItem> items,
    AnalyzerSort sort,
    bool grouped,
  ) {
    if (!grouped) return FileAnalyzerService.sortItems(items, sort);
    // 分组维度保持同组连续：先按 groupKey 聚合，组内按所选排序，
    // 组之间再按组内体积总和排行。
    final groups = <String?, List<AnalyzerItem>>{};
    for (final item in items) {
      groups.putIfAbsent(item.groupKey, () => <AnalyzerItem>[]).add(item);
    }
    for (final g in groups.values) {
      FileAnalyzerService.sortItems(g, sort);
    }
    final keys = groups.keys.toList()..sort((a, b) {
      final ma = groups[a]!.fold<int>(0, (s, e) => s + e.size);
      final mb = groups[b]!.fold<int>(0, (s, e) => s + e.size);
      return sort == AnalyzerSort.sizeAsc ? ma.compareTo(mb) : mb.compareTo(ma);
    });
    final out = <AnalyzerItem>[];
    for (final key in keys) {
      out.addAll(groups[key]!);
    }
    return out;
  }

  Set<String> get _selected => _selections[_dimension] ?? const <String>{};

  int get _selectedBytes {
    var bytes = 0;
    for (final item in _items) {
      if (_selected.contains(item.path)) bytes += item.size;
    }
    return bytes;
  }

  void _toggleSelected(String path) {
    setState(() {
      final set = _selections.putIfAbsent(_dimension, () => <String>{});
      if (!set.remove(path)) set.add(path);
    });
  }

  Future<void> _onClean() async {
    if (_cleaning || _selected.isEmpty) return;
    final items = _items.where((e) => _selected.contains(e.path)).toList();
    final l10n = L10n.of(context);
    final count = items.length;
    final bytes = _selectedBytes;
    final allFolders = items.every((e) => e.isFolder);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.ui_delete),
        content: Text(allFolders
            ? l10n.analyzer_delete_folder_confirm(count)
            : l10n.analyzer_delete_confirm(
                count, FileUtils.formatBytes(bytes, 1))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.ui_cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.ui_confirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _cleaning = true);
    AnalyzerCleanResult cleanResult;
    try {
      cleanResult = await FileAnalyzerService.clean(items);
    } catch (_) {
      cleanResult = const AnalyzerCleanResult(deleted: 0, freedBytes: 0, failed: 1);
    }
    if (!mounted) return;
    final removed = items.map((e) => e.path).toSet();
    setState(() {
      _cleaning = false;
      _selections[_dimension]?.removeAll(removed);
      final full = _full;
      if (full != null) {
        // 所有维度同步移除已删除路径，切换 Chip 后数据保持一致。
        final updated = Map<AnalyzerDimension, AnalyzerResult>.from(full.results);
        for (final entry in updated.entries) {
          updated[entry.key] = AnalyzerResult(
            dimension: entry.key,
            items: entry.value.items
                .where((e) => !removed.contains(e.path))
                .toList(),
            scanned: entry.value.scanned,
          );
        }
        _full = AnalyzerFullResult(
          results: updated,
          scanned: full.scanned,
          sizes: full.sizes,
        );
      }
    });
    widget.onDataChanged?.call();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(cleanResult.deleted > 0
            ? l10n.analyzer_done(
                cleanResult.deleted,
                FileUtils.formatBytes(cleanResult.freedBytes, 1),
              )
            : l10n.dup_failed),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = L10n.of(context);
    final items = _items;
    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              if (widget.overviewBuilder != null)
                SliverToBoxAdapter(child: widget.overviewBuilder!(context)),
              if (widget.headerBuilder != null)
                SliverToBoxAdapter(child: widget.headerBuilder!(context)),
              // 吸顶区：扫描目录 + 维度 Chip 栏（+ 扫描中的细进度条）。
              SliverPersistentHeader(
                pinned: true,
                delegate: _AnalyzerHeaderDelegate(
                  extent: _scanning ? 150 : 120,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildScopeCard(theme, l10n),
                      _buildDimensionBar(theme, l10n),
                      if (_scanning) _buildScanProgress(theme, l10n),
                    ],
                  ),
                ),
              ),
              // 雷达卡片位于类别 Chip 下方；扫描完成后整块移除（改用顶部「重新扫描」）。
              if (!_done)
                SliverToBoxAdapter(
                  child: RadarScanCard(
                    scanning: _scanning,
                    scanned: _scanned,
                    hashed: _hashed,
                    onScan: _scanning || _cleaning ? null : () => startScan(),
                  ),
                ),
              ..._buildResultSlivers(theme, l10n, items),
              if (widget.footerBuilder != null)
                SliverToBoxAdapter(child: widget.footerBuilder!(context)),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
        if (!_scanning && items.isNotEmpty) _buildBottomBar(theme, l10n),
      ],
    );
  }

  /// 吸顶区底部的扫描进度条（仅扫描中显示，滚动时始终可见）。
  Widget _buildScanProgress(ThemeData theme, L10n l10n) {
    return Container(
      color: theme.scaffoldBackgroundColor,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              minHeight: 3,
              backgroundColor:
                  theme.colorScheme.primary.withValues(alpha: 0.12),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${l10n.analyzer_scanning} $_scanned${_hashed > 0 ? ' · $_hashed' : ''}',
            style: TextStyle(
              fontSize: 11,
              color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScopeCard(ThemeData theme, L10n l10n) {
    final roots = _effectiveRoots;
    final scopeText = roots.isEmpty
        ? l10n.analyzer_scope_all
        : l10n.analyzer_scope_custom(roots.length);
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.folder_open_rounded,
              size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.analyzer_scope,
                    style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.textTheme.bodySmall?.color
                            ?.withValues(alpha: 0.6))),
                Text(scopeText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
                if (_done)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      '${l10n.analyzer_scanned_files(_scanned)} · ${_elapsed.inSeconds}s',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: theme.textTheme.bodySmall?.color
                            ?.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // 扫描完成后雷达卡片移除，扫描入口统一放在类别 Chip 栏右侧。
          TextButton.icon(
            onPressed: _scanning || _cleaning ? null : _pickRoots,
            icon: const Icon(Icons.folder_open_rounded, size: 16),
            label: Text(l10n.analyzer_scope_pick),
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
          ),
        ],
      ),
    );
  }

  Widget _buildDimensionBar(ThemeData theme, L10n l10n) {
    final dims = AnalyzerDimension.values;
    return Container(
      color: theme.scaffoldBackgroundColor,
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 48,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                itemCount: dims.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final dim = dims[index];
                  return ChoiceChip(
                    label: Text(_dimensionLabel(l10n, dim)),
                    selected: _dimension == dim,
                    // 未扫描完成前禁用：数据还没有，切换没有意义。
                    onSelected: _done && !_scanning && !_cleaning
                        ? (_) {
                            // 仅切换本地数据展示，不触发扫盘。
                            if (_dimension == dim) return;
                            setState(() => _dimension = dim);
                          }
                        : null,
                  );
                },
              ),
            ),
          ),
          // 扫描入口 / 停止 / 重新扫描：与类别栏同一行，始终可见。
          // 未扫描：不显示（入口在雷达卡片中央）；扫描中：停止；完成：重新扫描。
          if (_scanning)
            IconButton(
              tooltip: l10n.ui_cancel,
              onPressed: _cleaning ? null : stopScan,
              icon: const Icon(Icons.stop_rounded, size: 22),
            )
          else if (_done)
            IconButton(
              tooltip: l10n.analyzer_rescan,
              onPressed: _cleaning ? null : () => startScan(),
              icon: const Icon(Icons.refresh_rounded, size: 20),
            )
          else
            const SizedBox(width: 12),
        ],
      ),
    );
  }

  List<Widget> _buildResultSlivers(
    ThemeData theme,
    L10n l10n,
    List<AnalyzerItem> items,
  ) {
    if (!_scanning && !_done) {
      // 尚未扫描：雷达卡片本身就是入口，这里不再重复堆叠大图标与文案。
      return [
        const SliverToBoxAdapter(child: SizedBox(height: 8)),
      ];
    }
    if (_scanning) {
      // 扫描中：雷达卡片 + 吸顶进度条已在展示进度，结果区留白。
      return [
        const SliverToBoxAdapter(child: SizedBox(height: 8)),
      ];
    }
    if (items.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.task_alt_rounded,
                      size: 46,
                      color: theme.colorScheme.primary.withValues(alpha: 0.7)),
                  const SizedBox(height: 14),
                  Text(l10n.analyzer_empty, style: theme.textTheme.titleSmall),
                ],
              ),
            ),
          ),
        ),
      ];
    }

    final dimLabel = _dimensionLabel(l10n, _dimension);
    final similarGroup = _dimension == AnalyzerDimension.similarImages ||
        _dimension == AnalyzerDimension.similarVideos;
    final totalSize = items.fold<int>(0, (sum, e) => sum + e.size);

    return [
      SliverToBoxAdapter(
        child: _buildResultHeader(theme, l10n, dimLabel, items.length, totalSize, similarGroup),
      ),
      SliverList.builder(
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          final showGroupHeader = item.groupKey != null &&
              (index == 0 || items[index - 1].groupKey != item.groupKey);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showGroupHeader)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 4, 4),
                  child: Text(
                    l10n.analyzer_similar_group(
                      items
                          .where((e) => e.groupKey == item.groupKey)
                          .length,
                    ),
                    style: theme.textTheme.labelLarge
                        ?.copyWith(color: theme.colorScheme.primary),
                  ),
                ),
              _buildItemRow(theme, l10n, item),
            ],
          );
        },
      ),
    ];
  }

  Widget _buildResultHeader(
    ThemeData theme,
    L10n l10n,
    String dimLabel,
    int count,
    int totalSize,
    bool similarGroup,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$dimLabel · ${l10n.analyzer_found(count, FileUtils.formatBytes(totalSize, 1))}',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (similarGroup)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      l10n.analyzer_similar_hint,
                      style: TextStyle(
                          fontSize: 11.5,
                          color: theme.textTheme.bodySmall?.color
                              ?.withValues(alpha: 0.6)),
                    ),
                  ),
              ],
            ),
          ),
          PopupMenuButton<AnalyzerSort>(
            icon: const Icon(Icons.sort_rounded, size: 20),
            tooltip: l10n.analyzer_sort_size_desc,
            initialValue: _config.sort,
            onSelected: (sort) async {
              // 本地重排，无需重新扫盘。
              await _saveConfig(AnalyzerConfig(
                roots: _config.roots,
                largeFileThreshold: _config.largeFileThreshold,
                sort: sort,
              ));
            },
            itemBuilder: (ctx) => [
              for (final sort in AnalyzerSort.values)
                PopupMenuItem(
                  value: sort,
                  child: Text(switch (sort) {
                    AnalyzerSort.sizeDesc => l10n.analyzer_sort_size_desc,
                    AnalyzerSort.sizeAsc => l10n.analyzer_sort_size_asc,
                    AnalyzerSort.name => l10n.analyzer_sort_name,
                    AnalyzerSort.date => l10n.analyzer_sort_date,
                  }),
                ),
            ],
          ),
          if (_dimension == AnalyzerDimension.junk)
            IconButton(
              tooltip: l10n.junk_clean_button,
              onPressed: _cleaning ? null : _cleanAllJunk,
              icon: _cleaning
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.auto_delete_outlined, size: 20),
            ),
          if (_dimension == AnalyzerDimension.largeFiles)
            PopupMenuButton<int>(
              icon: const Icon(Icons.tune_rounded, size: 20),
              tooltip: l10n.analyzer_dim_large_threshold,
              onSelected: (threshold) async {
                // 扫描时已收集所有 ≥1MB 的文件，阈值仅本地过滤，不重扫。
                await _saveConfig(AnalyzerConfig(
                  roots: _config.roots,
                  largeFileThreshold: threshold,
                  sort: _config.sort,
                ));
                if (mounted) setState(() => _selections.remove(_dimension));
              },
              itemBuilder: (ctx) => [
                for (final threshold in const <int>[
                  10 * 1024 * 1024,
                  50 * 1024 * 1024,
                  100 * 1024 * 1024,
                  500 * 1024 * 1024,
                  1024 * 1024 * 1024,
                ])
                  PopupMenuItem(
                    value: threshold,
                    child: Text(
                        '${l10n.analyzer_dim_large_threshold}: ${FileUtils.formatBytes(threshold, 0)}'),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildItemRow(ThemeData theme, L10n l10n, AnalyzerItem item) {
    final checked = _selected.contains(item.path);
    return InkWell(
      onTap: () => _toggleSelected(item.path),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: checked,
              onChanged: (_) => _toggleSelected(item.path),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          item.isFolder
                              ? Icons.folder_outlined
                              : Icons.insert_drive_file_outlined,
                          size: 15,
                          color: theme.colorScheme.primary.withValues(alpha: 0.8),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            item.name,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              decoration:
                                  checked ? TextDecoration.lineThrough : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.directory,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.textTheme.bodySmall?.color
                            ?.withValues(alpha: 0.55),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${item.isFolder ? l10n.analyzer_dim_empty_folder : FileUtils.formatBytes(item.size, 1)} · ${FileUtils.formatDateCompact(DateTime.fromMillisecondsSinceEpoch(item.modified))}',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: theme.textTheme.bodySmall?.color
                            ?.withValues(alpha: 0.45),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar(ThemeData theme, L10n l10n) {
    final items = _items;
    final allSelected = _selected.length == items.length;
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: theme.dividerColor.withValues(alpha: 0.08))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            children: [
              IconButton(
                tooltip: allSelected ? l10n.analyzer_deselect_all : l10n.ui_select_all,
                icon: Icon(allSelected
                    ? Icons.deselect_rounded
                    : Icons.select_all_rounded),
                onPressed: () => setState(() {
                  final set = _selections.putIfAbsent(_dimension, () => <String>{});
                  if (allSelected) {
                    set.clear();
                  } else {
                    set.addAll(items.map((e) => e.path));
                  }
                }),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.dup_selected(_selected.length),
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      l10n.dup_reclaimable(
                          FileUtils.formatBytes(_selectedBytes, 1)),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: theme.textTheme.bodySmall?.color
                            ?.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: (_selected.isEmpty || _cleaning) ? null : _onClean,
                icon: _cleaning
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.delete_outline_rounded, size: 17),
                label: Text(l10n.analyzer_delete),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 一键清理全部垃圾（走 [JunkCleanService]，保留清单与清理范围完全一致）。
  Future<void> _cleanAllJunk() async {
    if (_cleaning) return;
    final l10n = L10n.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.junk_clean_title),
        content: Text(l10n.junk_clean_confirm_body(
          FileUtils.formatBytes(_selectedBytes, 1),
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.ui_cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.ui_confirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _cleaning = true);
    final freed = await JunkCleanService.clean();
    if (!mounted) return;
    setState(() {
      _cleaning = false;
      final full = _full;
      if (full != null) {
        final junk = full.results[AnalyzerDimension.junk];
        if (junk != null) {
          final remains = junk.items
              .where((e) => File(e.path).existsSync())
              .toList();
          final updated = Map<AnalyzerDimension, AnalyzerResult>.from(
            full.results,
          );
          updated[AnalyzerDimension.junk] = AnalyzerResult(
            dimension: AnalyzerDimension.junk,
            items: remains,
            scanned: junk.scanned,
          );
          _full = AnalyzerFullResult(
            results: updated,
            scanned: full.scanned,
            sizes: full.sizes,
          );
        }
      }
    });
    widget.onDataChanged?.call();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l10n.junk_clean_done(FileUtils.formatBytes(freed, 1)),
        ),
      ),
    );
  }
}

/// 吸顶的分析类别栏（扫描目录 + 全部 10 个维度 Chip，一次扫描共享数据）。
class _AnalyzerHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;

  /// 吸顶区总高度（扫描中多出一条进度条，故为动态值）。
  final double extent;

  _AnalyzerHeaderDelegate({required this.child, this.extent = 120});

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _AnalyzerHeaderDelegate oldDelegate) =>
      oldDelegate.child != child;
}
