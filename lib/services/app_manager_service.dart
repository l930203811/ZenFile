import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart'; // XFile（分享列表构造）；实际发送走 NativeShareService
import 'native_share_service.dart';
import '../core/utils.dart';
import '../models/app_info_model.dart';

class AppManagerService {
  static const MethodChannel _channel = MethodChannel('com.sequl.zenfile/root_shizuku');

  static Future<List<AppInfoModel>> getInstalledApps({bool includeSystem = false}) async {
    try {
      final List<dynamic>? apps = await _channel.invokeMethod<List<dynamic>>(
        'getInstalledApps',
        {'includeSystem': includeSystem},
      );
      if (apps == null) return [];
      return apps.map((map) => AppInfoModel.fromMap(Map<dynamic, dynamic>.from(map))).toList();
    } catch (e) {
      return [];
    }
  }

  /// 包名 → 图标 Future / 字节。必须按包名 memoize（2026-12-03 修复）：
  /// 列表项里的 FutureBuilder 每次 build 都会重新调用 getAppIcon，快速滚动时
  /// future 实例不断变化 → FutureBuilder 把 snapshot 打回 waiting，明明拿到过
  /// 图标也退回默认文件夹图标；停下滚动才恢复。复用同一 Future 后
  /// `oldWidget.future == widget.future`，快照保持不变，原生调用也只发一次。
  static final Map<String, Future<Uint8List?>> _appIconFutures = {};
  static final Map<String, Uint8List?> _appIconBytes = {};

  /// 同一包名的图标请求全进程复用同一个 Future 实例。
  static Future<Uint8List?> getAppIcon(String packageName) {
    return _appIconFutures.putIfAbsent(
      packageName,
      () => _fetchAppIcon(packageName),
    );
  }

  /// 已完成的图标字节，供 FutureBuilder.initialData 同步填充，避免新进视口的
  /// 列表项首帧空白（Future 已在其它项完成时，本项不该再空一帧）。
  static Uint8List? peekAppIcon(String packageName) =>
      _appIconBytes[packageName];

  static Future<Uint8List?> _fetchAppIcon(String packageName) async {
    try {
      final Uint8List? iconBytes = await _channel.invokeMethod<Uint8List>(
        'getAppIcon',
        {'packageName': packageName},
      );
      _appIconBytes[packageName] = iconBytes;
      return iconBytes;
    } catch (e) {
      _appIconBytes[packageName] = null;
      return null;
    }
  }

  static Future<Uint8List?> getApkIcon(String apkPath) async {
    try {
      final Uint8List? iconBytes = await _channel.invokeMethod<Uint8List>(
        'getApkIcon',
        {'apkPath': apkPath},
      );
      return iconBytes;
    } catch (e) {
      return null;
    }
  }

  static Future<bool> launchApp(String packageName) async {
    try {
      final bool? success = await _channel.invokeMethod<bool>(
        'launchApp',
        {'packageName': packageName},
      );
      return success ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> openAppDetails(String packageName) async {
    try {
      final bool? success = await _channel.invokeMethod<bool>(
        'openAppDetails',
        {'packageName': packageName},
      );
      return success ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> uninstallApp(String packageName) async {
    try {
      final bool? success = await _channel.invokeMethod<bool>(
        'uninstallApp',
        {'packageName': packageName},
      );
      return success ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> checkUsageStatsPermission() async {
    try {
      final bool? success = await _channel.invokeMethod<bool>('checkUsageStatsPermission');
      return success ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> requestUsageStatsPermission() async {
    try {
      final bool? success = await _channel.invokeMethod<bool>('requestUsageStatsPermission');
      return success ?? false;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> changeAppIcon(String aliasName) async {
    try {
      final bool? success = await _channel.invokeMethod<bool>(
        'changeAppIcon',
        {'alias': aliasName},
      );
      return success ?? false;
    } catch (e) {
      return false;
    }
  }

  /// 把导入的图片作为桌面快捷方式图标钉到桌面。
  ///
  /// 返回原生上报的**真实**结果（旧实现无论成败都返回 true）：
  /// - `added`：用户确认，已添加成功
  /// - `cancelled`：用户取消，或启动器长时间无响应（超时兜底）
  /// - `unsupported`：系统/启动器不支持自动添加（需引导用户手动添加）
  /// - `error`：图片不存在、解码失败或原生异常
  static Future<String> addHomeScreenShortcut({String? path}) async {
    try {
      final String? status = await _channel.invokeMethod<String>(
        'addHomeScreenShortcut',
        {'path': path},
      );
      return status ?? 'error';
    } catch (e) {
      return 'error';
    }
  }

  /// 把导入的图片作为 1×1 启动小组件钉到桌面。
  ///
  /// 小组件由启动器绘制，可承载运行时图片，且在所有启动器上都可用，
  /// 用于兜底「部分 ROM 禁用了快捷方式钉图」的场景。返回值含义同
  /// [addHomeScreenShortcut]。
  static Future<String> requestPinIconWidget() async {
    try {
      final String? status =
          await _channel.invokeMethod<String>('requestPinIconWidget');
      return status ?? 'error';
    } catch (e) {
      return 'error';
    }
  }

  // --- New APK Backup, Share, Restore, and Batch Features ---

  /// 备份 APK，返回备份文件路径（成功）或 null（失败）。
  /// 使用 Android 原生方法在后台线程执行，避免阻塞 UI 线程和内存问题。
  static Future<String?> backupApp(AppInfoModel app) async {
    try {
      final backupDir = Directory('/storage/emulated/0/ZenFile/Backups/Apps');
      if (!backupDir.existsSync()) {
        backupDir.createSync(recursive: true);
      }

      final cleanName = app.name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final version = app.version.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');

      if (app.splitSourceDirs.isEmpty) {
        // 单 APK：使用原生方法复制文件（10分钟超时）
        final destPath = p.join(backupDir.path, '${cleanName}_v$version.apk');
        try {
          final result = await _channel
              .invokeMethod<bool>('copyFile', {
                'source': app.sourceDir,
                'dest': destPath,
              })
              .timeout(const Duration(minutes: 10));
          if (result == true && await File(destPath).exists()) {
            return destPath;
          }
        } catch (e) {
          debugPrint('Native copyFile failed: $e');
          // 降级到 Dart 流式复制
          try {
            final source = File(app.sourceDir);
            final dest = File(destPath);
            await source.openRead().pipe(dest.openWrite());
            if (await dest.exists()) {
              return destPath;
            }
          } catch (e2) {
            debugPrint('Dart fallback copy failed: $e2');
          }
        }
        return null;
      } else {
        // Split APK：使用原生方法创建 ZIP（10分钟超时）
        final destPath = p.join(backupDir.path, '${cleanName}_v$version.apks');
        try {
          final result = await _channel
              .invokeMethod<bool>('createZip', {
                'basePath': app.sourceDir,
                'splitPaths': app.splitSourceDirs,
                'destPath': destPath,
              })
              .timeout(const Duration(minutes: 10));
          if (result == true && await File(destPath).exists()) {
            return destPath;
          }
        } catch (e) {
          debugPrint('Native createZip failed: $e');
          // 降级到 Dart 创建 ZIP
          try {
            final encoder = ZipFileEncoder();
            encoder.create(destPath);
            final baseFile = File(app.sourceDir);
            if (baseFile.existsSync()) {
              encoder.addFile(baseFile, 'base.apk');
            }
            for (final splitPath in app.splitSourceDirs) {
              final splitFile = File(splitPath);
              if (splitFile.existsSync()) {
                encoder.addFile(splitFile, p.basename(splitPath));
              }
            }
            encoder.close();
            if (await File(destPath).exists()) {
              return destPath;
            }
          } catch (e2) {
            debugPrint('Dart fallback zip failed: $e2');
          }
        }
        return null;
      }
    } catch (e) {
      debugPrint('Error backing up app: $e');
      return null;
    }
  }

  /// 通过系统文件管理器打开指定目录
  static Future<bool> openDirectory(String path) async {
    try {
      await _channel.invokeMethod('openDirectory', {'path': path});
      return true;
    } catch (e) {
      debugPrint('Error opening directory: $e');
      return false;
    }
  }

  static Future<void> batchBackupApps(
    List<AppInfoModel> apps,
    void Function(int current, int total) onProgress,
  ) async {
    int current = 0;
    final total = apps.length;
    for (final app in apps) {
      await backupApp(app);
      current++;
      onProgress(current, total);
    }
  }

  static Future<void> shareAppApk(AppInfoModel app) async {
    try {
      final List<XFile> filesToShare = [];

      final baseFile = File(app.sourceDir);
      if (baseFile.existsSync()) {
        filesToShare.add(XFile(baseFile.path, name: '${app.name}.apk'));
      }

      for (final splitPath in app.splitSourceDirs) {
        final splitFile = File(splitPath);
        if (splitFile.existsSync()) {
          filesToShare.add(XFile(splitFile.path, name: p.basename(splitPath)));
        }
      }

      if (filesToShare.isNotEmpty) {
        // 原生分享通道（ClipData 双保险，修复 vivo 智慧小窗授权丢失），见 NativeShareService
        await NativeShareService.shareFiles(
          filesToShare.map((f) => f.path).toList(),
          text: 'Sharing APK for ${app.name}',
        );
      }
    } catch (e) {
      debugPrint('Error sharing app: $e');
    }
  }

  static Future<void> batchShareAppApks(List<AppInfoModel> apps) async {
    try {
      final List<XFile> filesToShare = [];
      for (final app in apps) {
        final baseFile = File(app.sourceDir);
        if (baseFile.existsSync()) {
          filesToShare.add(XFile(baseFile.path, name: '${app.name}.apk'));
        }

        for (final splitPath in app.splitSourceDirs) {
          final splitFile = File(splitPath);
          if (splitFile.existsSync()) {
            filesToShare.add(XFile(splitFile.path, name: '${app.name}_${p.basename(splitPath)}'));
          }
        }
      }

      if (filesToShare.isNotEmpty) {
        // 原生分享通道（ClipData 双保险，修复 vivo 智慧小窗授权丢失），见 NativeShareService
        await NativeShareService.shareFiles(
          filesToShare.map((f) => f.path).toList(),
          text: 'Sharing APKs of selected apps',
        );
      }
    } catch (e) {
      debugPrint('Error batch sharing apps: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> listBackups() async {
    final List<Map<String, dynamic>> backups = [];
    try {
      final backupDir = Directory('/storage/emulated/0/ZenFile/Backups/Apps');
      if (!backupDir.existsSync()) return [];

      final List<FileSystemEntity> entities = backupDir.listSync();
      for (final entity in entities) {
        if (entity is File) {
          final name = p.basename(entity.path);
          // effectiveExtensionWithDot：忽略 IM（QQ / 微信）追加的序号后缀
          // （`app.apk.1` → `.apk`），否则被 QQ 传过的备份包不会出现在列表里。
          final ext = FileUtils.effectiveExtensionWithDot(entity.path);
          if (ext == '.apk' || ext == '.apks') {
            final stat = entity.statSync();

            // Try to parse app name and version from filename (e.g. WhatsApp_v2.23.apk)
            String appName = p.basenameWithoutExtension(
              FileUtils.stripImAppendedSuffix(entity.path),
            );
            String version = 'unknown';

            final vIndex = appName.lastIndexOf('_v');
            if (vIndex != -1) {
              version = appName.substring(vIndex + 2);
              appName = appName.substring(0, vIndex);
            }

            backups.add({
              'name': appName.replaceAll('_', ' '),
              'packageName': name, // Store original filename as unique package identifier
              'version': version,
              'apkSize': stat.size,
              'installTime': stat.modified,
              'path': entity.path,
              'isApks': ext == '.apks',
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error listing backups: $e');
    }
    // Sort by modification date (newest first)
    backups.sort((a, b) => (b['installTime'] as DateTime).compareTo(a['installTime'] as DateTime));
    return backups;
  }

  static Future<bool> deleteBackup(String path) async {
    try {
      final file = File(path);
      if (file.existsSync()) {
        file.deleteSync();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error deleting backup: $e');
      return false;
    }
  }

  static Future<bool> installSplitApks(List<String> apkPaths) async {
    try {
      final bool? success = await _channel.invokeMethod<bool>(
        'installSplitApks',
        {'apkPaths': apkPaths},
      );
      return success ?? false;
    } catch (e) {
      debugPrint('Error installing split APKs: $e');
      return false;
    }
  }

  /// 单 APK 安装：用 ACTION_VIEW + FileProvider，优先指定系统包安装器，
  /// 避免多安装器设备弹出"打开方式"选择器。
  static Future<bool> installApk(String apkPath) async {
    try {
      final bool? success = await _channel.invokeMethod<bool>(
        'installApk',
        {'apkPath': apkPath},
      );
      return success ?? false;
    } catch (e) {
      debugPrint('Error installing APK: $e');
      return false;
    }
  }
}

