import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/file_manager_provider.dart';
import '../../services/preferences_service.dart';
import '../../core/icon_fonts/broken_icons.dart';

/// 剪切板胶囊「悬浮位置」的轻量全局注册表。
///
/// 为什么不放进 FileManagerProvider：拖动期间每次 move 都会改位置，放 provider
/// 会触发整棵浏览页重建（见 BuildTriggerCounter 的诊断）。这里用独立的
/// ValueNotifier，只有本胶囊及其 Overlay 层重建。
///
/// 位置按 scope 区分：single（单窗口）/ pane0 / pane1（双窗口左右），
/// 值为「相对所属窗口区域左上角的中心点局部坐标」，窗口尺寸变化后 clamp 即可。
class ClipboardFabPositionStore {
  ClipboardFabPositionStore._();
  static final ClipboardFabPositionStore instance =
      ClipboardFabPositionStore._();

  final ValueNotifier<Map<String, Offset>> notifier =
      ValueNotifier<Map<String, Offset>>(<String, Offset>{});

  /// 是否已从磁盘恢复过。加载统一由 FloatingClipboardChip.didChangeDependencies
  /// 触发（build 之前），避免依赖 main() 启动时序，也避开 build 期间改 notifier。
  /// 2026-12-04 实测重启后位置丢失，根因就是只写不读——save 有调用，但
  /// PreferencesService.getClipboardFabPosition 全项目从未被调用。
  bool _loaded = false;
  static const List<String> _allScopes = <String>['single', 'pane0', 'pane1'];

  /// 从 SharedPreferences 恢复全部 scope 的悬浮位置（只读，不回写磁盘）。
  void loadFromPrefs() {
    if (_loaded) return;
    _loaded = true;
    final restored = <String, Offset>{};
    for (final scope in _allScopes) {
      final pos = PreferencesService.getClipboardFabPosition(scope);
      if (pos != null) restored[scope] = pos;
    }
    if (restored.isEmpty) return;
    notifier.value = restored;
  }

  /// ⚠️ 这里不惰性加载：get() 在 build 里被调用，若此时修改 notifier.value
  /// 会在 build 期间触发 listener 的 setState（Flutter 报错）。加载统一在
  /// FloatingClipboardChip.didChangeDependencies（build 之前）完成。
  Offset? get(String scope) => notifier.value[scope];

  /// [persist]=false 用于拖动过程中的临时更新（不写磁盘）；松手时再以默认
  /// persist=true 调一次落盘。
  void set(String scope, Offset? pos, {bool persist = true}) {
    loadFromPrefs();
    final next = Map<String, Offset>.from(notifier.value);
    if (pos == null) {
      next.remove(scope);
    } else {
      next[scope] = pos;
    }
    notifier.value = next;
    if (persist) {
      PreferencesService.saveClipboardFabPosition(scope, pos);
    }
  }
}

/// 剪切板胶囊外观（单窗口 / 双窗口 / 悬浮态共用），保证三处样式不漂移。
class ClipboardChipFace extends StatelessWidget {
  final String label;
  final bool isCut;
  final double maxLabelWidth;
  final EdgeInsets margin;

  const ClipboardChipFace({
    super.key,
    required this.label,
    required this.isCut,
    required this.maxLabelWidth,
    this.margin = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isCut ? Colors.orange : theme.colorScheme.primary;
    final foreground = isCut ? Colors.white : theme.colorScheme.onPrimary;
    return Container(
      height: 22,
      margin: margin,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        // 接近实色：悬浮到文件列表上方时不透出下层文字
        color: color.withValues(alpha: 0.92),
        border: Border.all(color: color, width: 0.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isCut ? Broken.scissor : Broken.clipboard,
            size: 11,
            color: foreground,
          ),
          const SizedBox(width: 3),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxLabelWidth),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: foreground,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// 可长按拖动、悬浮在所属窗口区域内任意位置的剪切板按钮。
///
/// 使用方式：替换原来顶部横条里的 `GestureDetector + Container` 胶囊，
/// 传入所属窗口内容区的 [boundaryKey]（RenderBox）。双窗口下每个 PaneBrowser
/// 传自己的根节点 key —— clamp 用的是该 RenderBox 的真实边界，因此左窗按钮
/// 永远无法越过中缝进入右窗，反之亦然。
///
/// ⚠️ 悬浮层走 Overlay，绝不把浏览页 body 的 Column 改成 Stack：
/// 历史上那样做导致双窗口复制后列表整片空白（见 WORKLOG 2026-09-28）。
class FloatingClipboardChip extends StatefulWidget {
  /// 位置隔离作用域：single / pane0 / pane1
  final String scope;

  /// 所属窗口区域（单窗口=浏览内容区，双窗口=各自的 PaneBrowser 根节点）
  final GlobalKey boundaryKey;

  final String label;
  final bool isCut;
  final double maxLabelWidth;
  final EdgeInsets margin;
  final VoidCallback onTap;

  /// 所在页面是否处于前台。离开浏览页时隐藏悬浮层，避免它盖在分类页/设置页上。
  final bool visible;

  const FloatingClipboardChip({
    super.key,
    required this.scope,
    required this.boundaryKey,
    required this.label,
    required this.isCut,
    required this.maxLabelWidth,
    required this.onTap,
    this.visible = true,
    this.margin = EdgeInsets.zero,
  });

  @override
  State<FloatingClipboardChip> createState() => _FloatingClipboardChipState();
}

class _FloatingClipboardChipState extends State<FloatingClipboardChip> {
  OverlayEntry? _entry;
  final GlobalKey _dockChipKey = GlobalKey();
  final GlobalKey _floatChipKey = GlobalKey();

  /// 按下点相对胶囊左上角的偏移；拖动时据此保持抓取点不跳。
  Offset? _grab;
  Size? _chipSize;

  /// 拖动中的临时中心点（局部坐标）。拖动期间不写 store —— 否则 build 会把
  /// dock 按钮从树里移除，正在进行的长按手势随之丢失。松手才写 store。
  Offset? _dragPos;
  bool _dragging = false;
  FileManagerProvider? _provider;

  Rect get _boundary {
    final ctx = widget.boundaryKey.currentContext;
    final ro = ctx?.findRenderObject();
    if (ro is RenderBox && ro.hasSize) {
      return ro.localToGlobal(Offset.zero) & ro.size;
    }
    return Offset.zero & MediaQuery.sizeOf(context);
  }

  @override
  void initState() {
    super.initState();
    ClipboardFabPositionStore.instance.notifier.addListener(_onStoreChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _provider = context.read<FileManagerProvider>();
    // 在 build 之前完成磁盘恢复：此时 PreferencesService 已 init（main.dart 在
    // runApp 之前 await），且不在 build 中修改 notifier，避免 setState during build。
    ClipboardFabPositionStore.instance.loadFromPrefs();
    // 此时 inherited widget 已可用，Overlay.of(context) 安全。
    _syncEntry();
  }

  @override
  void didUpdateWidget(covariant FloatingClipboardChip old) {
    super.didUpdateWidget(old);
    _syncEntry();
  }

  @override
  void dispose() {
    ClipboardFabPositionStore.instance.notifier.removeListener(_onStoreChanged);
    _entry?.remove();
    _entry = null;
    if (_dragging) _provider?.setFileDragInteracting(false);
    super.dispose();
  }

  void _onStoreChanged() {
    _syncEntry();
    if (mounted) setState(() {});
  }

  /// 需要悬浮层的两种情况：已保存悬浮位置，或正在拖动（临时位置）。
  void _syncEntry() {
    if (!mounted) return;
    final pos = _dragging ? _dragPos : ClipboardFabPositionStore.instance.get(widget.scope);
    if (pos == null || !widget.visible) {
      _entry?.remove();
      _entry = null;
      return;
    }
    if (_entry == null) {
      _entry = OverlayEntry(builder: _buildFloatingChip);
      Overlay.of(context).insert(_entry!);
    } else {
      _entry!.markNeedsBuild();
    }
  }

  Widget _face() => ClipboardChipFace(
        label: widget.label,
        isCut: widget.isCut,
        maxLabelWidth: widget.maxLabelWidth,
        margin: widget.margin,
      );

  @override
  Widget build(BuildContext context) {
    final saved = ClipboardFabPositionStore.instance.get(widget.scope);
    // ⚠️ dock 胶囊必须始终保持 Align + GestureDetector 结构（2026-12-04 修复）：
    // 之前悬浮态直接返回 SizedBox.shrink()，把顶部条 Stack 里的这一层整个移除，
    // 导致同一 Stack 里的「文件夹/文件计数」整行消失、且留下一个矩形空白区域。
    // 现在拖动中/已悬浮时只把 dock 变透明并 AbsorbPointer（不可见也不吃点击），
    // 真正可见的按钮在 Overlay 里，屏幕仍只有那一个。
    final hidden = _dragging || saved != null;
    final chip = GestureDetector(
      key: _dockChipKey,
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onLongPressStart: (d) => _startDrag(d.globalPosition, _dockChipKey),
      onLongPressMoveUpdate: (d) => _moveDrag(d.globalPosition),
      onLongPressEnd: (_) => _endDrag(),
      onLongPressCancel: () => _endDrag(),
      child: _face(),
    );
    return Align(
      alignment: Alignment.centerRight,
      child: hidden
          ? AbsorbPointer(absorbing: true, child: Opacity(opacity: 0, child: chip))
          : chip,
    );
  }

  Widget _buildFloatingChip(BuildContext context) {
    final pos = _dragging ? _dragPos : ClipboardFabPositionStore.instance.get(widget.scope);
    if (pos == null) {
      return const Positioned(left: 0, top: 0, child: SizedBox.shrink());
    }
    final rect = _boundary;
    // 优先用实时尺寸：label 变化后胶囊宽度会变，避免定位越界。
    final liveBox = _floatChipKey.currentContext?.findRenderObject() as RenderBox?;
    final size = (liveBox != null && liveBox.hasSize)
        ? liveBox.size
        : (_chipSize ?? const Size(88, 22));
    // 重启恢复 / 窗口尺寸变化后，旧坐标可能落在当前边界外，先 clamp 再定位。
    // 这样单窗口切双窗口、或换设备/旋屏后，按钮仍留在所属窗口内。
    final safe = _clampToBoundary(pos, rect, size);
    final left = rect.left + safe.dx - size.width / 2;
    final top = rect.top + safe.dy - size.height / 2;
    return Positioned(
      left: left,
      top: top,
      child: GestureDetector(
        key: _floatChipKey,
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onLongPressStart: (d) => _startDrag(d.globalPosition, _floatChipKey),
        onLongPressMoveUpdate: (d) => _moveDrag(d.globalPosition),
        onLongPressEnd: (_) => _endDrag(),
        onLongPressCancel: () => _endDrag(),
        child: Material(
          color: Colors.transparent,
          child: _face(),
        ),
      ),
    );
  }

  void _startDrag(Offset globalPosition, GlobalKey chipKey) {
    final box = chipKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final topLeft = box.localToGlobal(Offset.zero);
    _grab = globalPosition - topLeft;
    _chipSize = box.size;
    _dragging = true;
    _dragPos = topLeft + box.size.center(Offset.zero) - _boundary.topLeft;
    _provider?.setFileDragInteracting(true);
    _syncEntry();
    setState(() {});
  }

  void _moveDrag(Offset globalPosition) {
    if (!_dragging || _grab == null || _chipSize == null) return;
    final rect = _boundary;
    final size = _chipSize!;
    final center = globalPosition - _grab! + size.center(Offset.zero) -
        rect.topLeft;
    _dragPos = _clampToBoundary(center, rect, size);
    _syncEntry();
  }

  /// 把「相对 rect 左上角的中心点」限制在边界内（含胶囊半宽/高 + 2px 内边距）。
  Offset _clampToBoundary(Offset center, Rect rect, Size size) {
    final halfW = size.width / 2;
    final halfH = size.height / 2;
    const pad = 2.0;
    return Offset(
      _clamp(center.dx, halfW + pad, rect.width - halfW - pad),
      _clamp(center.dy, halfH + pad, rect.height - halfH - pad),
    );
  }

  void _endDrag() {
    if (!_dragging) return;
    final pos = _dragPos;
    _dragging = false;
    _dragPos = null;
    _grab = null;
    _provider?.setFileDragInteracting(false);
    if (pos == null) {
      _syncEntry();
      setState(() {});
      return;
    }
    if (pos.dy <= 30) {
      // 拖回顶部状态条区域松手 = 复位到顶部横条原位。
      ClipboardFabPositionStore.instance.set(widget.scope, null);
    } else {
      // 松手落盘保存（拖动过程中只是内存态，不写磁盘）。
      ClipboardFabPositionStore.instance.set(widget.scope, pos);
    }
    _syncEntry();
    if (mounted) setState(() {});
  }

  static double _clamp(double value, double min, double max) {
    if (max < min) return min;
    return value.clamp(min, max).toDouble();
  }
}
