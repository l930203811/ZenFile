import '../services/remote/remote_client.dart';
import '../models/network_connection_model.dart';

/// 一次拖拽会话的共享可变状态。
///
/// ## 为什么必须独立于 DragPayload（2026-12-20 三轮回归后定位）
///
/// DragPayload 在 DragDropHandler 的 Selector builder 里**每次重建都会 new 一个
/// 新对象**（dragPaths 每次 .toList()）。而 DragTarget.onWillAccept/onAccept 收到的
/// 是起拖那一刻被 LongPressDraggable 捕获进 _DragAvatar 的 **data 旧对象**。
///
/// 于是 2026-12-20 出现致命的「对象分裂」：
/// * DraggableItem.onDragUpdate 里 `widget.data.hasMoved = true` 写在**重建后的新 payload**；
/// * DragTarget 侧读 `data.hasMoved` 读的是 **avatar 里的旧 payload**，永远 false。
///
/// 表现（与用户反馈逐条吻合）：
/// * 目录高亮（传感器 onWillAccept 执行了 setState，只读 paths 不读 hasMoved）；
/// * 悬停不导航（计时器闭包读旧 payload 的 hasMoved == false）；
/// * 松手不移动（pane-level onAccept 读旧 payload 的 hasMoved == false 直接 return）。
///
/// 把会话级可变状态放进单例后，读写都走同一份状态，与 payload 何时重建彻底解耦。
/// 一次只有一个指针在拖拽，单例按会话共享是安全的；起拖时 resetSession() 复位。
class DragSession {
  static final DragSession instance = DragSession._();
  DragSession._();

  /// 拖拽是否已「真实移动」（累计位移超过阈值）。
  bool hasMoved = false;

  /// 悬停导航到的目录（MT 式「拖着文件先走位、松手才落地」）。
  String? hoverNavigatedTo;

  /// 松手时真正要落地的目录（悬停传感器声明的最终落点）。
  String? dropDestination;

  /// 起拖瞬间复位全部会话状态。
  void reset() {
    hasMoved = false;
    hoverNavigatedTo = null;
    dropDestination = null;
  }
}

class DragPayload {
  final String path;
  final bool isDirectory;
  final List<String> paths;
  final bool isRemote;
  final List<RemoteFileItem>? remoteItems;
  final NetworkConnectionModel? connection;

  /// 以下三个可变字段转发到 [DragSession] 单例：
  /// 这样无论 payload 对象因重建分裂成多少个，读写都命中同一份会话状态。
  bool get hasMoved => DragSession.instance.hasMoved;
  set hasMoved(bool value) => DragSession.instance.hasMoved = value;

  String? get hoverNavigatedTo => DragSession.instance.hoverNavigatedTo;
  set hoverNavigatedTo(String? value) =>
      DragSession.instance.hoverNavigatedTo = value;

  String? get dropDestination => DragSession.instance.dropDestination;
  set dropDestination(String? value) =>
      DragSession.instance.dropDestination = value;

  /// 起拖瞬间复位全部会话状态（由 DraggableItem.onDragStarted 调用）。
  void resetSession() => DragSession.instance.reset();

  DragPayload({
    required this.path,
    required this.isDirectory,
    required this.paths,
    this.isRemote = false,
    this.remoteItems,
    this.connection,
  });
}
