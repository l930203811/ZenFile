import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';
import '../providers/file_manager_provider.dart';

class IntentHandlerService {
  static const MethodChannel _channel = MethodChannel('com.sequl.zenfile/root_shizuku');

  /// 收起首页之上的页面，露出首页（定位 / 打开前先把界面清干净）。
  ///
  /// 必须用 `rootNavigator: true`：调用方给的 context 若是**根 Navigator 自己**
  /// 的 context，非 root 的 `Navigator.of` 会取不到 NavigatorState（release 下
  /// 返回 null），`popUntil` 直接空指针 —— 处理链断在这里，就会出现「压缩包
  /// 已加载进浏览页、界面却还停在分类页」。
  static void _popToHome(BuildContext context) {
    Navigator.of(
      context,
      rootNavigator: true,
    ).popUntil((route) => route.isFirst);
  }

  // Registry to map resolved local cache paths back to their original content:// URIs
  static final Map<String, String> _resolvedUris = {};

  /// Checks if a cache path was resolved from a content URI.
  static bool isIncomingCacheFile(String cachePath) {
    return _resolvedUris.containsKey(cachePath);
  }

  /// Gets the original content URI associated with a cache path, if any.
  static String? getOriginalUri(String cachePath) {
    return _resolvedUris[cachePath];
  }

  /// 是否为应用自己的私有目录路径（`/data/user/0/<包名>`、`/data/data/<包名>`）。
  ///
  /// 应用对自己的私有目录有完整读写权限（Dart IO 直读），可以像浏览普通
  /// 目录一样浏览它 —— NP 管理器的「定位」正是定位到它自己的 cache。
  /// ⚠️ 必须与 android/app/build.gradle.kts 的 applicationId 一致（v2.0.0
  /// 起为 zenfile2），也与 FileManagerProvider.isRestrictedPath 的白名单一致。
  static bool _isOwnPrivatePath(String path) {
    const packageName = 'com.sequl.zenfile2';
    return path.startsWith('/data/user/0/$packageName') ||
        path.startsWith('/data/data/$packageName');
  }

  /// Resolves an incoming intent path (handling content:// URIs).
  ///
  /// 2026-12-15 起免确认直取：可定位 → 直接跳到所在目录并高亮该文件；
  /// 不可定位（仅 cache 副本）→ 直接打开文件本体。不再弹「打开 /
  /// 打开所在位置 / 取消」选择框。
  ///
    /// [rawPath] 为外部分享的**原始 URI**（content:// 或直接的文件路径）。
    /// 路径决策（与原生 resolveContentUri 配合，原生侧三条解析路径）：
    ///  · 解析到可读真实路径 ⇒ 不复制，直接用（普通目录「打开 / 打开所在位置」
    ///    都指向原位置）；
    ///  · 解析到真实路径但不可读（受限目录，典型 Android/data —— FUSE 对
    ///    MANAGE_EXTERNAL_STORAGE 同样拦截）⇒「所在位置」仍定位原目录
    ///    （浏览层有自己的受限目录通道）；「打开」才复制进 cache 后打开；
    ///  · 解析不到（WhatsApp 等私有 provider）⇒ 复制进 cache，定位到自家
    ///    cache 目录（应用对自身私有目录有完整权限）。
  static Future<void> handleIncomingIntent(
    BuildContext context,
    String rawPath, {
    bool fromView = false, // 保留参数位（曾按 VIEW 区分行为，现已不参与分支）
  }) async {
    if (rawPath.isEmpty) return;

    String targetPath = rawPath;
    bool isCache = false;
    // 真实路径存在但当前不可读（受限目录）。仅对 content:// 解析结果有意义。
    bool restricted = false;
    // 受限目录分享的原始 URI：「打开」按需复制时要用。
    String? sourceUri;

    if (rawPath.startsWith('file://')) {
      // file:// URI（ES 等文件管理器常用）：还原成真实路径即可，不复制。
      // 不还原的话后面 `File(path).existsSync()` 恒 false，压缩包进不了
      // 浏览页的 zip:// 虚拟视图，普通文件也会走成「找不到文件」。
      final decoded = Uri.tryParse(rawPath)?.toFilePath() ?? '';
      if (decoded.isNotEmpty) targetPath = decoded;
    } else if (rawPath.startsWith('content://')) {
      sourceUri = rawPath;
      try {
        final result = await _channel.invokeMethod('resolveContentUri', {'uri': rawPath});
        if (result != null && result['success'] == true) {
          final path = result['path'] as String;
          isCache = result['isCache'] as bool? ?? true;
          restricted = result['restricted'] as bool? ?? false;
          if (isCache) {
            // 仅当复制到应用私有缓存时才登记，便于后续写回原 content URI
            _resolvedUris[path] = rawPath;
          }
          targetPath = path;
        }
      } on PlatformException catch (e) {
        debugPrint('Error resolving content URI: $e');
        if (!context.mounted) return;
        final l10n = L10n.of(context);
        if (e.code == 'NO_PERMISSION') {
          await showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => AlertDialog(
              title: Text(l10n.share_permission_title),
              content: Text(l10n.share_permission_message),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(l10n.ui_confirm),
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(L10n.of(context).e7(e))));
        }
        return;
      } catch (e) {
        debugPrint('Error resolving content URI: $e');
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(L10n.of(context).e7(e))));
        }
        return;
      }
    }

    if (!context.mounted) return;
    final provider = context.read<FileManagerProvider>();

    // 冷启动竞态防护（2026-12-15）：HomeScreen 的 postFrame 里 init()
    // （恢复标签页 + 载入上次目录）与本次 intent 处理并发执行。若不等 init
    // 结束就发起定位导航，init 末尾的 loadDirectory(恢复路径 =
    // /storage/emulated/0) 会在我们的 loadDirectory(目标目录) 之后完成，
    // 把浏览页瞬间刷回根目录 —— 表现为「冷启动跳到 QQfile_recv 后立刻弹回
    // /storage/emulated/0」。热启动时 init 早已完成，此 await 立即返回。
    await provider.initDone;
    if (!context.mounted) return;

    // 「打开文件所在位置」允许两种情况：
    //  · 解析到文件原始真实路径 —— 定位原目录（含受限目录，浏览层有通道）；
    //  · 复制到应用私有 cache 的文件（WhatsApp / QQ 等私有 provider，原位置
    //    对外不可见）—— 定位到我们自己的 cache 目录。应用对自身私有目录有
    //    完整权限、可正常浏览（与 NP「定位到自家 cache」行为一致）。
    // 仅当解析结果既非真实路径也不在我们私有目录下时才禁用（理论上不出现）。
    final canLocate = !isCache || _isOwnPrivatePath(targetPath);

    // 免确认直取（2026-12-15 用户要求，对 SEND / VIEW 一视同仁）：
    // 实测 QQ「用其他应用打开」发的 intent 并非 VIEW（按 action 区分失效），
    // 且用户明确要求「无论什么格式，选 ZenFile 后直接跳到所在目录」。
    //  · 解析到原位置 → 直接跳到文件所在目录并滚动定位 + 高亮该文件；
    //  · 解析不到原位置（仅复制进 cache 的私有 provider）→ 直接打开文件本体。
    if (canLocate) {
      final lastSlash = targetPath.lastIndexOf('/');
      final parentPath = lastSlash > 0
          ? targetPath.substring(0, lastSlash)
          : targetPath;
      provider.setPendingBrowseNavigation(parentPath, [targetPath]);
      provider.setNavigateToBrowseTab(true);
      _popToHome(context);
      return;
    }

    // 不可定位：直接打开文件本体（受限目录先按需复制进 cache 再打开，
    // 登记写回映射，编辑后能存回原 URI；cache 副本已登记，直接打开）。
    if (restricted && sourceUri != null) {
      final copied = await _copyUriToCache(context, sourceUri);
      if (copied == null) return;
      targetPath = copied;
    }

    if (!context.mounted) return;
    if (provider.hasNativeViewer(targetPath)) {
      await provider.openFileNatively(context, targetPath);
    } else {
      await provider.openFile(context, targetPath);
    }
  }

  /// 把受限目录的 content URI 复制进应用 cache（「打开」前的必要步骤：
  /// FUSE 对 MANAGE_EXTERNAL_STORAGE 同样拦截，直接读会失败）。
  /// 返回缓存路径；失败（含用户可见的 SnackBar 提示）返回 null。
  static Future<String?> _copyUriToCache(
    BuildContext context,
    String sourceUri,
  ) async {
    try {
      final result = await _channel.invokeMethod('copyContentUriToCache', {
        'uri': sourceUri,
      });
      if (result != null && result['success'] == true) {
        final cachePath = result['path'] as String;
        _resolvedUris[cachePath] = sourceUri;
        return cachePath;
      }
      return null;
    } on PlatformException catch (e) {
      debugPrint('Error copying restricted file to cache: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(L10n.of(context).e7(e))));
      }
      return null;
    }
  }

  /// Writes edited file contents back to the original content URI.
  static Future<bool> saveContentUriFile(String cachePath, String content) async {
    final originalUri = _resolvedUris[cachePath];
    if (originalUri == null) return false;

    try {
      final bool? success = await _channel.invokeMethod<bool>('writeContentUri', {
        'uri': originalUri,
        'content': content,
      });
      return success ?? false;
    } catch (e) {
      debugPrint('Error saving to content URI: $e');
      return false;
    }
  }
}
