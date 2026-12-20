import '../services/remote/remote_client.dart';
import '../models/network_connection_model.dart';

class DragPayload {
  final String path;
  final bool isDirectory;
  final List<String> paths;
  final bool isRemote;
  final List<RemoteFileItem>? remoteItems;
  final NetworkConnectionModel? connection;

  /// 拖拽是否已「真实移动」（累计位移超过阈值）。
  ///
  /// 已选中项长按弹窗与批量拖放共用同一次长按手势：起拖后手抖可能让
  /// DragTarget 误判为有效落点并触发粘贴。此标志在 [DraggableItem] 的
  /// onDragUpdate 里按累计位移置位，DragTarget.onWillAccept/onAccept 据此
  /// 拒绝「未移动」的伪拖拽——位移分流由此同时管住弹窗与落点两条出口。
  bool hasMoved = false;

  /// 拖拽悬停导航到的目录（MT 式「拖着文件先走位、松手才落地」）。
  ///
  /// 悬停在文件夹 / 父目录项超过死线时，只导航（进入该文件夹或返回父目录），
  /// 并把目标记到这里；松手时粘贴落到 [hoverNavigatedTo] 而非落点条目本身，
  /// 这样逐级悬停向上后，松手落在「当前所在目录」而不是某级父目录项的路径。
  /// 未悬停导航过（快速拖放）时为 null，落点即拖到的条目，行为不变。
  /// 该字段挂在 payload 上随一次拖拽会话共享，天然按会话隔离。
  String? hoverNavigatedTo;

  DragPayload({
    required this.path,
    required this.isDirectory,
    required this.paths,
    this.isRemote = false,
    this.remoteItems,
    this.connection,
  });
}
