import 'package:flutter/material.dart';
import '../../models/file_item_model.dart';
import '../../models/file_filter_type.dart';
import 'package:provider/provider.dart';
import '../../providers/file_manager_provider.dart';
import '../../core/utils.dart';
import '../../core/icon_fonts/broken_icons.dart';
import '../../services/pin_service.dart';
import '../../services/app_manager_service.dart';
import '../../core/restricted_path_variant.dart';
import 'package:path/path.dart' as p;
import 'dart:typed_data';
import 'file_action_dialogs.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';
import 'liquid_pressable.dart';

class FolderGridItem extends StatelessWidget {
  final FileItemModel folder;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onIconTap;
  final Function(String) onAction;
  final bool isSelected;
  final double iconScale;
  final double itemPaddingMultiplier;
  // 是否渲染右上角「更多操作」按钮。文件选择器（InternalFilePickerScreen）
  // 复用本组件时传 false —— 选择器没有重命名/删除/设为首页这些操作。
  final bool showActionMenu;

  const FolderGridItem({
    super.key,
    required this.folder,
    required this.onTap,
    this.onLongPress,
    this.onIconTap,
    required this.onAction,
    this.isSelected = false,
    this.iconScale = 1.0,
    this.itemPaddingMultiplier = 1.0,
    this.showActionMenu = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // showActionMenu=false（文件选择器复用本组件）时与用户设置
    // hideActionMenuButtons 等价：不渲染「更多」按钮，改显示右侧信息区。
    final hideActionMenu = !showActionMenu ||
        context.select<FileManagerProvider, bool>(
          (p) => p.hideActionMenuButtons,
        );
    final isHighlighted = context.select<FileManagerProvider, bool>(
      (p) =>
          p.forceHighlightedPaths.contains(folder.path) ||
          (p.enableFolderHighlight && p.highlightedPaths.contains(folder.path)),
    );

    // GitHub issue #116：与 FileGridItem 共用统一图标框口径；宽度铺满卡片、
    // 高度收窄，缩略图与文件夹图标一致，并给下方文件名留出更多空间。
    final thumbBoxHeight = FileUtils.gridIconBoxHeight(iconScale);
    final thumbIconScale = FileUtils.gridIconScale(iconScale);

    final child = Card(
      color: isSelected
          ? theme.colorScheme.primaryContainer.withValues(alpha: 0.4)
          : theme.colorScheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isSelected
              ? theme.colorScheme.primary
              : theme.dividerColor.withValues(alpha: 0.1),
          width: isSelected ? 1.5 : 1.0,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            // GitHub issue #116：图标框固定靠卡片顶部，与内容长短无关，
            // 避免标题短的项居中、标题长的项靠顶而参差不齐。
            Align(
              alignment: Alignment.topCenter,
              child: SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: (8.0 * itemPaddingMultiplier).clamp(2.0, 16.0),
                    vertical: (8.0 * itemPaddingMultiplier).clamp(2.0, 16.0),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: onIconTap ?? onLongPress,
                        child: Stack(
                          children: [
                            if (folder.isEncrypted)
                              Positioned(
                                left: 0,
                                top: 0,
                                child: Container(
                                  padding: EdgeInsets.all(2 * (1 + (iconScale - 1) * 0.3)),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary,
                                    borderRadius: BorderRadius.only(
                                      topLeft: Radius.circular(16),
                                      bottomRight: Radius.circular(8),
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.lock,
                                    size: 10 * (1 + (iconScale - 1) * 0.3),
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            Container(
                              width: double.infinity,
                              height: thumbBoxHeight,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: (() {
                            // 受限目录（Shizuku/root）下路径可能带不可见的绕过
                            // 标记（U+200B 零宽字符 / '/./' 组件），裸 endsWith
                            // 会被断开而漏判，导致 Android/data 下的包名文件夹
                            // 不显示应用图标（只显示默认文件夹图标）。先剥离
                            // 标记再判断，干净路径原样返回、行为不变。
                            final cleanFolderPath =
                                stripRestrictedVariantMarkers(folder.path);
                            final parentPath = p
                                .dirname(cleanFolderPath)
                                .toLowerCase();
                            final isPackageFolder =
                                parentPath.endsWith('/android/data') ||
                                parentPath.endsWith('/android/obb') ||
                                parentPath.endsWith(r'\android\data') ||
                                parentPath.endsWith(r'\android\obb');

                            if (isPackageFolder && !isSelected) {
                              // 包名同样用清理后的 basename，避免变体标记随
                              // folder.name 传给原生 PackageManager 查不到包。
                              final packageName = p.basename(cleanFolderPath);
                              return FutureBuilder<Uint8List?>(
                                // 复用同一 Future + 同步 initialData：快速滚动时图标
                                // 不再被打回默认文件夹图标（见 AppManagerService 注释）。
                                initialData: AppManagerService.peekAppIcon(
                                  packageName,
                                ),
                                future: AppManagerService.getAppIcon(
                                  packageName,
                                ),
                                builder: (context, snapshot) {
                                  if (snapshot.data != null) {
                                    return Center(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: Image.memory(
                                          snapshot.data!,
                                          width: 38 * thumbIconScale,
                                          height: 38 * thumbIconScale,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => Icon(
                                            FileUtils.getFolderIcon(
                                              context.select<
                                                FileManagerProvider,
                                                String
                                              >((p) => p.folderIconOption),
                                            ),
                                            color: theme.colorScheme.primary,
                                            size: 28 * thumbIconScale,
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                  return Icon(
                                    FileUtils.getFolderIcon(
                                      context
                                          .select<FileManagerProvider, String>(
                                            (p) => p.folderIconOption,
                                          ),
                                    ),
                                    color: theme.colorScheme.primary,
                                    size: 28 * thumbIconScale,
                                  );
                                },
                              );
                            }

                            return Icon(
                              isSelected
                                  ? Broken.tick_circle
                                  : FileUtils.getFolderIcon(
                                      context
                                          .select<FileManagerProvider, String>(
                                            (p) => p.folderIconOption,
                                          ),
                                    ),
                              color: isSelected
                                  ? theme.colorScheme.onPrimary
                                  : theme.colorScheme.primary,
                              size: 28 * thumbIconScale,
                            );
                          })(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (PinService.isPinned(folder.path)) ...[
                            Icon(
                              Icons.push_pin_rounded,
                              size: 12 * (1 + (iconScale - 1) * 0.3),
                              color: Colors.orange,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Flexible(
                            child: Text(
                              folder.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                fontSize: 13 * (1 + (iconScale - 1) * 0.3),
                              ),
                              maxLines:
                                  context.select<FileManagerProvider, bool>(
                                    (p) => p.adaptiveMultiLineNames,
                                  )
                                  ? 3
                                  : 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Consumer<FileManagerProvider>(
                        builder: (context, provider, _) {
                          final activeFilter = provider.filterType;
                          if (activeFilter != FileFilterType.all) {
                            return FutureBuilder<int>(
                              future: provider.getMatchingFileCount(
                                folder.path,
                                activeFilter,
                              ),
                              builder: (context, snapshot) {
                                final count = snapshot.data ?? 0;
                                final name = provider.getFilterTypeName(
                                  activeFilter,
                                  count,
                                );
                                return Text(
                                  '$count $name',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 10 * (1 + (iconScale - 1) * 0.2),
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                );
                              },
                            );
                          } else {
                            if (provider.hideTimeAndDate &&
                                !provider.showFolderContentsCount &&
                                !provider.showFolderSizes) {
                              return const SizedBox.shrink();
                            }
                            return FutureBuilder<List<int>>(
                              future: Future.wait([
                                provider.showFolderContentsCount
                                    ? provider.getFolderItemCount(
                                        folder.path,
                                        isRemote: folder.isRemote,
                                      )
                                    : Future.value(-1),
                                provider.showFolderSizes
                                    ? provider.getFolderSize(
                                        folder.path,
                                        isRemote: folder.isRemote,
                                      )
                                    : Future.value(-1),
                              ]),
                              builder: (context, snapshot) {
                                final data = snapshot.data;
                                final count = (data != null && data[0] != -1)
                                    ? data[0]
                                    : null;
                                final size = (data != null && data[1] != -1)
                                    ? data[1]
                                    : null;

                                final parts = <String>[];
                                if (count != null) {
                                  parts.add(
                                    count == 1
                                        ? L10n.of(context).msg32a1bd25
                                        : L10n.of(context).count4(count),
                                  );
                                }
                                if (size != null) {
                                  parts.add(FileUtils.formatBytes(size, 1));
                                }
                                if (!provider.hideTimeAndDate) {
                                  parts.add(
                                    FileUtils.formatDate(
                                      folder.modified,
                                      use24Hour: provider.use24HourFormat,
                                    ),
                                  );
                                }

                                if (parts.isEmpty)
                                  return const SizedBox.shrink();

                                return Text(
                                  parts.join(' • '),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 10 * (1 + (iconScale - 1) * 0.2),
                                    color: theme.textTheme.bodySmall?.color
                                        ?.withValues(alpha: 0.6),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                );
                              },
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (isSelected)
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Broken.tick_circle,
                    size: 16,
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
              )
            else if (PinService.isPinned(folder.path))
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.9),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.push_pin_rounded,
                    size: 12,
                    color: Colors.white,
                  ),
                ),
              ),
            if (!isSelected && !hideActionMenu)
              Positioned(
                top: 0,
                right: 0,
                child: IconButton(
                  icon: const Icon(Icons.more_vert, size: 16),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  onPressed: () {
                    FileActionSheet.show(
                      context,
                      onAction,
                      showSetAsHome: true,
                      // 文件夹也提供「打开方式」（用第三方应用打开目录）
                      openWith: true,
                      isCurrentHome:
                          context.read<FileManagerProvider>().homeDirectory ==
                              folder.path,
                      showShare: !folder.isRemote,
                      filePath: folder.path,
                      isEncrypted: folder.isEncrypted,
                      isPinned: PinService.isPinned(folder.path),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );

    return LiquidPressable(pressScale: 1.02, child: Stack(
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 500),
              opacity: isHighlighted ? 1.0 : 0.0,
              child: Container(
                margin: const EdgeInsets.all(4.0),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.25),
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ));
  }
}
