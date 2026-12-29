import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/drag_payload.dart';
import '../../providers/file_manager_provider.dart';
import '../../services/webdav_debug_log.dart';

/// 独立的拖拽组件，不监听任何 provider，避免重建打断长按手势
class DraggableItem extends StatefulWidget {
  final Widget child;
  final Widget feedback;
  final DragPayload data;

  /// 长按多久才算「拖拽排序」。
  ///
  /// ## 为什么改回 500ms（2026-11-28 第十四轮）
  ///
  /// 这个值之前被从 600ms 提到 **1000ms**，理由是「死线越长越不容易在主线程
  /// 停顿时被误判」。**该取舍被真机日志直接证伪**：
  ///
  /// 第十四轮日志里，用户真实的长按手势只有两次：
  /// * `长按手势#6 按压528ms 最大位移9.8px`
  /// * `长按手势#8 按压808ms 最大位移3.8px`（几乎完全静止）
  ///
  /// ⇒ 死线设成 1000ms 时，**浏览项长按 100% 到不了死线**，
  ///    `DelayedMultiDragGestureRecognizer` 永远不会 resolve(accepted)
  ///    ⇒ `onDragStarted` 不触发 ⇒ `onLongPress` 不触发
  ///    ⇒ 用户长按什么都没发生，且 App 侧一条长按日志都没有。
  ///
  /// 这就是「长按完全无响应」的**确定原因**（App 侧长按回调 0 次，与此完全吻合）。
  ///
  /// 现在改回 Flutter 框架自己的 `kLongPressTimeout`（500ms），
  /// 与 `LongPressGestureRecognizer` 的死线一致 ⇒ 两类长按行为对齐。
  /// 「主线程停顿导致误判」的风险改由别处兜底：长按动作只在
  /// `onDragStarted` 触发一次，且已在第十一轮去掉重复触发。
  final Duration delay;
  final VoidCallback? onLongPress;
  final VoidCallback? onDragStarted;

  /// 拖拽结束（松手）且**全程未移动**时触发（位移分流出口）。
  ///
  /// 背景（2026-12-19）：多选态「已选中项长按弹窗」与「批量拖拽」争用同一
  /// 长按手势入口。方案为位移分流——已选中项也走拖拽链路，死线到达即起拖，
  /// 松手时看累计位移：
  /// * 移动过   → 正常交给 DragTarget 完成批量拖放；
  /// * 没移动   → 判定为「长按意图」，触发本回调（弹居中多选动作弹窗）。
  ///
  /// 回调在 **onDragStarted 时刻捕获**（而非 onDragEnd 时刻读取 widget）：
  /// 未选中项拖拽开始瞬间会先触发选中（onLongPress），引发重建后
  /// `widget.onHoldReleased` 可能变为非空——若松手时才读取，会把「仅想选中」
  /// 的第一次长按也当成弹窗意图。捕获语义保证：起拖时未选中＝松手不弹窗。
  final void Function(bool moved)? onHoldReleased;

  const DraggableItem({
    super.key,
    required this.child,
    required this.feedback,
    required this.data,
    this.delay = const Duration(milliseconds: 500),
    this.onLongPress,
    this.onDragStarted,
    this.onHoldReleased,
  });

  @override
  State<DraggableItem> createState() => _DraggableItemState();
}

class _DraggableItemState extends State<DraggableItem> {
  bool _hasMoved = false;
  void Function(bool moved)? _holdReleasedAtStart;
  Offset? _dragOrigin;

  /// 拖拽反馈（feedback）的离屏副本 key：拖拽开始时锚点策略**只被调用一次**，
  /// 那一刻 overlay 里的 feedback 还没挂载，无法直接量尺寸；这里用一份
  /// `Offstage` 副本（仍参与 layout、不绘制）持续量取尺寸。
  final GlobalKey _feedbackMeasureKey = GlobalKey();

  /// 自定义锚点：feedback **水平居中于手指、底部悬在指尖上方 16px**。
  ///
  /// 原 `pointerDragAnchorStrategy` 把 feedback 左上角对齐手指，
  /// 预览整体落在手指右下侧、恰好被手指挡住（2026-12-19 真机反馈）。
  Offset _centeredAboveAnchor(
    Draggable<Object> draggable,
    BuildContext context,
    Offset position,
  ) {
    final RenderBox? box = _feedbackMeasureKey.currentContext?.findRenderObject()
        as RenderBox?;
    if (box != null && box.hasSize) {
      return Offset(box.size.width / 2, box.size.height + 16.0);
    }
    // 兜底：量不到尺寸时按典型 feedback（图标+一行字）估算。
    return const Offset(60, 58);
  }

  @override
  Widget build(BuildContext context) {
    // 注意：这里刻意不再用 Listener 在「按下瞬间」就置位 fileDragInteracting。
    // 文件项占浏览页绝大部分面积，一旦按下即抑制，落在文件上的普通左右滑动
    // 会被全部误杀，表现为切页失效/极不灵敏（v1.1.41 问题）。
    // 改为只在拖拽「真正开始」后（onDragStarted）才置位，结束时复位；
    // 长按未触发拖动的普通点按/滑动完全不受影响。
    //
    // ⚠️ 外层这个 Listener **只做取证**，不做任何状态干预。
    //
    // 它用 `HitTestBehavior.translucent`：自己一定加入命中路径（所以「手指有没
    // 落在浏览项上」这件事必然能观测到），但**不拦截**子级，也不参与手势竞技场
    // ⇒ 不会抢走 InkWell 的 tap，也不会影响拖拽。
    //
    // 用途：`LongPressDraggable` 用的是 `DelayedMultiDragGestureRecognizer`，
    // 它**没有** `onLongPressDown` 这种回调，没法像分类卡那样直接证明
    // 「识别器收到了 down」。这里退一步在按下瞬间打点：
    // * 有这条 ⇒ 手指确实落在本控件上（命中路径成立）；
    // * 没有   ⇒ 手指压根没落在浏览项上。
    // 再配合 `onDragStarted` 里的「长按拖拽抢到手势」，就能把
    // 「没收到 down」和「收到了但没到死线」彻底分开。
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) {
        WebdavDebugLog.logAlways(
          '[tap] 长按下压(浏览项) ${widget.data.isRemote ? '远程' : '本地'} '
          'items=${widget.data.paths.length}',
        );
      },
      child: LongPressDraggable<DragPayload>(
        data: widget.data,
        feedback: widget.feedback,
        dragAnchorStrategy: _centeredAboveAnchor,
        delay: widget.delay,
        // ⚠️ 显式 opaque（2026-11-28 第十四轮）。
        //
        // `Draggable` 默认 `hitTestBehavior: HitTestBehavior.deferToChild`
        // （框架源码 `widgets/drag_target.dart`）⇒ 它的 `Listener` 只在
        // **子级先被命中**时才会收到 pointer down。
        //
        // 浏览项的可命中子级只有图标和文字（`RenderParagraph.hitTestSelf => true`），
        // 卡片其余区域（内边距、图标与文字之间的空隙）**命中不到任何东西**
        // ⇒ 长按识别器根本不在命中路径里 ⇒ 长按永远不触发。
        //
        // `opaque` 让整张浏览项（含空白区）都算命中，
        // 保证 `DelayedMultiDragGestureRecognizer` 100% 收到 down。
        hitTestBehavior: HitTestBehavior.opaque,
        onDragStarted: () {
          _hasMoved = false;
          _dragOrigin = null;
          // 位移分流：起拖瞬间捕获「未移动松手」回调（见 [DraggableItem.onHoldReleased]）。
          _holdReleasedAtStart = widget.onHoldReleased;
          // 同步复位整次拖拽会话状态（真实移动 / 悬停导航目标 / 落点）：
          // DragTarget 据此拒绝手抖造成的伪落点，避免「想弹窗却误粘贴」。
          // 必须调 resetSession 而非仅置 hasMoved——这些状态在单例 DragSession 里，
          // 且要清掉上一轮可能残留的 dropDestination，防止污染本次落点。
          widget.data.resetSession();
          // 取证：长按识别器抢到了手势 ⇒ 子级 InkWell 的 tap 会被 **reject**
          // ⇒ onTap 永不触发 ⇒ 用户看到「点了没反应」。
          // 这条日志能把「被长按抢走」与「被重建取消」两种成因区分开。
          WebdavDebugLog.logAlways(
            '[tap] 长按拖拽抢到手势 items=${widget.data.paths.length}',
          );
          final provider = context.read<FileManagerProvider>();
          provider.setDragging(true);
          provider.setFileDragInteracting(true);
          // ★★ 长按动作**只在**这里触发一次（2026-11-28 第十一轮修复）。
          //
          // `LongPressDraggable` 用的 `DelayedMultiDragGestureRecognizer` 在
          // **死线到达时**就 resolve(accepted) ⇒ 拖拽**立刻开始** ⇒
          // `onDragStarted` 触发 ⇒ **「按住不动」也能触发长按**。
          //
          // 旧实现把长按动作挂在 `onDragEnd`（`!_hasMoved`）上，于是：
          //   ① onDragStarted 触发一次（长按被识别的瞬间）；
          //   ② 抬起时 onDragEnd 又触发一次。
          // ⇒ 文件被「选中 → 立刻取消」来回抵消，**净效果为零**
          // ⇒ 用户看到的就是「长按完全没响应」（实测 100% 复现）。
          //
          // 现在动作只挂在 onDragStarted，`onDragEnd` 不再重复触发。
          widget.onLongPress?.call();
          widget.onDragStarted?.call();
        },
        onDragUpdate: (details) {
          // 累计位移判定（而非单次 delta）：慢速拖动每帧 delta 都很小，
          // 旧的单帧 20px 阈值会漏判。从起拖点累计超过 24px 才视为「移动过」。
          // 阈值 12px→24px（2026-12-20）：「按住不动」期间的手部微抖累计极易
          // 越过 12px，把长按意图误变成真实拖拽，松手落点恰好在文件夹行/另一
          // pane 时就触发粘贴（用户反馈的「误触拖放操作」）。
          _dragOrigin ??= details.globalPosition;
          if ((details.globalPosition - _dragOrigin!).distance > 24.0) {
            _hasMoved = true;
            // 让 DragTarget 读到「真实移动」：未移动时 onWillAccept 直接拒绝，
            // 从落点出口堵住长按弹窗误变成粘贴（历史误触根因）。
            widget.data.hasMoved = true;
          }
        },
        onDragEnd: (details) {
          final provider = context.read<FileManagerProvider>();
          provider.setDragging(false);
          provider.setFileDragInteracting(false);
          // ⚠️ 这里**不再**触发 `widget.onLongPress`：长按动作已经在
          //    `onDragStarted` 里触发过一次，重复触发会把它自我抵消掉。
          // 位移分流出口：松手且全程未移动 → 触发起拖时捕获的回调
          // （已选中项弹居中多选动作弹窗；未选中项为 null，仅保持选中）。
          if (!_hasMoved) {
            WebdavDebugLog.logAlways(
              '[tap] 长按拖拽结束(未移动) items=${widget.data.paths.length}',
            );
            _holdReleasedAtStart?.call(_hasMoved);
          }
          _holdReleasedAtStart = null;
        },
        onDraggableCanceled: (velocity, offset) {
          final provider = context.read<FileManagerProvider>();
          provider.setDragging(false);
          provider.setFileDragInteracting(false);
        },
        childWhenDragging: Opacity(opacity: 0.35, child: widget.child),
        child: widget.child,
      ),
        ),
        // feedback 的离屏量尺副本：Offstage 仍会 layout（尺寸可测）但不绘制，
        // 供 _centeredAboveAnchor 在起拖瞬间读取 feedback 尺寸做水平居中。
        Offstage(
          child: KeyedSubtree(
            key: _feedbackMeasureKey,
            child: widget.feedback,
          ),
        ),
      ],
    );
  }
}
