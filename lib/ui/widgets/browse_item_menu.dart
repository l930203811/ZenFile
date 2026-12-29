import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils.dart';
import '../../models/file_item_model.dart';
import '../../providers/file_manager_provider.dart';
import '../../services/pin_service.dart';
import 'file_action_dialogs.dart';

/// 浏览页条目三点菜单的统一入口（2026-12-19）。
///
/// 此前各条目组件（FolderItem/FolderGridItem/FileItem/FileGridItem）与
/// pane_browser 紧凑视图各自内联一份 FileActionSheet.show 参数，现在
/// 「⋮ 按钮」与「长按不动弹菜单」（MT 式交互）两个入口共用这里的两个
/// 静态方法，避免两处参数分叉导致菜单项不一致。
class BrowseItemMenu {
  /// 文件夹菜单：设为首页 / 打开方式 / 分享 / 加解密 / 置顶等。
  static Future<void> showFolderMenu(
    BuildContext context, {
    required FileItemModel folder,
    required void Function(String) onAction,
  }) {
    return FileActionSheet.show(
      context,
      onAction,
      showSetAsHome: true,
      // 文件夹也提供「打开方式」（用第三方应用打开目录）
      openWith: true,
      isCurrentHome:
          context.read<FileManagerProvider>().homeDirectory == folder.path,
      showShare: !folder.isRemote,
      // 需传 filePath 才会显示加/解密项；远程加密目录据此显示「解密下载」
      filePath: folder.path,
      isEncrypted: folder.isEncrypted,
      isPinned: PinService.isPinned(folder.path),
    );
  }

  /// 文件菜单：解压（压缩包）/ 打开方式 / 分享 / 加解密 / 置顶等。
  static Future<void> showFileMenu(
    BuildContext context, {
    required FileItemModel file,
    required void Function(String) onAction,
    bool showInLocation = false,
    bool openWith = true,
  }) {
    return FileActionSheet.show(
      context,
      onAction,
      isArchive: FileUtils.isArchive(file.displayPath),
      showInLocation: showInLocation,
      openWith: openWith && !file.isDirectory,
      showShare: !file.isRemote,
      // 需传 filePath 才会显示加/解密项；远程加密文件据此显示「解密下载」
      filePath: file.path,
      isEncrypted: file.isEncrypted,
      isPinned: PinService.isPinned(file.path),
    );
  }
}
