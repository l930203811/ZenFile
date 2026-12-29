import 'dart:async';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';

import '../../core/icon_fonts/broken_icons.dart';
import '../../services/apk_installer_service.dart';
import '../../services/net_proxy_service.dart';
import '../../services/preferences_service.dart';
import '../../services/update_apk_cache.dart';
import '../../services/update_check_service.dart';
import '../../services/webdav_debug_log.dart';

/// 「版本更新」全屏页面（入口在左抽屉：设置 与 关于ZenFile 之间）。
///
/// 结构：
/// ① GitHub 版本检测卡片 —— 打开页面自动检测一次，失败/想重查可手动重试；
///    发现新版本后按设备 ABI 匹配 Release 资产，应用内下载并走统一安装链路
///    [ApkInstallerService.installApk]（含 VirusTotal 扫描等既有逻辑）；
///    同时展示该 Release 的**更新日志**（可滚动查看 + 一键复制，方便用户自行翻译）。
/// ② 网盘下载链接（自「关于」页迁移）。
/// ③ 当前版本更新日志（自「关于」页迁移，硬编码中英双语）。
class UpdateScreen extends StatefulWidget {
  const UpdateScreen({super.key});

  @override
  State<UpdateScreen> createState() => _UpdateScreenState();
}

enum _CheckState { checking, latest, hasUpdate, failed }

class _UpdateScreenState extends State<UpdateScreen> {
  static const String _releasePageUrl =
      'https://github.com/l930203811/ZenFile/releases/latest';

  _CheckState _state = _CheckState.checking;
  String _currentVersion = '';

  /// 远端最新 tag（如 `v2.1.7`）。**「已是最新」时也展示它** ——
  /// 用户据此分辨「真的联网查到了」还是「失败被静默吞掉」。
  String _remoteVersion = '';
  String _pageUrl = _releasePageUrl;
  List<UpdateAsset> _assets = const <UpdateAsset>[];

  /// 远端 Release 的更新日志正文（Markdown 原文）。
  /// 只有 API 通道拿得到；网页降级通道为空 ⇒ 界面显示 [update_changelog_empty]。
  String _releaseNotes = '';

  /// 失败原因与 HTTP 状态码（决定提示文案；旧实现所有失败共用一句通用文案）。
  UpdateCheckError? _error;
  int? _httpStatus;

  /// 是否用过降级通道（网页 302）。用过 ⇒ 界面标注「无法应用内下载」。
  bool _usedFallback = false;

  /// 最近一次检测完成的时间。
  DateTime? _checkedAt;

  /// 自定义更新源（镜像 / 自建接口）地址；空 = GitHub 官方源。
  String _apiUrlOverride = '';

  /// 「启动时弹窗提醒」总开关。与启动弹窗的「不再提醒」按钮共用同一个存储键
  /// （`update_prompt_enabled`）⇒ 用户在任何一处改，另一处立刻反映同样的值。
  bool _updatePromptEnabled = true;

  bool _downloading = false;
  double? _downloadProgress; // null = 服务器未给 contentLength，用不确定进度条

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _apiUrlOverride = PreferencesService.getUpdateApiUrl();
    _updatePromptEnabled = PreferencesService.getUpdatePromptEnabled();
    try {
      final info = await PackageInfo.fromPlatform();
      _currentVersion = info.version;
    } catch (_) {
      _currentVersion = '';
    }
    await _check();
  }

  Future<void> _check() async {
    setState(() {
      _state = _CheckState.checking;
      _assets = const <UpdateAsset>[];
    });

    // 检测逻辑已抽到 [UpdateCheckService]（可注入、可单测）。旧实现写在 State 里，
    // 于是「没有真实新版本就永远测不了」「失败原因分不出来」两件事无解。
    // 关键修复（都在 service 里）：读响应体带超时、整次检测有总上限、
    // 拿不到本机版本号不再谎报「已是最新」、失败按原因分类、多通道自动降级。
    final result = await UpdateCheckService(
      apiUrlOverride: _apiUrlOverride,
      httpProxyProvider: NetProxyService.getHttpProxy,
      logger: WebdavDebugLog.log,
    ).check(_currentVersion);

    if (!mounted) return;
    setState(() {
      _remoteVersion = result.remoteVersion;
      _pageUrl = result.pageUrl.isNotEmpty ? result.pageUrl : _releasePageUrl;
      _assets = result.assets;
      // GitHub 的 release body 是 CRLF 原文，统一成 LF：Flutter 的 Text 对
      // `\r\n` 会多渲染一个空行，正文里每行之间都被拉开。
      _releaseNotes = result.releaseNotes.replaceAll('\r\n', '\n');
      _error = result.error;
      _httpStatus = result.httpStatus;
      _usedFallback = result.usedFallback;
      _checkedAt = DateTime.now();
      if (!result.ok) {
        _state = _CheckState.failed;
      } else {
        _state = result.hasUpdate ? _CheckState.hasUpdate : _CheckState.latest;
      }
    });
  }

  /// 按设备 ABI 选择最匹配的 APK 资产；无匹配则回退到第一个 .apk。
  Future<String?> _pickAssetUrl() async {
    if (_assets.isEmpty) return null;
    final abis = <String>[];
    if (Platform.isAndroid) {
      try {
        final info = await DeviceInfoPlugin().androidInfo;
        abis.addAll(info.supportedAbis);
      } catch (_) {}
    }
    for (final abi in abis) {
      for (final a in _assets) {
        if (a.name.contains(abi)) return a.url;
      }
    }
    for (final a in _assets) {
      if (a.name.endsWith('.apk')) return a.url;
    }
    return null;
  }

  Future<void> _downloadAndInstall() async {
    if (_downloading) return;
    final url = await _pickAssetUrl();
    if (url == null) {
      // 没有可下载资产（例如降级到了网页通道）→ 退回浏览器打开 Release 页
      await _openUrl(_pageUrl);
      return;
    }
    setState(() {
      _downloading = true;
      _downloadProgress = 0;
    });
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    // catch 里要删掉半成品，故路径在 try 外声明；解析本身留在 try 内
    // （解析若抛错也必须落到统一的失败分支，不能让按钮永远停在「下载中」）。
    String? filePath;
    try {
      // 目标路径 + 清理都交给 [UpdateApkCache]（安装包缓存的唯一管理者）：
      // 下载前先清掉历史更新包 —— 用户点「下载安装」就说明上一轮已经结束，
      // 而自动下载走系统安装器时应用拿不到「装完了没」的回报，只能挑这种
      // 「上一轮必然已结束」的时机做清理。
      final file = await UpdateApkCache.targetFile(_remoteVersion);
      filePath = file.path;
      await UpdateApkCache.sweep(keepPath: file.path);
      final req = await client
          .getUrl(Uri.parse(url))
          .timeout(const Duration(seconds: 15));
      req.headers.set(HttpHeaders.userAgentHeader, 'ZenFile-Update-Checker');
      final resp = await req.close().timeout(const Duration(seconds: 15));
      if (resp.statusCode != 200) {
        throw HttpException('HTTP ${resp.statusCode}');
      }
      final sink = file.openWrite();
      final total = resp.contentLength; // -1 表示未知
      var received = 0;
      // 下载同样要有超时：半开连接会让 `await for` 永远挂着（与检测同源的问题，
      // 在这里表现为「进度条永远停在某个百分比、也不报错」）。
      await for (final chunk in resp.timeout(
        const Duration(seconds: 30),
        onTimeout: (sink) =>
            sink.addError(TimeoutException('download stalled')),
      )) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0 && mounted) {
          setState(() => _downloadProgress = received / total);
        }
      }
      await sink.flush();
      await sink.close();
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _downloadProgress = null;
      });
      // 走统一安装链路（VirusTotal 扫描开关、系统安装器等逻辑与文件管理器一致）
      // 装完之后不在这里删：走系统安装器时无法得知用户何时确认，
      // 立刻删会让安装器读不到文件（详见 [UpdateApkCache] 的说明）。
      await ApkInstallerService.installApk(context, file.path);
    } catch (_) {
      // 下载失败/被取消留下的半成品必须立刻删掉：它不会被复用（重下会覆盖），
      // 留着只会一个版本一个文件地堆在私有缓存里。
      if (filePath != null) await UpdateApkCache.discard(filePath);
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _downloadProgress = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(L10n.of(context).update_download_failed),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      client.close();
    }
  }

  Future<void> _openUrl(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  /// 把更新日志正文整段写进剪贴板 —— 用户常需要拿到原文去翻译 / 转发。
  ///
  /// 只复制正文（不带「发现新版本 vX」之类的界面文案），这样粘出去的就是
  /// 干净的 release notes。
  Future<void> _copyChangelog() async {
    if (_releaseNotes.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = L10n.of(context);
    await Clipboard.setData(ClipboardData(text: _releaseNotes));
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.msg4fb42e6e), // 「已复制到剪贴板」
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// 清除「已忽略该版本」标记，让下次启动重新弹窗提示。
  Future<void> _restoreIgnoredPrompt() async {
    await PreferencesService.saveIgnoredUpdateVersion('');
    if (!mounted) return;
    setState(() {});
  }

  /// 开关「启动时弹窗提醒」。
  ///
  /// 只写一个键（`update_prompt_enabled`），启动弹窗的「不再提醒」按钮写的是**同一个键**
  /// ⇒ 两处天然同步，不存在「页面上开着、启动却不弹」这种自相矛盾。
  Future<void> _setUpdatePromptEnabled(bool value) async {
    setState(() => _updatePromptEnabled = value);
    await PreferencesService.saveUpdatePromptEnabled(value);
  }

  /// 当前显示的远端版本是否已被用户「忽略」（即启动弹窗不会再提示它）。
  ///
  /// 判据与 [main.dart] 的启动弹窗**完全一致**（走同一个存储键、同一个比较），
  /// 否则会出现「这里说已忽略、启动却还弹」这种自相矛盾。
  bool _isRemoteIgnored() {
    if (_remoteVersion.isEmpty) return false;
    return UpdateCheckService.isVersionIgnored(
      _remoteVersion,
      PreferencesService.getIgnoredUpdateVersion(),
    );
  }

  /// 失败提示：按原因分类。
  ///
  /// 旧实现所有失败共用一句「检查更新失败，请检查网络连接后重试」——
  /// 用户既分不清是没网、超时，还是被 GitHub 限速（未认证 60 次/小时/IP，
  /// 国内共享出口极易触发），也就无从采取正确的下一步。
  String _errorText(L10n l10n) {
    switch (_error) {
      case UpdateCheckError.network:
        return l10n.update_err_network;
      case UpdateCheckError.timeout:
        return l10n.update_err_timeout;
      case UpdateCheckError.rateLimited:
        return l10n.update_err_rate_limit;
      case UpdateCheckError.http:
        return l10n.update_err_http('${_httpStatus ?? '?'}');
      case UpdateCheckError.malformed:
        return l10n.update_err_malformed;
      case UpdateCheckError.versionUnknown:
        return l10n.update_err_version_unknown;
      case UpdateCheckError.unknown:
      case null:
        return l10n.update_check_failed;
    }
  }

  /// 「已是最新」时的自证信息：远端实际 tag + 本次检查时间。
  String _metaLine(L10n l10n) {
    final parts = <String>[];
    if (_remoteVersion.isNotEmpty) {
      parts.add(l10n.update_remote_version(_remoteVersion));
    }
    final t = _checkedAt;
    if (t != null) {
      final hh = t.hour.toString().padLeft(2, '0');
      final mm = t.minute.toString().padLeft(2, '0');
      parts.add(l10n.update_checked_at('$hh:$mm'));
    }
    return parts.join(' · ');
  }

  /// 自定义更新源（镜像 / 自建接口）。
  ///
  /// 留空 = GitHub 官方接口。校验规则直接复用
  /// [UpdateCheckService.isValidCustomUrl]，不在 UI 里再写一遍。
  Future<void> _openSourceDialog() async {
    final l10n = L10n.of(context);
    final theme = Theme.of(context);
    final controller = TextEditingController(text: _apiUrlOverride);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (_, value, __) {
          final valid = UpdateCheckService.isValidCustomUrl(value.text);
          return AlertDialog(
            title: Text(l10n.update_source_dialog_title),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.update_source_dialog_desc,
                  style: const TextStyle(fontSize: 12.5, height: 1.5),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  maxLines: 2,
                  minLines: 1,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: InputDecoration(
                    hintText: l10n.update_source_hint,
                    hintStyle: const TextStyle(fontSize: 12),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                if (!valid) ...[
                  const SizedBox(height: 8),
                  Text(
                    l10n.update_source_invalid,
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
              ),
              TextButton(
                // 地址非法时直接禁用「确定」，比让它失败一次再报错更清楚
                onPressed: valid ? () => Navigator.pop(ctx, true) : null,
                child: Text(MaterialLocalizations.of(ctx).okButtonLabel),
              ),
            ],
          );
        },
      ),
    );

    final value = controller.text.trim();
    controller.dispose();
    if (saved != true) return;

    await PreferencesService.saveUpdateApiUrl(value);
    if (!mounted) return;
    setState(() => _apiUrlOverride = value);
    await _check();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = L10n.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.ui_view_update), centerTitle: true),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _buildGitHubCheckCard(theme, l10n),
          const SizedBox(height: 16),
          _buildDownloadLinksCard(theme, l10n),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              l10n.msg305734ce,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          _buildChangelogList(theme, l10n),
        ],
      ),
    );
  }

  // ── ① GitHub 版本检测 ──────────────────────────────────────────────

  Widget _buildGitHubCheckCard(ThemeData theme, L10n l10n) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary.withValues(alpha: 0.08),
            theme.colorScheme.secondary.withValues(alpha: 0.04),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // 标题图标 = 「系统更新」箭头（原来用 Broken.refresh，和右侧「重试」
              // 按钮的 refresh_2 撞脸，看不出这是「版本检测」而不是「刷新」）。
              Icon(
                Icons.system_update_alt_rounded,
                size: 18,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.update_github_check,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.9),
                  ),
                ),
              ),
              if (_state != _CheckState.checking && !_downloading)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: l10n.update_retry,
                  icon: Icon(
                    Broken.refresh_2,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  onPressed: _check,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l10n.update_current_version(
              _currentVersion.isEmpty ? '—' : _currentVersion,
            ),
            style: TextStyle(
              fontSize: 13,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 4),
          // 更新源：刻意放在本页而不是设置页 —— 它是「版本更新」专属配置，
          // 改完可立刻重试，也让用户一眼看清当前是不是走了镜像。
          GestureDetector(
            onTap: _openSourceDialog,
            behavior: HitTestBehavior.opaque,
            child: Row(
              children: [
                Icon(
                  Icons.cloud_outlined,
                  size: 13,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${l10n.update_source_label} · '
                    '${_apiUrlOverride.isEmpty ? l10n.update_source_default : l10n.update_source_custom}',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // 启动时「发现新版本」弹窗的总开关（与弹窗里的「不再提醒」同一个键）。
          // 关掉后启动检测连网络都不发（见 main.dart 的 _checkUpdateOnStartup）。
          Row(
            children: [
              Icon(
                Icons.notifications_active_outlined,
                size: 13,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.update_startup_prompt,
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ),
              Switch(
                value: _updatePromptEnabled,
                activeColor: theme.colorScheme.primary,
                onChanged: _setUpdatePromptEnabled,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildCheckStatus(theme, l10n),
        ],
      ),
    );
  }

  Widget _buildCheckStatus(ThemeData theme, L10n l10n) {
    switch (_state) {
      case _CheckState.checking:
        return Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              l10n.update_checking,
              style: TextStyle(
                fontSize: 13.5,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
              ),
            ),
          ],
        );
      case _CheckState.latest:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.update_latest,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: 0.85,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            // 「已是最新」必须能自证：显示远端实际 tag 与检查时间，用户才能分辨
            // 「真的联网查到了」还是「请求失败被静默吞掉」。
            if (_metaLine(l10n).isNotEmpty) ...[
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 26),
                child: Text(
                  _metaLine(l10n),
                  style: TextStyle(
                    fontSize: 11.5,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ],
          ],
        );
      case _CheckState.failed:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 18,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorText(l10n),
                    style: TextStyle(
                      fontSize: 13.5,
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: 0.85,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                FilledButton.tonalIcon(
                  onPressed: _check,
                  icon: const Icon(Broken.refresh_2, size: 16),
                  label: Text(l10n.update_retry),
                ),
                const SizedBox(width: 10),
                TextButton.icon(
                  onPressed: () => _openUrl(_releasePageUrl),
                  icon: Icon(
                    Icons.open_in_new,
                    size: 14,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                  label: Text(
                    l10n.update_view_github,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      case _CheckState.hasUpdate:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.new_releases_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.update_new_version(_remoteVersion),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            // 降级到网页通道时拿不到 assets ⇒ 只能跳浏览器。
            // 这里如实说明，避免用户以为「下载安装」按钮坏了。
            if (_usedFallback && _assets.isEmpty) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.update_degraded_hint,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            // 用户曾在启动弹窗里点过「忽略」⇒ 给他一个恢复入口
            // （否则「不再弹窗」是个不可逆操作，点错了没法挽回）。
            if (_isRemoteIgnored()) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    size: 14,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.update_ignored_hint,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _restoreIgnoredPrompt,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: Text(
                      l10n.ui_restore_default,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            _buildChangelogBlock(theme, l10n),
            const SizedBox(height: 12),
            if (_downloading) ...[
              LinearProgressIndicator(
                value: _downloadProgress,
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 6),
              Text(
                _downloadProgress == null
                    ? l10n.update_downloading
                    : '${l10n.update_downloading} ${(_downloadProgress! * 100).toStringAsFixed(0)}%',
                style: TextStyle(
                  fontSize: 12.5,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ] else
              Row(
                children: [
                  FilledButton.icon(
                    onPressed: _downloadAndInstall,
                    icon: const Icon(Broken.document_download, size: 16),
                    label: Text(l10n.update_download_install),
                  ),
                  const SizedBox(width: 10),
                  TextButton.icon(
                    onPressed: () => _openUrl(_pageUrl),
                    icon: Icon(
                      Icons.open_in_new,
                      size: 14,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                    label: Text(
                      l10n.update_view_github,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        );
    }
  }

  // ── ①.5 远端 Release 的更新日志（查看 + 复制） ──────────────────────

  /// 远端 Release 的更新日志：可滚动查看（正文可选中）+ 一键复制。
  ///
  /// 为什么按纯文本呈现而不是渲染 Markdown：**这个功能不值得新增依赖**（pubspec
  /// 是红线）。GitHub 的 release notes 本身就是 Markdown 原文，原样展示既不失真，
  /// 也正好方便用户整段复制出去翻译 —— 那才是本区块的主要用途。
  Widget _buildChangelogBlock(ThemeData theme, L10n l10n) {
    final hasNotes = _releaseNotes.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.article_outlined,
              size: 15,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                l10n.msg305734ce, // 「更新日志」
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                ),
              ),
            ),
            if (hasNotes)
              TextButton.icon(
                onPressed: _copyChangelog,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: Icon(
                  Broken.copy,
                  size: 14,
                  color: theme.colorScheme.primary,
                ),
                label: Text(
                  l10n.ui_copy,
                  style: const TextStyle(fontSize: 12.5),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          // ⚠️ 高度必须有界：外层是本页的 ListView，这里再套滚动容器时若不给
          // maxHeight，会直接抛「Vertical viewport was given unbounded height」。
          constraints: const BoxConstraints(maxHeight: 220),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
            ),
          ),
          child: hasNotes
              ? Scrollbar(
                  child: SingleChildScrollView(
                    child: SelectableText(
                      _releaseNotes,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.55,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.8,
                        ),
                      ),
                    ),
                  ),
                )
              : Text(
                  // 网页降级通道拿不到正文 ⇒ 明确告知，而不是给一块空白。
                  l10n.update_changelog_empty,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.5,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
        ),
      ],
    );
  }

  // ── ② 网盘下载链接（自「关于」页迁移） ──────────────────────────────

  Widget _buildDownloadLinksCard(ThemeData theme, L10n l10n) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.download_rounded,
                size: 18,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                l10n.zenfilev1041,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildDownloadLink(
            theme,
            l10n.msg9d287020,
            'https://1820255615.share.123pan.cn/123pan/WrRojv-JHpnA?pwd=hBR2',
            Icons.cloud_outlined,
          ),
          const SizedBox(height: 8),
          _buildDownloadLink(
            theme,
            l10n.msgb2b41b6a,
            'https://115cdn.com/s/swsho4j3hc6?password=m490',
            Icons.cloud_queue,
          ),
          const SizedBox(height: 8),
          _buildDownloadLink(
            theme,
            l10n.msg77ee718b,
            'https://pan.baidu.com/s/1kYSfzTriRXwQPRL_c5Awig?pwd=xg94',
            Icons.cloud_circle,
          ),
          const SizedBox(height: 8),
          _buildDownloadLink(
            theme,
            l10n.msgbff1432a,
            'https://pan.quark.cn/s/e6081a88d463',
            Icons.cloud,
          ),
          const SizedBox(height: 8),
          _buildDownloadLink(
            theme,
            l10n.msge03395d0,
            'https://mypikpak.com/s/VOxGdQB3fVNO32sq_I3o2Wkmo2',
            Icons.flight,
          ),
        ],
      ),
    );
  }

  Widget _buildDownloadLink(
    ThemeData theme,
    String name,
    String url,
    IconData icon,
  ) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _openUrl(url),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceVariant.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color: theme.colorScheme.primary.withValues(alpha: 0.7),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                ),
              ),
            ),
            Icon(
              Icons.open_in_new,
              size: 14,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.35),
            ),
          ],
        ),
      ),
    );
  }

  // ── ③ 更新日志（自「关于」页迁移，硬编码中英双语，不走 l10n） ──────
  //
  // 2026-09-28 改版（用户要求）：
  //   · **不再「只留当前版本一张卡片」** —— 旧版本日志**保留**，只是默认**折叠**；
  //   · 当前版本**始终展开**（用户要求「新版本日志不要折叠」）；
  //   · 每张卡片**各带一个复制按钮**，把该版中英双语全文复制为**纯文本** ——
  //     用户常需要粘到别处（翻译工具 / 聊天 / 论坛）阅读；
  //   · 界面与复制文本**同源**（都自 [_Changelog] 生成）⇒ 不会出现
  //     「界面改了、复制出去的还是旧文案」这种偏移。
  //
  // 换版时只做两件事：① 在 [_changelogs] **最前面**插入新版本的 [_Changelog]；
  // ② 把 [_latestChangelogVersion] 改成新版本号。其余卡片会自动变为折叠态。

  /// 当前版本（那张始终展开、不可折叠的卡片）的版本号。
  static const String _latestChangelogVersion = 'v3.9.11';

  /// 全部版本的更新日志，**最新在最前**。
  static const List<_Changelog> _changelogs = <_Changelog>[
    _v3911,
    _v3910,
    _v399,
    _v398,
    _v397,
    _v396,
    _v395,
    _v394,
    _v393,
    _v392,
    _v391,
    _v390,
    _v389,
    _v388,
    _v387,
    _v386,
    _v385,
    _v384,
    _v383,
    _v382,
    _v381,
    _v380,
    _v379,
    _v378,
    _v377,
    _v376,
    _v375,
    _v374,
    _v373,
    _v372,
    _v371,
    _v370,
    _v368,
    _v367,
    _v366,
    _v365,
    _v364,
    _v363,
    _v362,
    _v361,
    _v360,
    _v359,
    _v358,
    _v357,
    _v356,
    _v355,
    _v354,
    _v353,
    _v352,
    _v351,
    _v350,
    _v341,
    _v340,
    _v330,
    _v320,
  ];

  /// ── 当前版本：v3.9.11 ──────────────────────────────────────────────
  static const _Changelog _v3911 = _Changelog(
    version: 'v3.9.11',
    date: '2026-12-29',
    zh: [
      _ChangeSection('✨ 新增 / 优化', [
        '存储分析全面升级（对标 ES 文件分析器）：新增「文件分析器」，一次扫描即可查出大文件、重复文件、空文件、空文件夹、安装包、压缩包、临时文件、相似图片、相似视频九类结果，切换类别不再重复扫描；容量总览改为按分类占比显示的扇形图，图例与扇形颜色一一对应；「分类明细」收进可折叠面板并移到顶部',
        '垃圾清理并入存储分析：新增雷达式扫描入口，点击一次「开始扫描分析」即可同时完成垃圾文件、大文件、重复文件等全部检测，垃圾清理与其它维度并列成标签页，扫描完成后可直接勾选清理',
        '重复文件扫描范围与判定方式完全可自定义：可指定扫描目录、最小文件体积、包含的扩展名、排除的关键词，并在「严格比对」与「快速判定」两种判定口径间选择，还原「保留最新 / 保留最旧 / 手动选择」三种保留策略',
        '文件名显示行数可调：在浏览与分类页设置中可选择单行、三行或最多八行显示，长文件名不再被过早截断',
        '音源插件新增：支持洛雪风格的事件模型音源脚本，可自定义搜索源并在线搜索歌曲与歌词',
        '播放队列全面升级：队列持久化保存、重启应用不丢；按文件夹自动拆分为多个队列并高亮当前队列；支持新建自定义队列、勾选导入现有队列歌曲、单曲「添加到队列」，清空当前队列会立即停止播放',
        '在线试听队列与本地队列彻底隔离，可直接下载在线试听歌曲到本地；定时关闭改为底部弹窗并自动避开软键盘',
        '7z 压缩：新增 7z 格式创建与带密码解压，密码错误时给出提示且不强制关闭解压界面',
        '压缩与备份支持双密码校验：备份加密勾选后才展示「密码 + 确认密码」两行输入，压缩的密码项也收进「更多」下拉菜单',
      ]),
      _ChangeSection('✨ 修复', [
        '修复查看超大 HEIC / HEIF 照片时因内存不足导致应用闪退的问题',
        '修复存储分析中大文件列表显示为空白的问题',
        '修复后台播放后重新进入播放器时音频频谱消失的问题',
        '修复快传配对码输入框与按钮未对齐的问题',
        '修复定时关闭、压缩与备份等弹窗的输入框被软键盘遮挡的问题',
        '修复复制 / 剪切任务完成后剪贴板面板未自动关闭的问题',
      ]),
      _ChangeSection('📦 其他', [
        '「打开方式」记住上次选择：选过「仅一次」的外部应用会置顶并默认勾选，本应用排在第二行',
      ]),
    ],
    en: [
      _ChangeSection('✨ New / Improvements', [
        'Storage analysis overhauled (modeled on ES File Analyzer): a new File Analyzer scans once and reports nine categories — large files, duplicates, empty files, empty folders, APKs, archives, temp files, similar images and similar videos — so switching categories no longer rescans; the capacity overview is now a segmented ring where each slice color matches its legend entry; "Category details" collapses into a foldable panel moved to the top',
        'Junk cleanup folded into storage analysis: a radar-style scan entry point analyzes junk files, large files, duplicates and more in a single pass; junk cleanup now sits alongside the other dimensions as a tab, and scanned items can be selected and cleaned up right away',
        'Duplicate scanning is fully customizable: choose the scan directory, minimum file size, included extensions, excluded keywords, pick between strict comparison and quick matching, and choose whether to keep the newest, the oldest, or select manually',
        'Filename line count is adjustable: browsing and category pages can show one line, three lines, or up to eight lines, so long names are no longer truncated too early',
        'New audio-source plugin: supports LX-style event-model source scripts, with customizable search providers for finding songs and lyrics online',
        'Play queue overhauled: queues persist across restarts and are split per folder with the active queue highlighted; you can create custom queues, tick songs to import from existing queues, add a single track to a queue, and clearing the current queue stops playback immediately',
        'The online-preview queue is fully separated from local queues and its songs can be downloaded directly; the sleep timer now opens as a bottom sheet that automatically avoids the soft keyboard',
        '7z archives: creating 7z archives and extracting password-protected ones are now supported; a wrong password shows a hint instead of force-closing the extraction screen',
        'Two-password validation for compression and backup: the backup encryption option reveals "password + confirm password" fields, and the compression password entry moves into the "More" menu',
      ]),
      _ChangeSection('✨ Fixes', [
        'Fixed app crashes when viewing very large HEIC / HEIF photos due to running out of memory',
        'Fixed the large-files list showing up blank in storage analysis',
        'Fixed the audio spectrum disappearing when re-entering the player after background playback',
        'Fixed the quick-share pairing code field not aligning with its button',
        'Fixed input fields being covered by the soft keyboard in the sleep timer, compression and backup dialogs',
        'Fixed the clipboard panel not closing automatically after the last copy / cut task finished',
      ]),
      _ChangeSection('📦 Other', [
        '"Open with" remembers your last choice: an external app previously used "just once" is pinned to the top and pre-selected, with this app listed second',
      ]),
    ],
  );

  /// ── 当前版本：v3.9.10 ──────────────────────────────────────────────
  static const _Changelog _v3910 = _Changelog(
    version: 'v3.9.10',
    date: '2026-12-26',
    zh: [
      _ChangeSection('✨ 新增 / 优化', [
        '快传全面升级（参考 LocalSend）：新增「局域网」模式，与「WiFi 直连」并列，支持同一 WiFi 下自动发现附近设备、点按直连；支持二维码与 6 位配对码配对（生成 / 扫描 / 输入）、收藏常用设备、自动保存接收文件、选文件后自动发送与对端断连实时提示；WiFi 直连同样支持 6 位配对码输入配对，面对面与同网传输都更省心',
        '浏览页双指捏合缩放：单 / 双窗口各自独立记忆缩放比例，纵向捏合调整图标大小、横向双指切页，两种手势互不干扰，并大幅缓解大量文件下的卡顿（#127）；原「大小和间距选项」滑块随之移除',
        '收藏夹长按拖动到任意分组：收藏项可长按拖入其他分组，折叠分组与列表边界均正确处理',
        '远程视频缩略图与播放增强：远程缩略图缓存迁至应用私有目录并顺序加载（滑出可视区自动取消下载），修复 mpv 截帧竞态导致的「同格式视频随机不显示缩略图」，修复 RMVB / RM / ASF / F4V 等格式的远程流式播放，并新增远程字幕（.srt / .ass / .vtt 等）与歌词（.lrc / .lrcx）加载',
        '菜单与设置精简：「在位置中显示」统一命名为「定位」，图片查看器更多菜单改为 3 列网格并移除重复的「分享」，分类页设置重排，播放器「属性」移除路径副标题',
      ]),
      _ChangeSection('✨ 修复', [
        '修复编辑远程连接后列表顺序被打乱的问题：按原位置锚定，返回后保持原有排序',
        '修复 SMB 传输 / 删除超时偏短的问题：加固重连重试并放宽删除超时',
      ]),
      _ChangeSection('📦 其他', [
        'APK 体积进一步减小：启用 so 压缩打包，下载体积约 70MB → 42MB（安装后占用与运行性能不变）',
      ]),
    ],
    en: [
      _ChangeSection('✨ New / Improvements', [
        'Quick Share overhaul (inspired by LocalSend): added a "LAN" mode alongside "Wi-Fi Direct" — nearby devices on the same Wi-Fi are discovered automatically for one-tap connection without scanning, plus 6-digit PIN / QR pairing (show, scan or enter a code), favorite devices, auto-save incoming files, automatic sending once files are selected, and real-time disconnect detection. Wi-Fi Direct also gains 6-digit PIN entry pairing, making both face-to-face and same-network transfers effortless',
        'Two-finger pinch-to-zoom in the browse page: single- and dual-pane keep independent remembered zoom levels; vertical pinch resizes icons while horizontal two-finger swipes switch pages, with the two gestures no longer interfering and much less lag on large folders (#127). The old "Size & spacing" slider is removed',
        'Drag favorites into any group: long-press a favorite to move it into another group, with collapsed groups and list boundaries handled correctly',
        'Remote video thumbnails & playback enhanced: thumbnail cache moved to the app-private directory and loaded sequentially (in-flight downloads cancel when scrolled off-screen), fixing randomly missing thumbnails for videos of the same format caused by an mpv frame-capture race; fixed remote streaming playback for RMVB / RM / ASF / F4V and other formats, and added remote subtitle (.srt / .ass / .vtt, etc.) and lyric (.lrc / .lrcx) loading',
        'Menu & settings cleanup: "Show in location" is consistently named "Locate", the image viewer\'s More menu becomes a 3-column grid with the duplicate "Share" removed, category settings are reordered, and the player\'s Properties no longer shows a path subtitle',
      ]),
      _ChangeSection('✨ Fixes', [
        'Fixed remote connection list order being scrambled after editing a connection: entries are now anchored to their original position',
        'Fixed overly short SMB transfer / delete timeouts: strengthened reconnect retries and raised the delete timeout',
      ]),
      _ChangeSection('📦 Other', [
        'Smaller APK: enabled compressed native libraries, cutting the download from ~70 MB to ~42 MB (installed footprint and runtime performance unchanged)',
      ]),
    ],
  );

  /// ── 上一版：v3.9.9 ──────────────────────────────────────────────────
  static const _Changelog _v399 = _Changelog(
    version: 'v3.9.9',
    date: '2026-12-24',
    zh: [
      _ChangeSection('✨ 新增 / 优化', [
        '逐连接传输模式：连接向导「更多」菜单可为每个远程连接单独配置多文件并发与多线程分段下载；WebDAV / FTP 支持单文件分段并行下载（探测失败自动回退单连接），大文件传输明显提速；同时修复并发上传失败级联取消、EMUI 机型软键盘遮挡输入框的问题',
        '快传传输进度双环：双环分别展示当前文件与整体进度，进度界面与复制 / 剪切样式统一，完成态判定更准',
        '歌词偏移滑动调节：在播放器歌词上半区左右滑动即可实时微调——右滑提前、左滑延后，松手自动保存并短暂显示「重置」按钮；偏移弹窗同步显示方向提示',
        '歌词显示优先级设置（#125）：可设置内嵌歌词 / 本地 .lrc 优先，WAV 也支持读取同名 .lrc 歌词',
        '全局搜索历史（#125）：记录最近 8 条搜索词，进入搜索页保留上次关键词，支持点选历史词条与一键清除',
        'WAV 内嵌封面（#125）：解析 RIFF id3 chunk 中的 ID3v2 APIC 帧，WAV 文件也能显示内嵌专辑封面',
        '文件选择器焕新：顶部路径改为与浏览页同款的 V 形面包屑，独立显示在顶部第二行，点击任意一级即可跳转对应目录；选择器统一全屏显示，悬浮按钮不再与常驻导航栏重叠',
        '浏览页设置精简：原「文件浏览器与导航」「列表与布局样式」两个分组子页合并为单一平铺页面，分类页设置（呈现方式、类别开关等）也一并迁入，一页看完所有选项',
        '4-tab 自定义入口增强：工具箱 / 连接的子功能可加入 4-tab 并作为独立 Tab；动作项固定在标题下方吸顶显示，入口列表改为两列可滚动',
        '文本编辑器返回保护：编辑未保存时按系统返回键弹确认框（保存 / 放弃 / 取消），新建文件的报错提示补全多语言',
        '#125 与 #126 的每一条建议都已逐条落地——你们把问题描述得足够清楚，我们才能把修复做得足够准确，这份默契比任何致谢都珍贵',
      ]),
      _ChangeSection('✨ 修复', [
        '修复深色 / AMOLED 模式下近黑自选主题色「黑对黑」的问题（#126）：自选色自动翻转为保留色相的柔白，且切换主题色即时生效无需重启',
        '修复华为机型全屏长歌词换行动画错位到第一行的问题：视觉行判定改为按字盒中心就近匹配，兼容系统字体度量差异',
        '修复深色模式下通知栏无封面时白底的问题：媒体通知卡片兼容深色配色',
        '修复 FLAC 通知栏进度条无法拖动的问题（#125）：时长缺失时改用播放器实时时长补齐',
        '修复退出重进同一音频后频谱消失的问题（#125）：等待播放会话就绪后再挂载可视化器',
        '修复音频网格瓦片重叠的问题：占位图标上移缩小，格式 / 文件名 / 艺术家不再互相压叠',
        '修复音视频卡片串显最后播放记录的问题：视频后台播放不再被误记为音频记录，历史脏数据按扩展名兜底清理',
        '修复音频分类删除文件后记录仍残留的问题：路径归一化兼容多种前缀，删除后强制刷新',
        '修复搜索历史把防抖过程中的中间输入词逐个入库的问题：现在只在明确提交搜索时记录',
      ]),
    ],
    en: [
      _ChangeSection('✨ New / Improvements', [
        'Per-connection transfer mode: configure concurrent multi-file transfer and multi-threaded segmented download individually for each remote connection from the wizard\'s "More" menu; WebDAV / FTP support single-file segmented parallel downloads (automatic fallback to a single connection when probing fails), significantly speeding up large-file transfers. Also fixes cascading cancellation of concurrent uploads and the soft keyboard covering input fields on EMUI devices',
        'Dual-ring quick-share progress: two rings show current-file and overall progress separately, unified with the copy / cut progress style, with more accurate completion detection',
        'Swipe to adjust lyric offset: swipe left / right on the upper half of the lyrics in the player for real-time fine-tuning — swipe right to advance, left to delay; released offsets are saved automatically with a brief "Reset" button, and the offset dialog now shows directional hints',
        'Lyric source priority setting (#125): choose between embedded lyrics / local .lrc first; WAV files now support matching .lrc lyrics too',
        'Global search history (#125): keeps the last 8 search terms, restores the previous keyword when reopening the search page, supports tapping history entries and one-tap clearing',
        'Embedded artwork for WAV (#125): parses the ID3v2 APIC frame inside RIFF id3 chunks so WAV files can display embedded album covers',
        'File picker refresh: the top path is now the same V-shaped breadcrumb as the browse page, shown on its own second row — tap any level to jump straight to that directory; the picker always opens fullscreen and the floating button no longer overlaps the persistent nav bar',
        'Streamlined browse settings: the "Files & navigation" and "List & layout style" sub-pages are merged into a single flat page, and category-page settings (presentation, category toggles, etc.) move in as well — everything on one page',
        '4-tab custom entries enhanced: toolbox / connection sub-features can be added to the 4-tab as standalone tabs; action entries are pinned below the title, and the entry list becomes a two-column scrollable layout',
        'Text editor back protection: pressing the system back button with unsaved changes now asks (Save / Discard / Cancel), and the new-file error message is fully localized',
        'Every suggestion from #125 and #126 has been implemented item by item — your clear problem reports are what make precise fixes possible, and that trust means more than any words of thanks',
      ]),
      _ChangeSection('✨ Fixes', [
        'Fixed near-black custom theme colors being "black on black" in dark / AMOLED mode (#126): custom colors are automatically flipped to a soft light tone that keeps the hue, and theme changes now apply instantly without restart',
        'Fixed full-screen wrapped-lyrics animation mis-aligning to the first line on Huawei devices: visual line detection now matches by nearest glyph-box center, tolerating system font metric differences',
        'Fixed the media notification showing a white background without artwork in dark mode: the notification card now adapts to dark colors',
        'Fixed FLAC notification progress bar not being draggable (#125): falls back to the player\'s real-time duration when MediaStore duration is missing',
        'Fixed the visualizer disappearing after leaving and re-entering the same audio (#125): the visualizer now attaches only after the playback session is ready',
        'Fixed overlapping text in audio grid tiles: the placeholder icon is smaller and raised, so format / filename / artist no longer collide',
        'Fixed audio/video cards showing stale last-played records: background video playback is no longer mis-recorded as audio, and legacy dirty records are cleaned by extension',
        'Fixed deleted audio files still appearing in category pages: path normalization handles multiple prefixes and forces a refresh after deletion',
        'Fixed search history recording every debounce intermediate input: history is now written only on an explicit search submission',
      ]),
    ],
  );

  /// ── 上一版：v3.9.8 ────────────────────────────────────────────────
  static const _Changelog _v398 = _Changelog(
    version: 'v3.9.8',
    date: '2026-12-20',
    zh: [
      _ChangeSection('✨ 新增 / 优化', [
        '恢复多选批量拖放：多选后可整体拖放移动 / 复制；长按已选中项直接弹多选操作弹窗——按住不动弹菜单、拖动即拖放，互不冲突',
        '多选滑动取消勾选：已勾选条目再次左右滑即可取消该项勾选（浏览页 + 分类页）',
        '拖放悬停自动导航：拖动悬停在子文件夹或「…」父目录上会自动打开该目录，松手即完成移动 / 复制；支持拖入其他子目录、向上拖到父目录，双窗口模式下可直接拖到另一窗口',
        '双窗口剪切 / 复制出口改为居中弹窗：复制时支持「复制到另一窗口」，一次完成跨窗口复制',
        '大存储多文件浏览卡顿优化：分类页数据记忆化、点击路径零分配、分组缓存恢复、stat 限流，大量文件下浏览更流畅',
      ]),
      _ChangeSection('✨ 修复', [
        '修复远程播放视频退出后返回目录报「连接超时」甚至白屏的问题：Range 播放代理停止时未释放播放专用远程会话，会话泄漏累积拖垮浏览连接；现统一释放并自动回收僵尸会话（SMB / FTP / SFTP 均覆盖）',
        '修复 FTP「测试连接成功但保存后打开失败」的问题：全面兼容老式 FTP 服务器——不支持 FEAT/MLSD 时自动降级 LIST、GBK 编码文件名兜底、PASV 无括号响应兼容、带空格路径、FTPES 明文失败自动升级 TLS',
        '修复 WebDAV 文件名含 # ? 空格 & 等保留字符时目录打不开、无法重命名 / 删除 / 播放的问题',
        '修复 SMB 重命名报 STATUS_ACCESS_DENIED 的问题：SMB2 改名要求句柄带 DELETE 访问权，与账号权限无关',
        '修复远程连接「测试成功但保存后点击无响应」的问题：点击后显示加载指示并加总超时，失败给出明确错误提示（WebDAV / FTP）',
      ]),
    ],
    en: [
      _ChangeSection('✨ New / Improvements', [
        'Restored multi-select batch drag & drop: drag a whole multi-selection to move / copy; long-pressing a selected item opens the multi-select dialog directly — hold still for the menu, drag to drop, no more conflicts',
        'Swipe to deselect: swiping an already-selected item again unchecks it (browse page + category pages)',
        'Hover auto-navigation for drag & drop: hovering over a subfolder or the ".." parent entry opens it automatically; release to move / copy there. Supports dropping into other subfolders, up to the parent directory, and across the two panes in dual-pane mode',
        'Dual-pane cut / copy exit redesigned as a centered dialog: copying now offers "copy to the other pane" for one-step cross-pane copy',
        'Smoother browsing of large storages with many files: category data memoization, allocation-free tap paths, group cache restore and throttled stat calls',
      ]),
      _ChangeSection('✨ Fixes', [
        'Fixed "connection timeout" or even a blank screen when returning to a directory after playing a remote video: the range streaming proxy never released its dedicated remote session on stop; sessions leaked and eventually stalled directory browsing. Sessions are now fully released and stale ones recycled (covers SMB / FTP / SFTP)',
        'Fixed FTP "connection test succeeds but opening the saved connection fails": full compatibility with legacy FTP servers — automatic LIST fallback when FEAT/MLSD is unsupported, GBK filename decoding, PASV responses without parentheses, paths with spaces, and automatic FTPES (TLS) upgrade on plaintext failure',
        'Fixed WebDAV failing to open / rename / delete / play items whose names contain reserved characters like # ? space &',
        'Fixed SMB rename failing with STATUS_ACCESS_DENIED: SMB2 rename requires the DELETE access right on the opened handle — unrelated to account permissions',
        'Fixed remote connections "testing successfully but doing nothing when tapped": a loading indicator with an overall timeout and clear error messages were added (WebDAV / FTP)',
      ]),
    ],
  );

  /// ── 上一版：v3.9.7 ────────────────────────────────────────────────
  static const _Changelog _v397 = _Changelog(
    version: 'v3.9.7',
    date: '2026-12-19',
    zh: [
      _ChangeSection('✨ 新增 / 优化', [
        'MT 管理器式滑动多选：在文件/文件夹上左右滑动即可触发多选，多选状态下再滑动其他条目会自动选中两者之间的全部文件，并伴随滑中高亮动画；浏览页与分类页行为一致',
        '长按直达菜单：长按未选中的文件/文件夹直接弹出居中三点菜单，长按已选中项弹出多选操作弹窗；多选状态下仍可长按拖动进行批量拖放（按住不动弹菜单、拖动即拖放）',
        '居中操作菜单统一：浏览页与分类页的文件三点菜单与多选操作弹窗统一为居中样式，各语言长标签完整显示',
        '分类页操作与浏览页对齐：多选底栏（全选 / 反选 / 退出多选 / 更多）与动作弹窗和浏览页完全一致',
        '拖放体验优化：默认开启拖放且免确认——同盘拖放直接移动、跨盘拖放直接复制，可在设置中恢复确认弹窗',
        '双指滑动切换页面：默认双指滑动手势切页并可在设置中开关；单指滑动切页已移除',
        '特别鸣谢：感谢 tempisd1234-svg 以细致的对比测试帮助定位 SMB 共享列表为空的问题，感谢 ي霖漉✿҉ 对项目的支持',
      ]),
      _ChangeSection('✨ 修复', [
        '修复部分服务器 / NAS 上 SMB 连接成功后共享目录列表为空的问题：DCE/RPC 枚举事务缓冲区超过服务端上限导致枚举退化为逐名硬编码探测，现限制缓冲大小后完整列出全部共享（#122）',
      ]),
    ],
    en: [
      _ChangeSection('✨ New / Improvements', [
        'MT-Manager-style swipe multi-select: swipe left/right on a file or folder to start multi-selection; while selecting, swiping other items automatically selects everything in between, with a flash highlight animation. Works the same on the browse page and category pages',
        'Long-press goes straight to the menu: long-pressing an unselected file/folder opens the centered context menu directly, while long-pressing a selected item opens the multi-select action dialog; batch drag & drop still works in multi-select (hold still for the menu, drag to drop)',
        'Unified centered menus: single-item context menus and multi-select action dialogs on the browse page and category pages now share the same centered style, with long labels fully visible in all languages',
        'Category pages aligned with the browse page: the selection bottom bar (Select all / Invert / Exit / More) and the action dialog are identical everywhere',
        'Drag & drop improvements: enabled by default and confirmation-free — same-volume drops move, cross-volume drops copy; the confirmation dialog can be re-enabled in Settings',
        'Two-finger swipe to switch pages: enabled by default with a Settings toggle; single-finger swipe paging has been removed',
        'Special thanks: tempisd1234-svg for the detailed comparison testing that pinpointed the empty SMB share list, and ي霖漉✿҉ for supporting the project',
      ]),
      _ChangeSection('✨ Fixes', [
        'Fixed the SMB share list appearing empty after a successful connection on some servers / NAS devices: the DCE/RPC enumeration transaction buffer exceeded the server limit, falling back to hard-coded per-name probing; the buffer size is now capped so all shares are listed (#122)',
      ]),
    ],
  );

  /// ── 上一版：v3.9.6 ────────────────────────────────────────────────
  static const _Changelog _v396 = _Changelog(
    version: 'v3.9.6',
    date: '2026-12-16',
    zh: [
      _ChangeSection('✨ 新增 / 优化', [
        '在线歌词匹配升级为多维评分：综合时长、歌名、歌手匹配度并在下载后校验内容，命中更准',
        '新增酷我 .lrcx 逐字歌词支持',
        '「自动下载歌词」改为默认关闭，避免未经确认的网络下载',
      ]),
      _ChangeSection('✨ 修复', [
        '修复设置页左上角返回按钮无响应，只能靠系统导航栏返回的问题',
        '修复通知栏 / 系统媒体控制点「上一首 / 下一首」重播当前曲而非真正切歌，以及切歌后封面 / 小图标异常的问题（单曲与视频场景不再显示无效切歌按钮）',
        '修复音频列表页与播放页封面全部丢失的问题：封面数组为空或未收录媒体库时按文件路径回退读取内嵌封面',
        '修复音频 / 视频切歌时崩溃（JNI mid == null 与「Too many elements」两类，增加多实例音频输出兜底与滚动位置安全访问）',
        '修复音频分类页总大小严重偏小的问题：MediaStore SIZE 列异常时改从文件描述符读取真实字节数，并对全量音频求和（如 453 项从 8.0MB 恢复为约 8.5GB）',
        '修复歌词区错误诊断信息外显、在线搜索 / 导入按钮无响应、内嵌歌词加载异常的问题',
        '修复酷我 .lrcx 逐字歌词变成「一句话平均分配给每个字」的问题：字戳单位是 0.1 毫秒，此前误当毫秒解析导致越界、退化为均分；现按真实逐字时间轴显示',
        '修复分类页关闭后浏览页滑动直接弹出左抽屉、双窗口顶栏拖拽误触左右滑切页的问题',
        '修复若干其他问题',
      ]),
    ],
    en: [
      _ChangeSection('✨ New / Improvements', [
        'Online lyric matching upgraded to multi-factor scoring: duration, title and artist similarity plus post-download content validation for more accurate hits',
        'Added support for Kugou .lrcx word-by-word lyrics',
        '"Auto-download lyrics" is now off by default to avoid unsolicited network downloads',
      ]),
      _ChangeSection('✨ Fixes', [
        'Fixed the top-left back button on the settings page being unresponsive (only the system navigation bar worked)',
        'Fixed "previous / next" in the notification and system media controls replaying the current track instead of actually skipping, plus abnormal artwork / small icon after skipping (invalid skip buttons are no longer shown for single tracks and videos)',
        'Fixed all cover art disappearing in the audio list and player: when the artwork array is empty or the file is not in the media library, embedded cover art is now read from the file path as a fallback',
        'Fixed crashes when skipping audio / video (JNI mid == null and "Too many elements" — added a fallback for multiple audio-output instances and safer scroll-position access)',
        'Fixed the audio category total size being far too small: when the MediaStore SIZE column is inaccurate, the real byte count is read via a file descriptor and all audio is summed (e.g. 453 items restored from 8.0 MB to about 8.5 GB)',
        'Fixed lyric error diagnostics showing on screen, the online search / import buttons being unresponsive, and embedded lyric loading errors',
        'Fixed Kugou .lrcx word-by-word lyrics being evenly split across a line: word stamps use 0.1 ms units but were read as milliseconds, causing out-of-window fallback to even spacing; they now follow the real per-word timeline',
        'Fixed the browse page popping open the left drawer with one swipe after closing the category page, and top-bar dragging accidentally switching panes in dual-window mode',
        'Fixed several other issues',
      ]),
    ],
  );

  /// ── 上一版：v3.9.5 ──────────────────────────────────────────────────
  static const _Changelog _v395 = _Changelog(
    version: 'v3.9.5',
    date: '2026-12-15',
    zh: [
      _ChangeSection('✨ 新增 / 优化', [
        '图片查看器新增「无缝浏览」：同一目录下的图片可上下连续滚动浏览，适合漫画 / 长图场景，开关状态自动记住（感谢 issue #109 用户建议）',
        '文件选择器补齐浏览页能力：支持搜索（勾选搜索结果即可带回所选文件）、按名称 / 日期 / 大小 / 类型排序，以及按文件夹 / 图片 / 视频 / 音频 / 文档分类筛选（感谢 issue #110 用户建议）',
        '双窗口顶栏新增手势：按住顶栏左右拖动可互换两个窗口，向下拖切换为上下分屏、向上拖切回左右分屏；拖动时窗口跟手位移预览、松手缓动回弹',
        '单 / 双窗口切换按钮移到窗口顶栏右上角：单窗口顶部新增计数栏并常驻切换按钮，双窗口下两个窗口右上角各有一个按钮，点按即可切回单窗口',
        '恢复远程拖放：双窗口下远程文件可直接拖到本地窗口互传，本地文件也可拖到远程，带进度提示',
        'QQ 等第三方「用其他应用打开」.apk.1 等特殊格式时不再弹确认框：选 ZenFile 后直接定位到文件所在目录并高亮，冷启动也能准确定位',
        '音频播放页背景改用音频内嵌封面做模糊铺底（无封面时保持原渐变）；锁屏 / 通知栏媒体控制封面现在对未被媒体库收录、直接从文件管理器或快传打开的音视频也能正常显示',
        '远程音频选择外部播放器（VLC / 系统音乐等）改为本地流式播放、不下载到本地，且播放器标题显示真实文件名；收藏远程根目录时自动填入客户端名称',
        '顶栏文件夹 / 文件计数改为默认常驻显示：单窗口计数栏居中展示、移除「显示计数标题」开关；双窗口计数靠左排布，大位数计数更不容易被截断',
        '「时间与日期显示」设置改为下拉选择，新增「关闭（不显示时间和日期）」选项，条目位置移到「滑动切换页面」下方',
        '分类页设置新增「启用分类页」总开关：关闭后启动直接进入浏览页，底部导航不再显示分类页入口',
        '音频播放页封面背景观感调校：降低模糊强度并改用黑色渐变蒙层压暗，封面照片细节更清晰、不再发灰发闷',
        '其他细节优化：抽屉远程列表与分类列表的三点按钮对齐；取消传输后不再长时间显示底部提示条遮挡操作栏',
      ]),
      _ChangeSection('✨ 修复', [
        '修复本地 / 远程音视频点击打开后不自动播放的问题',
        '修复远程音频用 VLC / 系统音乐等外部播放器播放失败、标题显示成网址的问题',
        '修复远程拖放到本地后弹窗点确定无响应、无进度的问题',
        '修复远程条目长按误触拖放的问题：未选中时长按仅选中，选中后才可拖拽',
        '修复拖放时划过远程目录被误导航、误弹拖放弹窗的问题',
        '修复 FLAC / OGG 格式内嵌封面不显示的问题：此前播放页背景与锁屏 / 通知栏均读不出这两类封面，现已支持',
        '修复音频分类页总大小统计偏小的问题：部分音频文件的大小此前未被计入统计',
        '修复单行歌词被下方歌曲信息区遮挡一半的问题：播放页下方区域收紧、空间不足时封面自动缩小，歌词始终完整可见',
        '修复若干其他问题',
      ]),
    ],
    en: [
      _ChangeSection('✨ New / Improvements', [
        'New "Seamless browsing" in the image viewer: scroll continuously through all images in a folder, ideal for comics and long images; the toggle is remembered (thanks to the issue #109 suggestion)',
        'The file picker now matches the browser: search (tick results to bring the selected files back), sort by name / date / size / type, and filter by folders / images / videos / audio / documents (thanks to the issue #110 suggestion)',
        'New gestures for the dual-pane top bar: drag it left / right to swap the two panes, drag down for a top-bottom split and up to return to a left-right split, with follow-the-finger preview and a smooth spring-back on release',
        'The single / dual-pane toggle moved to the top-right of the window bar: the single pane now has a count bar with a permanent toggle button, and in dual-pane mode each window has its own top-right button to switch back to a single pane',
        'Restored drag and drop for remote files: in dual-pane mode drag remote files straight into the local pane and vice versa, with progress feedback',
        'When QQ and other apps "open with" special formats such as .apk.1, choosing ZenFile no longer shows a confirmation dialog: it jumps straight to the file\'s folder and highlights it, even on a cold start',
        'The audio player background now uses the embedded cover art as a blurred backdrop (files without artwork keep the original gradient); media-control artwork in the lock screen and notification now also works for audio and video opened directly from the file manager or quick transfer that are not in the media library',
        'Opening remote audio in an external player (VLC / system music, etc.) now streams locally instead of downloading, and shows the real file name as the title; favoriting a remote root folder now pre-fills the client name',
        'Folder / file counts in the top bar are now always visible: the single-pane count bar is centered and the show-counts toggle was removed; in dual-pane mode the counts sit at the left so large numbers are less likely to be truncated',
        'The "Time & date display" setting is now a dropdown with a new "Off (hide time and date)" option, and the entry moved right below "Swipe to switch pages"',
        'The category page settings gained an "Enable category page" master switch: when off, the app starts straight into the browse page and the bottom navigation no longer shows the category page',
        'Tuned the audio player cover backdrop: reduced blur and switched to a black gradient scrim, so cover photo details stay crisp instead of looking washed out',
        'Other refinements: aligned the three-dot menus in the drawer\'s remote and category lists, and removed the bottom banner that used to linger after cancelling a transfer and cover the action bar',
      ]),
      _ChangeSection('✨ Fixes', [
        'Fixed local / remote audio and video not starting to play when opened',
        'Fixed remote audio failing to play in VLC / system music and showing a URL as the title',
        'Fixed remote drag-and-drop doing nothing with no progress after tapping OK in the dialog',
        'Fixed accidental drag when long-pressing remote items: a long press on an unselected item now only selects it, and dragging is enabled once selected',
        'Fixed dragging over a remote folder navigating into it by mistake and popping up the drop dialog',
        'Fixed embedded cover art not showing for FLAC / OGG files: previously neither the player background nor the lock-screen / notification artwork could read these formats',
        'Fixed the audio category total size being far too small: the sizes of some audio files were not counted',
        'Fixed the single-line lyric being half covered by the song info area below: the player\'s bottom area was tightened and the cover now shrinks automatically when space is tight, keeping lyrics fully visible',
        'Fixed several other issues',
      ]),
    ],
  );

  /// ── 上一版：v3.9.4 ──────────────────────────────────────────────────
  static const _Changelog _v394 = _Changelog(
    version: 'v3.9.4',
    date: '2026-12-14',
    zh: [
      _ChangeSection('✨ 新增 / 优化', [
        '分享新增「快传二维码」：分享文件时直接弹出快传配对二维码，对方扫码连接后自动发送、确认后即可接收；快传发送原始文件（不做元数据脱敏），适合大文件与文件夹。分享时统一先弹出选择面板（图片 / ZIP / PDF 额外提供安全分享）',
        '工具箱新增「扫一扫」：基于 zxing-cpp 的内置扫码，不依赖 Google 移动服务，并用于快传的扫码配对',
        '收藏入口统一：文件「收藏」与「收藏此页」改用统一的「添加收藏」编辑弹窗，保存前可确认名称 / 路径 / 分组',
        '部分设备上访问 /Android/data、/Android/obb 受限目录的兼容性增强：按设备探测可用路径变体，全部失败时自动回退原有通道',
      ]),
      _ChangeSection('✨ 修复', [
        '修复压缩包解压 / 压缩过程中点「取消」导致整个应用黑屏的问题（感谢用户「哈哈哈哈」反馈）',
        '修复部分用户看不到音频文件内嵌歌词的问题：歌词加载优先级改为内嵌歌词 → 本地 .lrc → 在线搜索（此前自动下载残留的本地 .lrc 会盖掉可正常识别的内嵌歌词）',
        '修复收藏夹面板下滑有时误触关闭的问题：下滑时先滚动列表到顶部，到顶后继续下滑超过阈值才关闭面板（不再被标题 / 开关一带的下滑手势直接关掉）',
        '修复快传扫码配对偶发连接失败的问题：二维码地址与系统实际发现的地址不一致时，改为按设备名 / 唯一设备自动匹配并持续重试发现',
        '修复若干其他问题',
      ]),
    ],
    en: [
      _ChangeSection('✨ New / Improvements', [
        'New "Quick Transfer QR" in Share: sharing files now opens a quick-transfer pairing QR code; the other device scans it, connects, and the files are sent automatically after the receiver confirms. Quick transfer sends the original files (no metadata stripping), ideal for large files and folders. Sharing now always opens a chooser first (images / ZIP / PDF additionally offer safe share)',
        'New "Scan" tool in the toolbox: built-in scanning based on zxing-cpp without Google mobile services, also used for quick-transfer pairing',
        'Unified favorite entries: "Favorite" and "Favorite this page" now use the same "Add favorite" editor so you can confirm the name / path / group before saving',
        'Improved compatibility for accessing restricted folders (/Android/data, /Android/obb) on some devices: usable path variants are probed per device and the original channel is used as a fallback',
      ]),
      _ChangeSection('✨ Fixes', [
        'Fixed the whole app going black when tapping "Cancel" during archive extraction / compression (thanks to user "哈哈哈哈" for the report)',
        'Fixed some users not seeing lyrics embedded in audio files: the lyric loading order is now embedded → local .lrc → online (previously a leftover auto-downloaded .lrc could shadow correctly readable embedded lyrics)',
        'Fixed the favorites panel sometimes closing by accident when swiping down: swiping down now scrolls the list to the top first, and only closes the panel after continued downward swipe past a threshold (the title / switch area no longer closes it immediately)',
        'Fixed occasional quick-transfer pairing failures: when the address in the QR code mismatches the one discovered by the system, it now matches by device name / sole device and keeps re-discovering',
        'Fixed several other issues',
      ]),
    ],
  );

  /// ── 上一版：v3.9.3（已发布，日志保持发布时的内容，勿改） ───────────
  static const _Changelog _v393 = _Changelog(
    version: 'v3.9.3',
    date: '2026-12-12',
    zh: [
      _ChangeSection('✨ 新增 / 优化', [
        '进度弹窗内容区补齐透明 Material，"后台 / 取消"按钮在缺少 Material 祖先的页面也能正常点击',
        '同一服务器内的 WebDAV 文件复制改为服务端直拷（HTTP COPY），无需先下载到本机再上传，速度更快；处理中显示转圈与当前文件大小',
        '取消上传 / 复制后可立即中断 WebDAV 服务端操作并在后台清理残留文件、刷新目录；针对 423 Locked 增加重试，减少残留',
        '点击底栏远程连接或快捷方式时复用已有标签页；标签高亮与活动面板同步；冷启动恢复双窗口内容与左右顺序',
        '长按路径栏面包屑改为弹出「跳转」窗口：自动填入并全选当前地址，点「确定」直接跳转；面包屑显示保持原样，移除了多余的跳转按钮',
        '抽屉本地栏的存储位置与根目录下新增容量显示，一眼看到总容量与剩余空间',
        '移除「扫一扫」工具：使用频率低，且各系统一般都自带扫码能力',
      ]),
      _ChangeSection('✨ 修复', [
        '修复局域网 / SMB 连接只显示固定两个共享文件夹的问题：共享枚举改用规范的 srvsvc 接口与标准 NDR 编解码，完整列出所有共享',
        '修复后台播放视频时进入音频页可能触发的 native 崩溃（多个播放器同时使用 audiotrack 导致的 JNI 竞态）',
        '修复在已保存的远程客户端列表点击连接后落到本地根目录、且远程目录恒为空的问题（打开远程标签页时的导航竞态 + 跳转被误切到本地页）',
        '修复若干其他问题',
      ]),
    ],
    en: [
      _ChangeSection('✨ New / Improvements', [
        'Added a transparent Material wrapper to the progress dialog content so the "Background / Cancel" buttons respond even on pages without a Material ancestor',
        'File copies within the same WebDAV server now use server-side COPY (HTTP COPY) instead of download-then-upload, which is much faster; a spinner and the current file size are shown while the server works',
        'Cancelling an upload / copy can now immediately abort the WebDAV server-side operation and clean up leftovers in the background; added retries for 423 Locked to reduce residue',
        'Tapping a remote connection or shortcut in the bottom bar reuses an existing tab; tab highlight stays in sync with the active pane; dual-pane content and order are restored on cold start',
        'Long-pressing the path breadcrumb now opens a "Jump to" dialog that pre-fills and selects the current address, and jumps straight away when you tap "OK"; the breadcrumb itself stays unchanged and the redundant jump button was removed',
        'Storage locations and the root folder in the local section of the drawer now show their capacity (total and free space) at a glance',
        'Removed the QR scanner tool: rarely used, and most systems already provide a built-in scanner',
      ]),
      _ChangeSection('✨ Fixes', [
        'Fixed LAN / SMB connections showing only two fixed shared folders: share enumeration now uses the canonical srvsvc interface with standard NDR encoding to list every share',
        'Fixed a native crash when opening the audio page while a video plays in the background (JNI race from multiple players using audiotrack at once)',
        'Fixed tapping a saved remote client landing on the local root folder with the remote directory always empty (a navigation race while opening the remote tab, plus the jump being wrongly redirected to the local page)',
        'Fixed several other issues',
      ]),
    ],
  );

  /// ── 上一版：v3.9.2（已发布，日志保持发布时的内容，勿改） ───────────
  static const _Changelog _v392 = _Changelog(
    version: 'v3.9.2',
    date: '2026-12-11',
    zh: [
      _ChangeSection('✨ 新增 / 优化', [
        '重新设计应用内更新弹窗：卡片加宽至近全屏、更新日志区域更高且可滚动、底部按钮均匀分布',
        'LAN 扫描现在可以识别局域网内的 FTP / SFTP / WebDAV 服务，并在添加连接向导中支持一键填充服务器信息',
        '远程卡片与侧边抽屉共用同一套三点操作菜单；抽屉分类区新增三点菜单（重命名 / 关闭类别 / 自定义快捷方式）与长按拖动排序，与分类页、自定义快捷方式页三方同步',
        'SMB 大文件上传恢复至此前实测更稳定的吞吐表现：回退近期上传管线的实验性调整（加深并发窗口等），实测该调整在部分 NAS 上反而导致降速',
        '优化了其他一些细节',
      ]),
      _ChangeSection('✨ 修复', [
        '修复视频播放器长按倍速提示徽章始终显示「倍速 2.0x」的问题：现在如实显示「手势设置」中自定义的倍速值',
        '修复若干其他问题',
      ]),
    ],
    en: [
      _ChangeSection('✨ New / Improvements', [
        'Redesigned the in-app update dialog: a near-full-width card, a taller scrollable changelog area and evenly distributed bottom buttons',
        'LAN scanning now detects FTP / SFTP / WebDAV services on the local network and can auto-fill server details in the add-connection wizard',
        'Remote cards and the navigation drawer now share the same three-dot menu; drawer categories gain a context menu (rename / disable / custom shortcuts) and long-press drag reordering, kept in sync with category pages and the custom shortcuts page',
        'Restored SMB large-file upload throughput to the previously verified stable level: recent experimental pipeline tweaks (a deeper concurrency window etc.) were reverted after real-world testing showed slower speeds on some NAS devices',
        'Other minor improvements',
      ]),
      _ChangeSection('✨ Fixes', [
        'Fixed the video player long-press speed badge always showing "Speed 2.0x": it now faithfully displays the speed configured in Gesture Settings',
        'Fixed several other issues',
      ]),
    ],
  );

  /// ── 上一版：v3.9.1（已发布，日志保持发布时的内容，勿改） ───────────
  static const _Changelog _v391 = _Changelog(
    version: 'v3.9.1',
    date: '2026-12-10',
    zh: [
      _ChangeSection('✨ 新增 / 优化', [
        '视频截图预览按钮优化：编辑按钮不再放大高亮，与其他按钮样式一致；保存和编辑位置互换，保存更顺手',
        '竖屏播放时倍速按钮改为独立一行靠右显示，不再挤压视频标题',
        '视频顶栏副行显示真实媒体信息：编码格式（H264/HEVC）、音频格式与分辨率（4K/2K/1080p…），取自 mpv 解码器，仅有数据时显示',
        'MP4/MKV 视频缩略图支持内嵌封面：MP4 从元数据区读取 covr 封面；MKV 新增 EBML 附件直读解析（系统提取器不支持 MKV 内嵌封面），带封面的视频不再只显示首帧',
        '「显示隐藏文件」与「排除点开头文件」合并为一个开关：只保留「显示隐藏文件」，显示与排除状态双向同步，分类页同步生效',
        '优化了其他一些细节',
      ]),
      _ChangeSection('✨ 修复', [
        '修复文件传输进度弹窗分隔线与内外圈轨道重叠的问题：分隔线沉到底层，轨道改为不透明预混色盖住分隔线',
        '修复从远程批量复制文件时偶发当前文件内圈进度消失的问题：已知文件大小后不再经同一会话重复查询（SMB/FTP/WebDAV/SFTP 均适配），进度全程不再冻结',
        '修复 Android/data 等受限目录文件复制时内圈进度不动的问题：复制期间实时显示已复制字节',
        '修复双宿主（局域网 + 隧道）连接的相关问题：编辑连接后路由状态与指示器立即生效，远程标签页自动切换到新配置；远程标签页现在会连同所属连接一起记忆并在重启后恢复',
        'SOCKS5 隧道下 WebDAV 传输吞吐明显提升：优化 HTTP 连接复用与代理判定，隧道上传实测最高约 2 倍提速',
        '修复取消 WebDAV 上传后服务器残留半截文件的问题：取消后异步重试清理远端半成品，清理完成后自动刷新目录',
        '修复路由切换把 401/403/404 等业务错误误判为网络故障的问题；传输期间暂停路由探测，指示器不再抖动',
        '修复视频播放后顶栏倍速按钮位置漂移的问题',
        '修复若干其他问题',
      ]),
    ],
    en: [
      _ChangeSection('✨ New / Improvements', [
        'Refined the screenshot preview buttons: the Edit button is no longer enlarged or highlighted and matches the other buttons; Save and Edit swapped places for easier access',
        'In portrait mode the playback-speed button now sits on its own row aligned to the right, leaving more room for the video title',
        'The top bar subtitle now shows real media info: codec (H264/HEVC), audio format and resolution (4K/2K/1080p…), read from the mpv decoder and only displayed when available',
        'Video thumbnails now support embedded cover art: MP4 covers are read from the metadata box; MKV gains a direct EBML attachment parser (the system extractor does not support MKV cover art), so videos with covers no longer fall back to the first frame',
        'Merged "Show hidden files" and "Exclude dot-prefixed files" into a single toggle: only "Show hidden files" remains, with both states kept in sync, applying to category pages as well',
        'Other minor improvements',
      ]),
      _ChangeSection('✨ Fixes', [
        'Fixed divider lines in the transfer progress dialog overlapping the ring tracks: dividers now sit underneath while the tracks use opaque pre-blended colors to cover them',
        'Fixed the inner per-file progress ring occasionally disappearing when copying multiple files from a remote server: known file sizes are now reused instead of re-querying over the same session (SMB/FTP/WebDAV/SFTP all covered), keeping progress live throughout the transfer',
        'Fixed the inner progress ring staying still while copying files from restricted directories (Android/data etc.): copied bytes are now reported in real time',
        'Fixed several dual-host (LAN + tunnel) connection issues: route state and the indicator now take effect immediately after editing a connection and remote tabs switch to the new configuration automatically; remote tabs are now remembered together with their connection and restored after a restart',
        'WebDAV transfer throughput over SOCKS5 tunnels is notably improved: HTTP connection reuse and proxy detection optimizations; uploads through a tunnel measured up to 2x faster',
        'Fixed half-uploaded files being left on the server after cancelling a WebDAV upload: cancellation now retries the remote cleanup asynchronously and refreshes the directory once done',
        'Fixed route failover misjudging business errors like 401/403/404 as network failures; route probing is paused during transfers so the indicator no longer flickers',
        'Fixed the playback-speed button drifting after playback starts',
        'Fixed several other issues',
      ]),
    ],
  );

  /// ── 上一版：v3.9.0（已发布，日志保持发布时的内容，勿改） ───────────
  static const _Changelog _v390 = _Changelog(
    version: 'v3.9.0',
    date: '2026-12-10',
    zh: [
      _ChangeSection('✨ 新增 / 优化', [
        'zip 压缩包内的图片和视频现在支持缩略图预览：图片直接显示、50MB 以内的小视频显示首帧，加密压缩包保持类型图标；缩略图有磁盘缓存，二次打开秒显',
        '文件浏览页（单窗口）右侧新增快滚滑块：进入目录时短暂显示、滑动列表后再次出现，按住上下拖动即可快速定位；分类页各类别列表同步支持',
        '浏览页与分类页长按多选时，若两端都已勾选，再次长按中间文件会自动填充这段区间的选择，普通点击仍只切换单个文件',
        '在文件属性中复制的地址若带文件名，粘贴到面包屑后会跳转到该文件所在目录并自动滚动、高亮定位',
        '双窗口激活窗格顶部的纯色高亮线改为柔和的半透明底色，视觉更清爽；顶部文件夹 / 文件计数改为左右分布并去掉文字标签，低 dpi 设备上千位计数也不会被截断',
        '文件传输进度弹窗优化：单文件传输同样显示内外双环（外圈整体、内圈当前文件），与多文件视觉一致',
        '优化了其他一些细节',
      ]),
      _ChangeSection('✨ 修复', [
        '修复 vivo 智慧小窗分享文件到 QQ 等应用时选择会话黑屏 / 发送失败的问题：分享改用原生通道并为文件附加 ClipData 授权，小窗转发后依然有效',
        '修复 SMB 远程连接闲置或切换网络后进入共享目录报错、需要重启应用的问题：补充传输层断连的识别关键词，自动重建会话并重试',
        '修复部分华为设备在图片查看器中删除图片时提示「Owner died」错误、返回列表仍残留已删图片的问题：现在按错误码正确判定删除结果并即时清理列表',
        '修复双窗口右缘快滚滑块在部分场景导致文件列表白屏的问题',
        '修复图片查看器下滑关闭手势与其他操作冲突的问题',
        '修复若干其他问题',
      ]),
    ],
    en: [
      _ChangeSection('✨ New / Improvements', [
        'Images and videos inside zip archives now show thumbnails: images display directly, videos under 50MB show their first frame, and encrypted archives keep the generic icon; thumbnails are cached on disk so reopening is instant',
        'Added a fast-scroll thumb on the right edge of the browse screen (single-window mode): it appears briefly when entering a folder, reappears after you scroll, and can be dragged to jump quickly through the list; category lists support it too',
        'In browse and category screens, long-pressing a file while two selected items exist now fills the selection across the whole range; a normal tap still toggles just one file',
        'Pasting a copied file path that includes a filename into the breadcrumb bar now opens its parent folder and scrolls to highlight the file',
        'Softened the active-pane highlight in split-screen mode; folder/file counts at the top are now spread to the left and right and shortened so four-digit counts stay readable on low-dpi devices',
        'The transfer progress dialog now shows both rings even for a single file (outer = overall, inner = current file), consistent with multi-file transfers',
        'Other minor improvements',
      ]),
      _ChangeSection('✨ Fixes', [
        'Fixed black screens / failed sends when sharing files to QQ and other apps from vivo Smart Sidebar: sharing now uses a native channel with ClipData URI grants that survive the sidebar handoff',
        'Fixed SMB shared folders failing to open after the connection idles or the network changes: transport-level disconnects are now recognised so the session is rebuilt and retried automatically',
        'Fixed an "Owner died" error and stale thumbnails when deleting images in the viewer on some Huawei devices: deletion results are now correctly interpreted and the list is cleaned immediately',
        'Fixed the new fast-scroll thumb causing a blank file list in some cases',
        'Fixed conflicts between the image viewer swipe-to-close gesture and other actions',
        'Fixed several other issues',
      ]),
    ],
  );

  /// ── 上一版：v3.8.9（已发布，日志保持发布时的内容，勿改） ───────────
  static const _Changelog _v389 = _Changelog(
    version: 'v3.8.9',
    date: '2026-12-08',
    zh: [
      _ChangeSection('✨ 新增 / 优化', [
        '视频、音频的类别设置新增「播放与续播」：可控制列表顶部「继续播放」控制条的显隐，并可选择是否记住播放位置——关闭后每次从头播放，但仍会记录最后播放的文件，点击卡片即可继续观看',
        '「单文件顺序传输」开关默认开启，并补充到「通用与行为」设置子页；顺序模式下每传完一个文件立即刷新目录，进度一目了然',
        '桌面快捷方式 / Intent 打开远程连接时增加启动过渡与自动重试，Wi-Fi 尚未就绪等瞬态问题不再直接报错',
        '由衷感谢 iouriglebmobile-sys 对上一版的细致实测与详尽反馈——正是这份认真的使用体验分享，让本版的多项修复得以精准落地，也让应用对每一位用户更加可靠',
        '优化了其他一些细节',
      ]),
      _ChangeSection('✨ 修复', [
        '修复「双路由」备用线路配置保存后丢失的问题',
        '「测试连接」现在会分别测试主线路与备用线路并各自显示结果与延迟，不再因出门在外主地址不可达而误报失败',
        '修复蜂窝网络 + 系统 VPN 环境下连接状态被误判为直连、以及线路探测不稳定导致频繁切换的问题',
        '修复远程 APK 等大文件下载被取消后无法再次下载的问题；下载进度弹窗的字节显示与关闭动画也更加稳定',
        '修复若干其他问题',
      ]),
    ],
    en: [
      _ChangeSection('✨ New / Improvements', [
        'New "Playback & Resume" card in the video/audio category settings: control the visibility of the resume bar at the top of the list, and choose whether to remember playback positions — when off, playback always starts from the beginning, while the last played file is still recorded so you can jump right back from the card',
        'The "Sequential transfer" switch is now enabled by default and has been added to the General & Behavior subpage; in sequential mode the directory refreshes immediately after each file completes',
        'Home-screen shortcuts / Intents opening a remote connection now show a starting transition and retry automatically, so transient issues like a not-yet-ready Wi-Fi no longer fail immediately',
        'Heartfelt thanks to iouriglebmobile-sys for the careful testing and detailed feedback on the previous release — your dedication made the fixes in this version possible and the app more reliable for everyone',
        'Other minor improvements',
      ]),
      _ChangeSection('✨ Fixes', [
        'Fixed dual-route (fallback) configurations being lost after saving',
        '"Test connection" now tests the primary and fallback routes separately, each with its own result and latency, instead of falsely failing when the primary address is unreachable away from home',
        'Fixed connection status being misreported as direct (instead of tunnel) on cellular + system VPN, and unstable route probing causing frequent switches',
        'Fixed remote APK and other large file downloads being un-retryable after cancellation; the download progress dialog now shows bytes more reliably and no longer glitches while closing',
        'Fixed several other issues',
      ]),
    ],
  );

  /// ── 上一版：v3.8.8（已发布，日志保持发布时的内容，勿改） ───────────
  static const _Changelog _v388 = _Changelog(
    version: 'v3.8.8',
    date: '2026-12-06',
    zh: [
      _ChangeSection('✨ 新增 / 优化', [
        '网络连接新增「双路由」：可为同一连接配置备用地址（可走 SOCKS5 代理），远程访问不通时自动切换备用线路，回到本地网络后自动切回直连；底部导航栏连接图标显示当前线路角标（直连 / 隧道 / 切换中）与系统 VPN 提示',
        '连接支持「添加到主屏幕」桌面快捷方式，并开放自动化 Intent（zenfile:// 深链），可在 MacroDroid / Tasker 等工具中一键打开指定连接与目录',
        '新增「单文件顺序传输」开关（设置 → 通用设置）：多文件上传改为逐个完成、逐个确认，弱网或隧道中断时已传完的文件不会丢失',
        '「最近文件」页改为渐进式加载：先立即展示已扫描到的文件，全量扫描移至后台进行，大容量存储下不再长时间等待',
        '「特别鸣谢」新增两位用户（Luke040189、吧唧你一口）',
        '优化了其他一些细节',
      ]),
      _ChangeSection('✨ 修复', [
        '修复双窗口「剪切到另一窗口」整个文件夹时可能失败、且源文件夹被误删的问题：同存储卷时改为原目录直接改名瞬间完成，子目录读取失败时终止操作并明确提示，不再删除源文件',
        '打开 / 安装远程 APK 等大文件时新增可取消的下载进度条（显示百分比与已下载字节），缓存完成前不再「点了没反应」',
      ]),
    ],
    en: [
      _ChangeSection('✨ New / Improvements', [
        'Dual-route connections: configure a fallback address (optionally via a SOCKS5 proxy) for the same connection — it switches to the fallback automatically when the primary is unreachable and back to the LAN route once you are home; the bottom-bar connection icon shows a route badge (direct / tunnel / switching) plus a system-VPN hint',
        'Connections now support "Add to Home screen" shortcuts and an automation Intent (zenfile:// deep link) for one-tap access to a specific connection and folder from MacroDroid / Tasker',
        'Added a "Sequential transfer" switch (Settings → General): multi-file uploads complete one by one with per-file confirmation, so files already uploaded survive weak-network or VPN-tunnel drops',
        'The Recent files screen now loads progressively: scanned files appear immediately while the full scan continues in the background, no more long waits on large storage',
        'Two new names added to Special Thanks (Luke040189, 吧唧你一口)',
        'Other minor improvements',
      ]),
      _ChangeSection('✨ Fixes', [
        'Fixed cutting a whole folder to the other pane in dual-window mode possibly failing and deleting the source folder: folders on the same volume are now moved by an instant rename, and the operation aborts with a clear message instead of deleting the source when a subfolder cannot be read',
        'Added a cancellable download progress bar (percentage and bytes downloaded) when opening or installing remote APKs and other large files, instead of "tapped and nothing happened"',
      ]),
    ],
  );

  /// ── 上一版：v3.8.7（已发布，日志保持发布时的内容，勿改） ───────────
  static const _Changelog _v387 = _Changelog(
    version: 'v3.8.7',
    date: '2026-12-04',
    zh: [
      _ChangeSection('✨ 新增 / 优化', [
        '「应用排版/字体」新增「跟随系统字体」选项并设为默认，界面字体随系统字体设置变化；选择其它应用字体时中文固定使用出厂字体，避免被系统主题字体影响',
        '剪切板按钮支持长按拖动悬浮到任意位置，松手即固定；双窗口下按钮只能在所属窗口区域内移动，重启应用后仍保留位置',
        '优化了其他一些细节',
      ]),
      _ChangeSection('✨ 修复', [
        '修复剪切板按钮拖走后窗口顶部文件夹/文件数量行消失、留下空白区域的问题',
        '修复双窗口窄面板下文件大小与右侧三点菜单重叠的问题',
        '修复局域网唤醒页右下角加号按钮被底部导航栏遮挡的问题',
        '修复自定义快捷方式、播放队列、批量重命名预览等弹窗向下滑动时偶尔无法滚动并直接关闭的问题',
      ]),
    ],
    en: [
      _ChangeSection('✨ New / Improvements', [
        'Added a "Follow system font" option (now the default) under App Layout / Font, so the interface font follows your system font setting; when another app font is selected, Chinese text now uses a fixed stock font instead of being overridden by the system theme font',
        'The clipboard button can now be long-pressed and dragged to float anywhere, staying where you drop it; in dual-window mode it is confined to its own pane, and its position is remembered after restarting the app',
        'Other minor improvements',
      ]),
      _ChangeSection('✨ Fixes', [
        'Fixed the folder/file count row at the top of a pane disappearing and leaving a blank area after dragging away the clipboard button',
        'Fixed file size overlapping the three-dot menu in narrow dual-window panes',
        'Fixed the add button on the Wake-on-LAN screen being covered by the bottom navigation bar',
        'Fixed sheets such as custom shortcuts, playback queue and batch-rename preview occasionally failing to scroll down and closing instead',
      ]),
    ],
  );

  /// ── 上一版：v3.8.6（已发布，日志保持发布时的内容，勿改） ───────────
  static const _Changelog _v386 = _Changelog(
    version: 'v3.8.6',
    date: '2026-12-04',
    zh: [
      _ChangeSection('✨ 修复', [
        '修复华为畅享等 EMUI 设备上抽屉页本地存储被误报为多个 USB 存储设备的问题',
        '修复自动清理缓存选择器在滚轮上向下滑动时弹窗被拖拽收缩的问题',
        '修复浏览页点按顶栏单/双窗口切换按钮后图标与提示不刷新的问题',
        '修复分类页「文件夹视图」中仍显示已屏蔽文件夹及其文件的问题',
        '修复 data 目录快速滑动时文件夹应用图标短暂消失的问题',
      ]),
      _ChangeSection('✨ 新增 / 优化', [
        '新增「排除点开头文件（回收站）」独立开关（默认开启），浏览页「查看与排序」与分类页「类别设置」统一管理；关闭后可照常查看隐藏项',
        '关于页联系邮箱更新为 930203811@qq.com',
        '优化了其他一些细节',
      ]),
    ],
    en: [
      _ChangeSection('✨ Fixes', [
        'Fixed local storage being misreported as multiple USB devices in the app drawer on Huawei EMUI devices such as Huawei Enjoy',
        'Fixed the auto-clean cache picker sheet shrinking when swiping down on the wheel selector',
        'Fixed the top-bar single/dual window toggle icon and tooltip not updating after tapping on the browse screen',
        'Fixed blocked folders and their files still showing in the folder view of category screens',
        'Fixed app icons briefly disappearing on folders while fast-scrolling the data directory',
      ]),
      _ChangeSection('✨ New / Improvements', [
        'Added an independent "Exclude dot-prefixed files (trash)" switch (on by default), managed together in browse "View & Sort" and category settings; turn it off to view hidden items as usual',
        'Updated the contact email on the About screen to 930203811@qq.com',
        'Other minor improvements',
      ]),
    ],
  );

  /// ── 上一版：v3.8.5（已发布，日志保持发布时的内容，勿改） ───────────
  static const _Changelog _v385 = _Changelog(
    version: 'v3.8.5',
    date: '2026-11-29',
    zh: [
      _ChangeSection('✨ 修复', [
        '修复启用 SOCKS5 代理时在线播放远程视频一直缓冲、无法播放的问题（播放链路改为与目录浏览使用同一套代理）',
        '修复复制文件进度到 100% 后文件迟迟不出现、进度条持续运行的问题（进度改为真实落盘进度）',
        '修复删除确认等弹窗在部分语言或低分辨率屏幕上按钮挤压、文字溢出的问题',
        '修复文件列表滚动时整页频繁重建导致的掉帧卡顿',
      ]),
      _ChangeSection('✨ 优化', [
        '反馈与崩溃报告现在默认附带日志文件，并新增选填邮箱地址（支持多语言）',
        '启动更新提示的更新内容区域适当加宽，长文本更易阅读',
        '优化大存储设备上的分类扫描、排序与大小统计，减少启动和滑动时的卡顿',
        '优化了其他一些细节',
      ]),
    ],
    en: [
      _ChangeSection('✨ Fixes', [
        'Fixed remote videos endlessly buffering and failing to play when a SOCKS5 proxy is enabled (playback now uses the same proxy settings as directory browsing)',
        'Fixed copies reaching 100% progress while the file took a long time to appear and the progress bar kept running (progress now reflects real data written to disk)',
        'Fixed buttons being squeezed and text overflowing in the delete-confirmation and similar dialogs under some languages or low-resolution screens',
        'Fixed frame drops caused by frequent full-page rebuilds while scrolling file lists',
      ]),
      _ChangeSection('✨ Improvements', [
        'Feedback and crash reports now attach log files by default and include an optional email address (localized)',
        'Widened the changelog area in the startup update dialog for easier reading of long text',
        'Improved category scanning, sorting and size statistics on large-storage devices, reducing freezes at startup and while scrolling',
        'Other minor improvements',
      ]),
    ],
  );

  /// ── 上一版：v3.8.4（已发布，日志保持发布时的内容，勿改） ───────────
  static const _Changelog _v384 = _Changelog(
    version: 'v3.8.4',
    date: '2026-11-26',
    zh: [
      _ChangeSection('✨ 修复', [
        '修复新安装或未授予权限时进入音频分类可能闪退的问题（第三方音频查询插件重复回复导致）',
        '修复通过 Shizuku / 受限路径访问 Android/data 时，包名文件夹本身不显示对应应用图标的问题',
      ]),
      _ChangeSection('✨ 优化', [
        '优化大量文件 / 大存储设备下的列表排序、目录枚举、复制进度与图片探测，减少滑动和文件操作时的卡顿',
        '崩溃报告 / 反馈提交成功后自动清理本地对应记录，避免重复提交',
        '快传不再保存已配对设备名，统一通过「附近设备」重新扫描连接，避免保存后仍需扫描且偶尔连不上',
        '文本编辑器顶部加号改为「新建文本文件 / 导入文本文件」入口，三点菜单中的导入项已移除',
        '优化了其他一些细节',
      ]),
    ],
    en: [
      _ChangeSection('✨ Fixes', [
        'Fixed a crash when entering the audio category on a fresh install or before permissions were granted (caused by a third-party audio query plugin replying twice)',
        'Fixed app icons not showing on the package folders themselves under Android/data when using Shizuku or restricted-path access',
      ]),
      _ChangeSection('✨ Improvements', [
        'Improved performance on libraries with large numbers of files / large storage devices: sorting, directory enumeration, copy progress and image probing are now smoother, reducing freezes while scrolling or working with files',
        'Crash / feedback reports are automatically removed locally after a successful upload, preventing duplicate submissions',
        'Quick Transfer no longer saves paired device names; connections always go through a fresh "Nearby devices" scan, avoiding cases where saved devices still needed a scan and sometimes failed to connect',
        'The text editor plus button now opens a menu with "New text file" / "Import text file"; the import entry has been removed from the overflow menu',
        'Other minor improvements',
      ]),
    ],
  );

  /// ── 上一版：v3.8.3（已发布，日志保持发布时的内容，勿改） ─────────────
  static const _Changelog _v383 = _Changelog(
    version: 'v3.8.3',
    date: '2026-11-25',
    zh: [
      _ChangeSection('✨ 修复', [
        '修复启用 SOCKS5 代理的远程连接（WebDAV / SFTP / FTP 等）在后台复制、下载或上传文件时绕过代理、导致大文件传输超时的问题：现在数据传输与目录浏览使用同一套代理配置',
        '修复 Android 15 及以上系统因 dataSync 前台服务（FTP 服务、Web 分享、自动加密监听）达到 6 小时时限未及时停止而闪退的问题：到达时限时自动关闭服务并同步更新界面状态',
        '修复媒体分类页（文档 / 压缩包 / 下载 / 安装包等）与文件属性面板在文件数量多时因主线程同步读取文件信息导致的卡顿 / 无响应，大小与时间改为异步补齐',
        '修复本地多文件上传完成后进度条内圈不显示的问题',
      ]),
      _ChangeSection('✨ 优化', [
        '从远程服务器复制视频等大文件时，进度到达 100% 后立即关闭进度对话框，文件收尾操作改为后台执行，不再出现进度满格后卡顿等待的情况',
        '底部导航栏的槽位现在可直接选择「远程」侧栏中保存的某个连接作为独立入口，点击即直达该连接（需通过远程访问密码校验）',
        '优化了其他一些细节',
      ]),
    ],
    en: [
      _ChangeSection('✨ Fixes', [
        'Fixed an issue where remote connections with SOCKS5 proxy enabled (WebDAV / SFTP / FTP, etc.) bypassed the proxy during background copy, download or upload, causing large-file transfers to time out: data transfers now use the same proxy settings as directory browsing',
        'Fixed crashes on Android 15+ when dataSync foreground services (FTP server, Web sharing, auto-encryption watch) reached their 6-hour limit without stopping: services now stop automatically and the UI state is updated in sync',
        'Fixed freezes / app-not-responding in media category screens (Documents / Archives / Downloads / APKs, etc.) and the file properties panel on large libraries caused by synchronous file reads on the main thread; sizes and dates are now filled in asynchronously',
        'Fixed the progress ring inner circle not showing after multi-file local uploads complete',
      ]),
      _ChangeSection('✨ Improvements', [
        'When copying large files such as videos from a remote server, the progress dialog now closes as soon as progress reaches 100% and cleanup runs in the background, removing the freeze after full progress',
        'Bottom navigation bar slots can now be assigned directly to a saved connection from the "Remote" sidebar as a standalone shortcut; tapping it opens that connection (subject to the remote-access PIN check)',
        'Other minor improvements',
      ]),
    ],
  );

  /// ── 上一版：v3.8.2（已发布，日志保持发布时的内容，勿改） ────────────
  static const _Changelog _v382 = _Changelog(
    version: 'v3.8.2',
    date: '2026-11-24',
    zh: [
      _ChangeSection('✨ 修复', [
        '修复用文本方式打开 .jar / .war / .aar / .ear 等 Java 归档时可能出现的应用无响应（ANR）：现在这类文件会按压缩包识别，可直接浏览内部文件',
        '文本编辑器新增安全防线：打开超过 10MB 的文件或检测到二进制内容时会给出提示并退回，不再尝试整文件解码渲染导致界面卡死',
        '修复 Android 7.x（API 25）设备上复制文件或检测 Root 权限时的崩溃：改用兼容低版本系统的进程等待方式',
        '修复通过 Shizuku 访问 Android/data 等受限目录时，文件夹内图片 / 视频 / APK 图标不显示的问题',
        '修复抽屉页与「关于 ZenFile」页版本号错误显示为 v3.7.7 的问题，现在始终读取当前安装的实际版本',
      ]),
      _ChangeSection('✨ 优化', [
        '收藏夹说明栏新增「上滑打开收藏夹」开关（默认开启）：系统手势导航容易误触时可随时关闭',
        '「固定操作栏」开关迁入「设置 — 浏览页设置 — 文件浏览器与导航」，并将「显示操作按钮」统一更名为「显示操作栏」；默认关闭，开启后滚动列表时操作栏保持可见',
        '补充 Windows 桌面端基础适配、媒体扫描与鼠标交互等改动，不影响 Android 端使用',
        '优化了其他一些细节',
      ]),
    ],
    en: [
      _ChangeSection('✨ Fixes', [
        'Fixed an app-not-responding (ANR) issue when opening .jar / .war / .aar / .ear Java archives as text: these files are now recognised as archives and can be browsed directly',
        'Added safeguards to the text editor: files larger than 10MB or detected as binary now show a notice and close instead of being fully decoded and rendered, which could freeze the app',
        'Fixed crashes on Android 7.x (API 25) when copying files or checking root access by using a process-waiting method compatible with older system versions',
        'Fixed missing images, video thumbnails and APK icons inside restricted folders such as Android/data when using Shizuku access',
        'Fixed the version number in the drawer and on the "About ZenFile" page being stuck at v3.7.7; it now always reads the installed version',
      ]),
      _ChangeSection('✨ Improvements', [
        'Added a "Swipe up to open Favorites" toggle in the Favorites panel (enabled by default), so the gesture can be turned off when it conflicts with system navigation',
        'Moved the "Keep action bar pinned" toggle to Settings - Browse settings - File browser and navigation, and renamed "Show action buttons" to "Show action bar" for consistency. It is off by default and keeps the bar visible while scrolling when enabled',
        'Added groundwork for Windows desktop support, including media scanning and mouse interaction improvements; Android behaviour is unchanged',
        'Other minor improvements',
      ]),
    ],
  );

  /// ── 上一版：v3.8.1（已发布，日志保持发布时的内容，勿改） ────────────
  static const _Changelog _v381 = _Changelog(
    version: 'v3.8.1',
    date: '2026-11-19',
    zh: [
      _ChangeSection('✨ 修复', [
        '修复部分远程连接（如 WebDAV）保存后 SOCKS5 代理设置丢失、导致连接超时的问题',
        '修复加密备份在不输入口令的情况下也能恢复的问题：现在必须输入正确口令才能恢复，取消或输错都不会改动现有设置',
      ]),
      _ChangeSection('✨ 优化', [
        '备份口令改为按需勾选：只有勾选「加密备份」才需要设置口令，不勾选则直接备份',
        '优化了其他一些细节',
      ]),
    ],
    en: [
      _ChangeSection('✨ Fixes', [
        'Fixed an issue where SOCKS5 proxy settings were lost after saving some remote connections (such as WebDAV), causing connection timeouts',
        'Fixed an issue where encrypted backups could be restored without a passphrase: the correct passphrase is now required, and cancelling or entering a wrong one leaves existing settings untouched',
      ]),
      _ChangeSection('✨ Improvements', [
        'Backup passphrase is now opt-in: only enable "Encrypt this backup" when you want to set one, otherwise the backup is created directly',
        'Other minor improvements',
      ]),
    ],
  );

  /// ── 上一版：v3.8.0（已发布，日志保持发布时的内容，勿改） ────────────
  static const _Changelog _v380 = _Changelog(
    version: 'v3.8.0',
    date: '2026-11-18',
    zh: [
      _ChangeSection('✨ 修复', [
        '修复打开较大的 Excel 表格时可能出现的应用无响应（ANR）：表格解析移至后台线程完成，并限制单次读入的行列数量',
        'Excel 表格改为按需渲染：只构建当前屏幕可见的行并预加载下一屏，可流畅滚动查看全部已解析内容，不再截断到前 100 行',
        '打开超过 20MB 的 Office 文档时不再强制使用外部应用，而是弹出「打开方式」由你选择继续用 ZenFile 查看还是用其他应用打开',
      ]),
      _ChangeSection('✨ 优化', [
        '扫一扫改用完全开源的扫描引擎，不再包含 Google ML Kit 闭源组件；应用现在是完整的自由开源软件（FOSS），无需再拆分成两个版本',
        '「自定义快捷方式」的分类卡片样式新增「列表」选项：分类页可切换为紧凑的单列列表，右侧显示条目数量；默认仍是「极简」样式',
        '优化了其他一些细节',
      ]),
    ],
    en: [
      _ChangeSection('✨ Fixes', [
        'Fixed an "app is not responding" (ANR) dialog when opening large Excel spreadsheets: parsing now runs on a background thread with bounded row/column limits',
        'Excel sheets are now rendered on demand: only the visible rows plus the next screen are built, so you can scroll smoothly through all parsed content instead of being capped at the first 100 rows',
        'Opening an Office document larger than 20MB no longer forces an external app; a chooser now lets you continue in ZenFile or open it in another app',
      ]),
      _ChangeSection('✨ Improvements', [
        'The scanner now uses a fully open-source engine and no longer bundles the proprietary Google ML Kit, making ZenFile completely free and open-source software (FOSS) with no need for separate builds',
        'Added a "List" option to the category card styles in "Customize shortcuts": the categories page can now switch to a compact single-column list with item counts on the right. The default is still the "Minimal" style',
        'Other minor improvements',
      ]),
    ],
  );

  /// ── 上一版：v3.7.9（已发布，日志保持发布时的内容，勿改） ────────────
  static const _Changelog _v379 = _Changelog(
    version: 'v3.7.9',
    date: '2026-11-17',
    zh: [
      _ChangeSection('✨ 修复', [
        '修复图片查看器中部分图片被拉伸变形（画面压扁 / 拉宽）的问题：解码缩略时不再把非正方形图片强制按正方形比例解码，原始比例始终保留',
        '修复图片查看器「适应宽度 / 适应高度 / 原始大小」三种查看模式全部表现为放大铺满、且无法缩回适应窗口的问题；现在切换模式会正确跳转到目标比例，捏合缩放后再切换模式也能立即生效',
        '优化启动阶段的负载，降低个别设备上冷启动卡顿甚至触发「应用无响应」的概率：回收站记录的解析移至后台线程完成，回收站过期自动清理改为批量完成后一次性保存',
      ]),
      _ChangeSection('✨ 优化', [
        '平板与大屏设备上，媒体分类页的网格会在空间充裕时自动增加列数，修复了图标和卡片显示过大的问题；手机端的布局不受影响',
        '优化了其他一些细节',
      ]),
    ],
    en: [
      _ChangeSection('✨ Fixes', [
        'Fixed some images appearing stretched or squashed in the image viewer: non-square images are no longer force-decoded as squares during downsampling, so the original aspect ratio is always preserved',
        'Fixed the three viewer modes (fit width / fit height / original size) all rendering as an enlarged, edge-to-edge image with no way to zoom back out to the fit window. Switching modes now jumps to the correct scale, and switching after a pinch-zoom takes effect immediately',
        'Reduced work during app startup to lower the chance of a stuttery cold start or an "app is not responding" dialog on some devices: recycle-bin records are now parsed on a background thread, and automatic cleanup of expired recycle-bin items saves its state only once after the whole batch',
      ]),
      _ChangeSection('✨ Improvements', [
        'On tablets and other large screens, the media category grid now automatically adds columns when there is plenty of space, fixing oversized icons and cards. The layout on phones is unchanged',
        'Other minor improvements',
      ]),
    ],
  );

  /// ── 上一版：v3.7.8（已发布，日志保持发布时的内容，勿改） ────────────
  static const _Changelog _v378 = _Changelog(
    version: 'v3.7.8',
    date: '2026-11-15',
    zh: [
      _ChangeSection('✨ 修复', [
        '修复媒体分类页「显示远程文件」菜单项的操作歧义：原先同时显示左侧勾选框、行内开关图标和随状态翻转的「隐藏/显示」标题，三种互相冲突的信号让用户无法判断点下去到底是隐藏还是显示；现改为与排序/视图菜单一致的单一信号（固定标题「显示远程文件」+ 勾选 ✓，✓ 表示当前正在显示远程文件），操作含义一目了然',
        '修复音频 / 视频分类页「显示播放器控制器」菜单项同样的勾选与开关图标冲突问题（音频、视频两个菜单一并修复）',
        '点击媒体分类页的「继续播放」控制器卡片直接进入播放器页面且不再自动播放（停在记忆进度）；只有点击左侧的播放 / 暂停按钮才会播放或暂停（音频为后台播放切换，视频为进场即播放）；此前点击卡片进入视频播放页会立即自动播放的问题一并修复',
      ]),
    ],
    en: [
      _ChangeSection('✨ Fixes', [
        'Fixed the ambiguous "Show remote files" menu item on the media category page: it previously combined a left-side checkbox, an inline toggle icon and a state-flipping "Hide/Show" label, and the three conflicting signals made it impossible to tell whether tapping would hide or show. It now uses a single, consistent signal (fixed label "Show remote files" + checkmark ✓, where ✓ means remote files are currently shown), so the action is unambiguous',
        'Fixed the same checkbox / toggle-icon conflict on the "Show player controller" menu item of the audio and video category pages (both menus fixed at once)',
        'Tapping the "resume playback" controller card on the media category pages now opens the player page directly without auto-playing (it stays paused at the remembered position); playback is only started or paused via the left play / pause button (background playback toggle for audio, play-on-enter for video). This also fixes the video player automatically starting playback when the card was tapped',
      ]),
    ],
  );

  /// ── 上一版：v3.7.7（已发布，日志保持发布时的内容，勿改） ────────────
  static const _Changelog _v377 = _Changelog(
    version: 'v3.7.7',
    date: '2026-11-15',
    zh: [
      _ChangeSection('✨ 新增', [
        '支持直接读取音频文件内嵌歌词：MP3（ID3v2 USLT / SYLT）、FLAC / OGG / Opus（Vorbis LYRICS）、M4A / MP4（©lyr）、APE、WAV 等常见格式的歌词标签均可识别，不再需要同名 .lrc 文件；加载顺序为「同名 .lrc → 文件内嵌歌词 → 在线搜索」，本地与远程服务器（SFTP / SMB / WebDAV / FTP）上的音频都支持，且只读取标签区的小段数据，不整曲下载',
        '支持逐字歌词的毫秒时间戳格式：部分音乐软件导出的歌词采用 [起始毫秒,时长] 与 (起始毫秒,时长) 写法，此前会被当成普通文本丢弃；现在可正确解析并逐字高亮，标准 LRC 与 Enhanced LRC 的显示效果保持不变',
        '播放页与通知栏在媒体库未收录或缺少艺术家信息时，会读取音频文件自身的标签补上真实歌手名，在线歌词搜索也改用该名称，不再显示「未知艺术家」',
      ]),
      _ChangeSection('✨ 修复', [
        '修复打开大型 RAR / 7z / ZIP 压缩包时界面无响应、甚至被系统判定为「应用无响应」的问题：压缩包解析、文件名处理、目录折叠与排序全部改在后台线程完成，界面线程只接收轻量索引；进入各级子目录不再重复扫描整包，条目再多也能流畅浏览',
        '修复部分设备在上一次异常退出后重启时出现的「初始化失败 / 内容提供者发布超时」：把启动期的崩溃取证落盘与图标别名批量写入移出主线程，避免与系统 ContentProvider 初始化叠加时拖长冷启动',
      ]),
      _ChangeSection('✨ 优化', [
        '内嵌标签解析全部放到后台线程，打开大体积音频也不会卡住界面；找不到歌词时会给出便于排查的原因提示',
        '优化了其他一些细节',
      ]),
    ],
    en: [
      _ChangeSection('✨ New', [
        'Embedded lyrics can now be read directly from audio files: ID3v2 USLT / SYLT in MP3, Vorbis LYRICS in FLAC / OGG / Opus, the ©lyr atom in M4A / MP4, APEv2 tags and ID3 chunks inside WAV are all recognised, so a matching .lrc file is no longer required. Loading order is "sidecar .lrc → embedded lyrics → online search", and it works for both local files and audio on remote servers (SFTP / SMB / WebDAV / FTP). Only the small tag area is read — the whole track is never downloaded',
        'Added support for millisecond-based word-level lyrics: some music apps export timestamps as [startMs,duration] and (startMs,duration), which used to be discarded as plain text. These are now parsed correctly with per-character highlighting, while standard LRC and Enhanced LRC rendering is unchanged',
        'When the media library has no artist information, the player and the notification now read the artist tag stored in the audio file itself. Online lyric search uses the same real name instead of showing "Unknown artist"',
      ]),
      _ChangeSection('✨ Fixes', [
        'Fixed the UI freezing (and the resulting "app is not responding" dialog) when opening large RAR / 7z / ZIP archives: archive parsing, filename handling, directory folding and sorting now all run on a background isolate, and the UI thread only receives a lightweight index. Navigating into nested folders no longer rescans the entire archive, so even archives with a huge number of entries stay responsive',
        'Fixed an "initialization failure / timeout publishing content providers" on some devices when restarting after a previous abnormal exit: crash-forensics disk writes and the batch of app-icon alias updates are no longer performed on the main thread during cold start, avoiding contention with system ContentProvider initialization',
      ]),
      _ChangeSection('✨ Improvements', [
        'Tag parsing now runs entirely on a background thread, so opening large audio files never freezes the UI. When no lyrics are found, a short reason is shown to help diagnose the cause',
        'Other minor improvements',
      ]),
    ],
  );

  /// ── 上一版：v3.7.6（已发布，日志保持发布时的内容，勿改） ────────────
  static const _Changelog _v376 = _Changelog(
    version: 'v3.7.6',
    date: '2026-11-13',
    zh: [
      _ChangeSection('✨ 修复', [
        '修复粘贴 / 剪切大文件夹时界面卡死无响应：粘贴（含向压缩包追加文件夹）前需要对整个目录树逐项清点，此前这一步在界面线程上进行，文件夹一大就会独占线程数秒，系统弹出「应用无响应」；现在整树清点全部移到后台线程，界面全程可响应，进度与取消不受影响',
        '修复查看大文件夹「属性」时界面卡死：属性页的「大小 / 文件数」此前也在界面线程上逐项统计，大目录会让触摸点击迟迟得不到响应；现在统计移到后台线程，弹窗即点即出，算完自动填入',
        '修复压缩包内添加大文件夹时界面卡死：添加前的目录枚举同样移到后台线程；不再跟随符号链接，与粘贴 / 压缩路径的防环策略一致',
      ]),
    ],
    en: [
      _ChangeSection('✨ Fixes', [
        'Fixed the UI freezing when pasting / moving large folders: before pasting (including appending a folder into an archive) the whole directory tree had to be enumerated item by item, and this ran on the UI thread — a big folder could monopolise it for seconds and trigger the "app isn\'t responding" dialog. Tree enumeration now runs entirely on a background thread; the UI stays responsive and progress / cancel are unaffected',
        'Fixed the UI freezing when viewing the properties of a large folder: the size / file count on the properties page was also tallied on the UI thread, so taps on a big directory went unanswered. The tally now runs on a background thread — the dialog opens instantly and fills in when done',
        'Fixed the UI freezing when adding a large folder inside an archive: the pre-add directory enumeration also moved to a background thread. Symbolic links are no longer followed, consistent with the loop-protection used by paste / archive paths',
      ]),
    ],
  );

  /// ── 上一版：v3.7.5（已发布，日志保持发布时的内容，勿改） ────────────
  static const _Changelog _v375 = _Changelog(
    version: 'v3.7.5',
    date: '2026-11-09',
    zh: [
      _ChangeSection('✨ 修复', [
        '修复 HEIC / HEIF 照片导致闪退：部分手机（realme、小米等）相机默认保存为 HEIF，引擎会对这类照片整幅全尺寸解码，遇到 10-bit HDR 或多张同时加载时直接终止进程；现在改为按显示尺寸降采样后再解码，并限制同时解码数量，列表与全屏查看均不再闪退',
        '修复崩溃报告满屏乱码：native 崩溃时系统给出的是二进制 tombstone，此前被当成文本直接解码，日志里全是乱码；现在只提取可读内容、把二进制段折叠显示，中文路径也不会被误判',
        '修复分类页隐藏远程文件后无法切换视图：视频、音频、图片类别关闭「显示远程文件」时，「全部项目 / 文件夹」切换会一起消失，用户被锁在文件夹视图；现在两种切换互不影响，且过滤后只剩远程目录时会正常显示空状态',
        '修复退出快传页面时写出无用的错误日志：反复连接、断开或中途退出会因重复清理 P2P 组产生一条错误记录（不影响使用，但会被当成崩溃上报）；断开操作现在可重复执行，无活跃连接时直接视为已断开',
        '修复诊断日志把后台时间误记成「界面卡顿」：应用退到后台被系统冻结后再回前台，会把几小时的后台时长算成一次卡顿；现在改用单调时钟并只在应用前台计时，卡顿记录更可信',
      ]),
      _ChangeSection('✨ 优化', [
        '删除文件确认弹窗：「不再提示」改为「取消」左侧的独立按钮，去掉勾选框；点击后会二次提醒，并告知后续可在「通用设置 → 媒体与默认操作 → 删除文件确认」重新开启，避免误触后找不到恢复开关',
        '优化了其他一些细节',
      ]),
    ],
    en: [
      _ChangeSection('✨ Fixes', [
        'Fixed crashes caused by HEIC / HEIF photos: cameras on some phones (realme, Xiaomi and others) save in HEIF by default, and the engine decoded these at full resolution — 10-bit HDR shots or several images loading at once could kill the process outright. Photos are now downsampled to the display size with concurrent decoding capped, in both lists and the full-screen viewer',
        'Fixed crash reports being full of gibberish: for native crashes Android supplies a binary tombstone, which was previously decoded as plain text. Readable strings are now extracted and binary runs collapsed, and Chinese paths are no longer misdetected',
        'Fixed the view switch disappearing after hiding remote files in category pages: turning off "Show remote files" for Video / Audio / Images also removed the "All items / Folders" switch and locked users into folder view. The two switches are now independent, and an empty state is shown when only remote folders remain',
        'Fixed a harmless error log written when leaving Quick Transfer: repeatedly connecting, disconnecting or backing out mid-transfer could report a failure while cleaning up the P2P group (no user-visible effect, but it was captured as a crash). Disconnect is now idempotent — no active group simply counts as disconnected',
        'Fixed diagnostic logs mistaking background time for a UI stall: after the app was frozen in the background, the whole gap (hours) was recorded as one stall on return. The watchdog now uses a monotonic clock and only measures while the app is in the foreground',
      ]),
      _ChangeSection('✨ Improvements', [
        'Delete confirmation: the "Don\'t ask again" checkbox is gone — it is now a separate button to the left of Cancel. Tapping it shows a second reminder with the path to re-enable the prompt (General settings → Media & default actions → Delete file confirmation)',
        'Other minor improvements',
      ]),
    ],
  );

  /// ── 上一版：v3.7.4（已发布，日志保持发布时的内容，勿改） ────────────
  static const _Changelog _v374 = _Changelog(
    version: 'v3.7.4',
    date: '2026-11-07',
    zh: [
      _ChangeSection('✨ 修复', [
        '修复打开超大照片时闪退：图片解码改为按屏幕尺寸降采样，不再整幅原图解码 —— 此前一亿像素的照片要申请约 400 MB 位图，内存不足时由引擎直接终止进程，连报错都来不及',
        '修复首次使用或文件很多时界面卡住无响应：「最近」列表扫描里一处两两路径比对改为一次性记账（复杂度从 n² 降到 n），文件信息改为分批读取、每批之间让出，界面不再被长时间独占',
        '修复「按大小排序」时文件夹不参与排序：选择「大小（大）」或「大小（小）」后，文件夹此前因为大小恒按 0 计算，总是堆在最后或最前；现在改为按文件夹内实际内容总大小参与排序，尚未算完的目录先按已知大小排列，算完几秒内自动归位',
        '修复 WinRAR 压缩的 zip 无法解压：中文 Windows 下 WinRAR 默认用 GBK 写文件名，此前这类压缩包会直接报错、完全打不开；现在能正常解压、预览与查看，中文文件名也能正确还原',
        '修复解压缩对话框的目标路径被截断：低分辨率屏或路径层级较深时，路径不再单行省略，而是自动折行完整显示',
      ]),
      _ChangeSection('✨ 优化', ['优化了其他一些细节']),
    ],
    en: [
      _ChangeSection('✨ Fixes', [
        'Fixed a crash when opening very large photos: images are now downsampled to the screen size instead of being decoded at full resolution — a 100-megapixel photo used to need a ~400 MB bitmap, and the engine killed the process outright when memory ran out, before any error could surface',
        'Fixed the UI freezing with no response on first use or when there are many files: a pairwise path comparison in the "Recent" scan is now a single bookkeeping pass (from n² down to n), and file stats are read in batches with a yield between them, so the UI is no longer monopolised for seconds',
        'Fixed folders being left out of size sorting: after choosing "Size (largest)" or "Size (smallest)", folders used to pile up at the very bottom or top because their size was always counted as 0. They now sort by the total size of their contents; folders still being measured fall back to a placeholder and move into place within a few seconds once the scan finishes',
        'Fixed zip files created by WinRAR failing to extract: on Chinese Windows, WinRAR writes filenames in GBK by default, and such archives used to fail with an error and could not be opened at all. They now extract, preview and open normally, with Chinese filenames restored correctly',
        'Fixed the destination path being truncated in the extract dialog: on low-resolution screens or with deeply nested paths, the path now wraps and shows in full instead of being cut off on a single line',
      ]),
      _ChangeSection('✨ Improvements', ['Other minor improvements']),
    ],
  );

  /// ── 上一版：v3.7.3（已发布，日志保持发布时的内容，勿改） ────────────
  static const _Changelog _v373 = _Changelog(
    version: 'v3.7.3',
    date: '2026-11-05',
    zh: [
      _ChangeSection('✨ 新功能', [
        '视频播放器手势全面升级：双击画面左 / 中 / 右区域分别快退 10 秒、播放暂停、快进 10 秒；长按倍速可自定义（1.25x / 1.5x / 2x / 3x，默认 2x）；上下滑调节亮度与音量，并可设置左右两侧分别控制哪一项（默认左亮度、右音量，与主流播放器一致）；播放器菜单新增「手势设置」，改完立即生效',
        '横向滑动调节进度的速率改为固定值：滑满一屏固定快进或快退 90 秒，不再随视频时长放大 —— 两小时的电影也不会稍一滑动就跳过好几分钟',
      ]),
      _ChangeSection('✨ 修复', [
        '修复系统「打开方式」列表不全：部分应用（如 NextPlayer）此前不会出现在列表里，现在能正常列出并选择',
        '缓解长时间使用后内存持续升高、界面卡死无响应的问题：分类页的视频缩略图缓存改为有上限的自动淘汰（不再只进不出），缩略图启动预载加了上限，并接入系统低内存通知 —— 系统提示内存紧张时立即释放图片与缩略图缓存',
        '优化了其他一些细节',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'A full gesture overhaul for the video player: double-tap the left / middle / right third of the screen to rewind 10s, play-pause or forward 10s; the long-press speed is now configurable (1.25x / 1.5x / 2x / 3x, default 2x); vertical swipes adjust brightness and volume, and you can choose which side controls which (default: brightness on the left, volume on the right, matching most players); a new "Gesture settings" entry in the player menu applies changes immediately',
        'Horizontal swipe seeking now uses a fixed rate: a full swipe is always 90 seconds either way instead of scaling with duration, so a two-hour movie no longer jumps several minutes on a small swipe',
      ]),
      _ChangeSection('✨ Fixes', [
        'Fixed an incomplete system "Open with" list: some apps (for example NextPlayer) never appeared before and are now listed and selectable',
        'Eased steadily growing memory usage and freezes after long sessions: the category page video-thumbnail cache is now a size-capped LRU instead of growing forever, startup thumbnail preloading has a hard cap, and the app now listens for the system low-memory signal and releases image and thumbnail caches when it fires',
        'Other minor improvements',
      ]),
    ],
  );

  /// ── 上一版：v3.7.2（已发布，日志保持发布时的内容，勿改） ────────────
  static const _Changelog _v372 = _Changelog(
    version: 'v3.7.2',
    date: '2026-11-04',
    zh: [
      _ChangeSection('✨ 新功能', [
        '空间页新增「扫描去重」：按文件内容精确比对（SHA-256），只挑出完全相同的重复文件；默认勾选较旧的副本并推荐保留最新一份，任意条目都可自行勾选或取消，清理前二次确认，开启回收站时还能撤销',
        '「打开方式」重构为统一弹窗：本应用与所有能打开该格式的应用同列展示（真实图标 + 应用名），可选「始终」或「仅此一次」；分类页的视频、音频、图片、截图、压缩包、安装包点击文件都会先询问，不再默认用本应用打开',
        '视频播放器支持双指捏合缩放画面（1x–5x），缩放后非全屏观看时显示「还原画面」按钮，切换集数自动还原',
      ]),
      _ChangeSection('✨ 界面优化', ['「最近」列表遵循「显示隐藏文件」开关：关闭时不再列出系统隐藏文件与隐藏目录中的文件']),
      _ChangeSection('✨ 修复', [
        '修复部分 Windows 电脑的 SMB 共享连接后根目录空白、且没有任何提示的问题：现在会明确告知共享列表读取失败，并支持手动输入共享名直接进入（可直接粘贴共享地址，自动识别）',
        '修复若干崩溃：原生通道重复回复导致的 IllegalStateException、超大照片与 HEIC 缩略图全尺寸解码导致的引擎异常终止（顺带缓解高内存占用下的卡死无响应）、冷启动时插件通道尚未就绪导致的分享与音频会话异常',
        '优化了其他一些细节',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'Duplicate scan on the Storage page: files are compared by content (SHA-256), so only truly identical duplicates are grouped; older copies are ticked by default with the newest one recommended to keep, every item can be ticked or unticked freely, cleaning asks for confirmation first and can be undone when the recycle bin is enabled',
        'A unified "Open with" dialog: this app and every app that can handle the file type are listed together with real icons and app names, plus "Always" / "Just once"; videos, audio, images, screenshots, archives and APKs opened from the category pages now ask first instead of always using this app',
        'The video player supports pinch-to-zoom (1x–5x); a "Reset Zoom" button appears when zoomed in non-fullscreen mode, and the zoom resets automatically when switching episodes',
      ]),
      _ChangeSection('✨ UI Improvements', [
        'The "Recent" list now follows the show-hidden-files switch: when it is off, system hidden files and files inside hidden folders are no longer listed',
      ]),
      _ChangeSection('✨ Fixes', [
        'Fixed a blank root directory with no explanation when connecting to SMB shares on some Windows PCs: the app now states that the share list could not be read, and lets you type a share name directly (you can paste a share address and it is parsed automatically)',
        'Fixed several crashes: an IllegalStateException caused by a native channel replying twice, an engine abort caused by decoding very large photos and HEIC thumbnails at full resolution (which also eases freezes on devices under memory pressure), and sharing / audio-session failures on cold start when the plugin channel was not ready yet',
        'Other minor improvements',
      ]),
    ],
  );

  /// ── 上一版：v3.7.1（已发布，日志保持发布时的内容，勿改） ────────────
  static const _Changelog _v371 = _Changelog(
    version: 'v3.7.1',
    date: '2026-10-30',
    zh: [
      _ChangeSection('✨ 新功能', [
        '关于页新增「特别鸣谢」：打赏者、原作者、开源组件与建议反馈用户一目了然，README 同步更新致谢章节',
        '新增《隐私政策》同意页：首次安装或覆盖安装旧版本后首次启动都会弹出，不同意则无法使用应用；政策更新后会再次弹出，内容支持全部 10 种语言',
      ]),
      _ChangeSection('✨ 界面优化', ['音频播放器的音频文件格式徽标去除边框与底色，仅保留文字显示']),
      _ChangeSection('✨ 修复', [
        '修复覆盖安装后启动黑/白屏很久、需要切一次任务栏再切回才能进入首页的问题',
        '修复覆盖安装后《隐私政策》同意页不显示的问题，并堵住由此可能绕过协议直接进入首页的漏洞',
        '启动提速：连接服务、自动加密、回收站等初始化移至首帧之后并行执行，不再拖慢启动',
        '优化了其他一些细节',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'The About page gains a "Special Thanks" section: donors, the original author, open-source components and users who gave suggestions & feedback, with the README acknowledgements updated as well',
        'A Privacy Policy consent page is added: it appears on first install or on the first launch after upgrading from an older version; the app cannot be used without agreeing, and the page re-appears whenever the policy is updated — available in all 10 supported languages',
      ]),
      _ChangeSection('✨ UI Improvements', [
        'The audio-format badge on the player page drops its border and background, keeping only the text',
      ]),
      _ChangeSection('✨ Fixes', [
        'Fixed a long black/white screen after installing an update over a previous version, which required switching to the recent-apps view and back before the home page appeared',
        'Fixed the Privacy Policy consent page not showing after upgrading, and closed the loophole that could bypass the policy and enter the home page directly',
        'Faster startup: initialization of connections, auto-encryption and the recycle bin now runs in parallel after the first frame instead of delaying launch',
        'Other minor improvements',
      ]),
    ],
  );

  /// ── v3.7.0 ───────────────────────────────────────────────────────────
  static const _Changelog _v370 = _Changelog(
    version: 'v3.7.0',
    date: '2026-10-29',
    zh: [
      _ChangeSection('✨ 新功能', [
        '播放页新增实时音频频谱：跟随正在播放的音乐真实跳动，高中低频高低分明；绿色→黄色→红色 LED 分段柱形，带峰值帽与下沉倒影（右上角三点菜单可关闭，默认开启，选择会被记住）',
        '播放模式改为菜单选择：点击播放器底部的播放模式按钮弹出菜单，直接选择「顺序播放 / 列表循环 / 单曲循环 / 随机播放」，当前模式高亮并打勾，无需再反复点击切换',
      ]),
      _ChangeSection('✨ 界面优化', ['播放页进度条与播放时间紧贴频谱倒影区，版面更紧凑']),
      _ChangeSection('✨ 其他', [
        '频谱优先读取本应用自身的音频输出，绝大多数机型无需麦克风权限；仅个别机型需要回退时才会申请一次，拒绝后不再重复弹窗',
        '优化了其他一些细节',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'The player page gains a real-time audio spectrum: it follows the music that is actually playing, with clear low / mid / high separation; green → yellow → red LED segments with peak caps and a mirrored reflection (can be turned off in the top-right overflow menu; on by default and remembered)',
        'Playback mode is now picked from a menu: tap the mode button at the bottom of the player to open a menu and choose "Sequential / Repeat all / Repeat one / Shuffle" directly, with the current mode highlighted and ticked — no more repeated tapping to cycle',
      ]),
      _ChangeSection('✨ UI Improvements', [
        'Tighter layout on the player page: the progress bar and playback time now sit right against the spectrum reflection',
      ]),
      _ChangeSection('✨ Others', [
        'The spectrum reads this app\'s own audio output first, so no microphone permission is needed on most devices; a single request is only made on the few devices that need a fallback, and declining it will not prompt again',
        'Other minor improvements',
      ]),
    ],
  );

  /// ── 当前版本：v3.6.8 ────────────────────────────────────────────────
  static const _Changelog _v368 = _Changelog(
    version: 'v3.6.8',
    date: '2026-10-28',
    zh: [
      _ChangeSection('✨ 新功能', [
        '新增「自动下载歌词」：本地没有歌词时自动在线搜索并下载，优先支持逐字显示的歌词（歌词设置中可关闭）',
        '新增崩溃自动收集与「问题反馈」：应用闪退后下次启动会弹窗提示，可直接描述问题并一键上报崩溃日志（含完整堆栈），无需再手动发送；也可在「关于 ZenFile → 联系与分享 → 问题反馈」主动提交问题并自愿附带日志',
      ]),
      _ChangeSection('🐛 问题修复', [
        '修复其他应用分享文件到本应用时，冷启动后只停留在首页的问题：现在「打开」直接打开文件、「打开所在位置」直接定位到文件位置（已授权的 Android/data 等受限目录同样生效），普通目录的文件不再被复制到应用缓存',
        '修复音乐后台播放时，反复进出视频播放页导致应用闪退的问题',
        '修复在线搜索歌词时歌名与歌手未正确拆分、歌手框被填入「未知艺术家」的问题：现在会按「歌名 - 歌手」命名规范自动识别填入',
      ]),
      _ChangeSection('✨ 其他', ['优化了其他一些细节']),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'New "auto-download lyrics": when no local lyrics are found, they are searched and downloaded online automatically, preferring word-by-word (enhanced) lyrics; can be turned off in the lyric settings',
        'Automatic crash collection and a new "Feedback" channel: after a crash, the app prompts on next launch so you can describe the problem and report the crash log (with full stack trace) in one tap — no more sending logs manually; you can also submit feedback with optional logs under "About ZenFile → Contact & share → Feedback"',
      ]),
      _ChangeSection('🐛 Fixes', [
        'Fixed files shared from other apps only landing on the home page on cold start: "Open" now opens the file directly and "Open containing folder" jumps straight to its location (also for restricted directories like Android/data when already authorized), and files in normal directories are no longer copied to the app cache',
        'Fixed a crash when repeatedly entering and leaving the video player while music keeps playing in the background',
        'Fixed online lyric search filling the artist box with an "Unknown artist" placeholder: title and artist are now split automatically from common "title - artist" file names',
      ]),
      _ChangeSection('✨ Others', ['Other minor improvements']),
    ],
  );

  /// ── 当前版本：v3.6.7 ────────────────────────────────────────────────
  static const _Changelog _v367 = _Changelog(
    version: 'v3.6.7',
    date: '2026-10-26',
    zh: [
      _ChangeSection('✨ 新功能', [
        '新增 SOCKS5 代理：FTP / SFTP / WebDAV / SMB 远程连接可按连接单独配置 SOCKS5 代理（支持用户名 / 口令鉴权），经代理访问虚拟内网中的网盘；在添加 / 编辑连接向导的「代理设置」中开启',
        '「应用克隆」替代原「应用分身」：APK 长按菜单与操作面板新增「克隆应用」，自动改包名并重新签名，生成可与原应用共存安装的克隆安装包，无需 Shizuku / root；克隆管理入口移至「应用管理」页顶栏',
        '歌词在线搜索升级：自动模式同时并发搜索 QQ 音乐 / 酷狗 / LRCLIB 三个歌词源，结果合并展示并标注来源；原「歌词搜索源」设置入口移除，统一收敛到在线搜索弹窗',
        '删除确认弹窗新增「移入回收站」勾选框：勾选后本次删除改为移入系统回收站',
      ]),
      _ChangeSection('✨ 界面优化', [
        '「连接」与「设置」页改为全屏显示：自动隐藏顶栏（抽屉 / 搜索 / 常用功能行），内容更沉浸；按返回键可从这两页回到分类页',
        '关闭「导航栏常驻其他页面」时，「浏览」「连接」「设置」页不再显示底部导航栏，仅分类页常显（开启常驻时行为不变）',
        '歌词 classic 风格按「已播放 / 当前播放 / 未播放」三态着色',
      ]),
      _ChangeSection('🐛 问题修复', [
        '修复 SAF 远程连接无法编辑的问题：现在可以直接重命名（GitHub issue #44）',
        '修复浏览页波形进度条与 PDF 双指缩放场景下，慢速点击 / 长按因手势竞争而失效的问题',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'New SOCKS5 proxy: each FTP / SFTP / WebDAV / SMB remote connection can be configured with its own SOCKS5 proxy (username / password auth supported), letting you reach intranet-only network drives through the proxy; enable it under "Proxy settings" in the connection wizard',
        '"App clone" replaces the previous "App clones": the APK long-press menu and action sheet gain "Clone app" — the APK is repacked with a new package name and signature so the clone can be installed alongside the original, no Shizuku / root required; the clone manager entry moves to the top bar of the App management page',
        'Lyrics online search upgraded: auto mode now queries QQ Music / Kugou / LRCLIB in parallel, merging the results with their sources labelled; the separate "lyrics search source" setting is removed and folded into the online search dialog',
        'The delete confirmation dialog gains a "Move to recycle bin" checkbox: when checked, the deletion becomes a move to the system recycle bin',
      ]),
      _ChangeSection('✨ Interface', [
        'The Connections and Settings pages are now full-screen: the top bar (drawer / search / quick actions) hides automatically for a more immersive view; press back to return to the category page from either',
        'When "Keep the nav bar on other pages" is off, the Browse / Connections / Settings pages no longer show the bottom nav bar — only the category page keeps it (unchanged when the toggle is on)',
        'The classic lyric style now colours lines by state — played / current / unplayed',
      ]),
      _ChangeSection('🐛 Fixes', [
        'Fixed SAF remote connections being impossible to edit: they can now be renamed directly (GitHub issue #44)',
        'Fixed slow taps / long presses failing on the browse waveform seekbar and in PDF two-finger zoom due to gesture competition',
      ]),
    ],
  );

  /// ── v3.6.6 ──────────────────────────────────────────────────────────
  static const _Changelog _v366 = _Changelog(
    version: 'v3.6.6',
    date: '2026-10-25',
    zh: [
      _ChangeSection('✨ 新功能', [
        '删除文件确认弹窗现在会列出待删条目：每项显示文件类型图标与文件名，弹窗高度随条目数量自适应——条目少时是一行紧凑小条，条目多时是限高可滚动的列表；超过 50 项时末尾汇总显示「还有 N 项」',
        '文件操作菜单新增「用文本编辑器打开」：任意非图音视、非压缩包的文件都能直接用内置文本编辑器打开并编辑，不必再靠改后缀名绕过',
      ]),
      _ChangeSection('✨ 界面焕新', [
        '浏览页标签栏右侧的按钮改为弹出菜单：多标签时提供「关闭当前标签页」与「关闭所有标签页」两个选项（当前在上、所有在下），仅一个标签页时只显示「关闭当前标签页」；选择「关闭所有标签页」时不再二次确认，直接关闭全部标签页',
        '设置—导航栏设置中的「导航栏位置」选项改为与「自定义快捷方式」页面同款的下拉选择器，并在下方新增 5 个底部导航槽位入口；两处槽位共用同一份配置，改动实时同步',
        '顶栏最左侧的抽屉入口图标由三点改为三横线，采用与顶栏其他按钮一致的高亮色断线描边风格',
      ]),
      _ChangeSection('🐛 问题修复', [
        '修复 .m3u / .m3u8 / .pls 等播放列表与 .srt / .ass / .vtt / .lrc / .cue 等字幕歌词文件的 MIME 被误判成音频、点开只能进播放器、且「打开方式」里也选不到文本编辑器的问题：现在这类文件直接用内置文本编辑器打开，无需先把后缀改成 .txt（GitHub issue #43）',
        '修复上述文件在文件列表里显示音符图标与音频配色、还会被归入音频分类的问题：现在统一按文本文档显示（文档图标 + 扩展名角标 + 文本配色），不再对文本文件做音频封面提取',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'The delete confirmation dialog now lists the items to be deleted: each row shows a file-type icon and the file name, and the dialog height adapts to the item count — a single compact row for one file, a height-limited scrollable list for many; when more than 50 items are selected the remainder is summarised as "and N more"',
        'A new "Open with text editor" entry in the file action menu: any file that is not an image / audio / video or an archive can be opened and edited in the built-in text editor directly, no extension renaming needed',
      ]),
      _ChangeSection('✨ Interface', [
        'The button at the right of the browse page\'s tab bar now opens a menu: with multiple tabs it offers "Close current tab" and "Close all tabs" (current first, all second), and with a single tab it shows only "Close current tab"; choosing "Close all tabs" closes every tab immediately with no extra confirmation',
        'The "Nav bar position" option in Settings → Nav bar settings now uses the same dropdown picker as the custom shortcuts page, and five bottom-nav slot entries were added below it — both places share one configuration and update in sync',
        'The drawer button at the far left of the top bar changed from three dots to a hamburger icon, matching the other top-bar buttons\' highlighted outline style',
      ]),
      _ChangeSection('🐛 Fixes', [
        'Fixed playlists (.m3u / .m3u8 / .pls) and subtitle / lyric files (.srt / .ass / .vtt / .lrc / .cue) being misdetected as audio by their MIME type: they used to open in the audio player with no way to pick the text editor from "Open with". They now open in the built-in text editor directly, without renaming the extension to .txt first (GitHub issue #43)',
        'Fixed the same files showing a music-note icon with audio colours and being counted under the audio category in file lists: they are now displayed consistently as text documents (document icon + extension badge + text colour), and no audio cover art is extracted from these plain-text files',
      ]),
    ],
  );

  /// ── v3.6.5 ──────────────────────────────────────────────────────────
  static const _Changelog _v365 = _Changelog(
    version: 'v3.6.5',
    date: '2026-10-24',
    zh: [
      _ChangeSection('✨ 新功能', [
        '保险箱「密码配置」页的「自动加密」改名为「自动关联」，并拆分为两个独立开关：「自动关联本地加密文件」与「自动关联远程加密文件」（默认均关闭）。开启后浏览目录时就地判定，命中的加密目录自动登记进保险箱的「原地加密 / 远程加密」列表，无需手动逐个添加；目录里混有普通文件时也能正确识别',
        '设置页按作用域重组为「通用」「分类页」「浏览页设置」三个独立子页面，合并原有 7 个零散入口；「文件操作与查看器」与「应用抽屉按钮样式」两个设置页移除，APK 安装设置迁入通用设置',
        '底部导航新增第 5 个槽位：自定义快捷方式页的槽位配置扩至 5 行（槽 1–4 默认开启、第 5 槽默认关闭）；自定义入口选择页新增「关闭」（红色）与「恢复默认」（黄色）动作，关闭只是隐藏槽位、原配置仍保留；全部关闭时兜底保留第 1 槽；第 5 槽开启但未配置时默认进入工具箱',
        '「导航栏常驻其他页面」重新接线：在设置等子页面中点击底部导航，可经首页切换到对应标签页（内置与自定义槽位均可用）；同时恢复了失效的「隐藏导航栏标签」开关',
        '新增「多标签页适用范围」设置：可指定多标签页仅在单窗口、仅在双窗口分屏下启用，或两者都启用',
        '新增应用分身功能：支持通过 Shizuku / root 将已安装的应用克隆到分身用户（Android 多用户）；APK 长按菜单新增「克隆到分身」，分身可在分身管理页中新建、命名与删除',
      ]),
      _ChangeSection('✨ 界面焕新', [
        '导航栏不透明度默认值改为 100% 实底（未自定义过时）：不再回退主题的玻璃配方，底栏整层跳过模糊渲染，滚动更顺滑；已手动调整过不透明度的用户不受影响',
      ]),
      _ChangeSection('🐛 问题修复', [
        '修复清除应用数据后，在保险箱中重新设置相同的密码与加盐，浏览页能识别原地加密文件却无法解密、提示「未找到对应的加密挂载点」的问题：现在会自动重新登记到原地加密列表并正常解密',
        '修复原地加密文件可以剪切到本地目录、却无法剪切到远程目录（提示「Local file not found」）的问题：按「只搬运、不改变加密状态」的语义，把密文原样上传到远程目录',
        '修复远程目录中加密文件与普通文件混存时，「自动关联远程加密文件」不关联（需删光普通文件后才关联）的问题',
        '修复把普通文件复制进已关联的远程加密目录时，普通文件被自动加密的问题：粘贴不再自动加密（仅显式的「加密上传」菜单会加密），来自密文目录的文件仍按密文原样搬运、不做二次加密',
        '修复远程加密视图内复制 / 移动普通条目时名字被套上密文名、打开乱码的问题',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'In the vault\'s password settings, "Auto-encrypt" is renamed "Auto-associate" and split into two switches: "Auto-associate local encrypted files" and "Auto-associate remote encrypted files" (both off by default). When on, directories are judged on the spot while browsing and matching encrypted directories are registered in the vault\'s in-place / remote encryption lists automatically — no manual step needed; directories that mix plain files with ciphertext are recognised correctly too',
        'Settings pages are reorganised by scope into three standalone sub-pages — General, Category page and Browse settings — merging the previous seven scattered entries; the "File actions & viewers" and "App drawer button style" pages are removed, and APK install settings move into General settings',
        'The bottom navigation gained a 5th slot: the custom shortcuts page now offers five slot rows (slots 1–4 on by default, slot 5 off); the custom entry picker gained "Disable" (red) and "Restore default" (yellow) actions — disabling only hides a slot and keeps its configuration; if every slot is off, slot 1 is kept as a fallback; with slot 5 on but unconfigured it opens the toolbox by default',
        '"Keep the nav bar on other pages" is wired up again: tapping the bottom navigation inside settings and other sub-pages switches to the corresponding tab via the home page (built-in and custom slots alike); the broken "Hide nav bar labels" switch works again',
        'New "Multi-tab scope" setting: choose whether multi-tab mode applies to the single window only, the split-screen (dual window) only, or both',
        'New app cloning: clone installed apps to a secondary user via Shizuku / root (Android multi-user); the APK long-press menu gained "Clone to app clone", and clones can be created, renamed and removed in the clone manager page',
      ]),
      _ChangeSection('✨ Interface', [
        'The nav bar\'s default opacity is now 100% solid (when not customised): it no longer falls back to the theme\'s glass recipe, the whole bar skips blur rendering, and scrolling is smoother; users who adjusted the opacity manually are unaffected',
      ]),
      _ChangeSection('🐛 Fixes', [
        'Fixed in-place encrypted files being recognised but not decryptable after clearing app data and re-entering the same password and salt ("No matching encryption mount point found"): they are now re-registered automatically and decrypt normally',
        'Fixed in-place encrypted files that could be cut to a local folder but failed with "Local file not found" when cut to a remote folder: the ciphertext is now uploaded as-is, following the "transfer only, never change encryption state" rule',
        'Fixed "Auto-associate remote encrypted files" not triggering when a remote directory mixes encrypted and plain files (it used to require deleting all plain files first)',
        'Fixed plain files being auto-encrypted when copied into an already-associated remote encrypted directory: pasting no longer encrypts (only the explicit "Encrypt & upload" menu does), while files coming from ciphertext directories are still moved as raw ciphertext without double encryption',
        'Fixed copying or moving plain entries inside the remote encrypted view giving them ciphertext names, which made them unreadable when opened',
      ]),
    ],
  );

  /// ── v3.6.4 ──────────────────────────────────────────────────────────
  static const _Changelog _v364 = _Changelog(
    version: 'v3.6.4',
    date: '2026-10-24',
    zh: [
      _ChangeSection('✨ 新功能', [
        '歌词「全屏显示」重做：不再跳转到单独的全屏页面，而是直接在播放页内进入全屏沉浸态，背景与背景动画照常保留；全屏状态下按系统返回键即退出全屏，不会再直接退出播放页',
        '全屏状态下点击空白处可临时唤出操作界面（可交互），2 秒无操作后自动隐藏；这 2 秒内若操作了上一首、下一首、进度条等按钮，则再延后 1 秒才隐藏',
        '移除全屏显示右上角的三个按钮入口',
      ]),
      _ChangeSection('✨ 界面焕新', [
        '顶部栏的抽屉入口改为纵向排列的三点描边图标，与顶栏其它按钮风格统一',
        '单 / 双窗口切换按钮改用数字标识：单窗口显示「1」，双窗口显示「2」',
        '顶部栏移除「刷新仪表盘」按钮，改为在分类页下拉即可刷新仪表盘',
      ]),
      _ChangeSection('🐛 问题修复', [
        '修复受限目录（Android/data、Android/obb）中的文件无法复制、剪切到普通目录的问题：此前会提示需要 ROOT 或 Shizuku 授权，现在与浏览、删除一样，无需任何授权即可直接复制与剪切（支持目录、多选与同名冲突处理）',
        '修复全屏显示下按返回键会直接退出播放器页面的问题',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'Reworked the lyrics full-screen mode: it no longer opens a separate full-screen page but goes immersive right inside the player, keeping the background and its animation intact; in full screen, the system back key exits full screen instead of leaving the player',
        'While in full screen, tapping a blank area brings the controls back (fully interactive) and they hide again after 2 seconds of inactivity; if you use buttons such as previous/next or the progress bar during those 2 seconds, hiding is delayed by another second',
        'Removed the three buttons in the top-right corner of the full-screen view',
      ]),
      _ChangeSection('✨ Interface', [
        'The drawer button in the top bar is now a vertically arranged three-dot outline icon, matching the other top-bar buttons',
        'The single/dual-window toggle now uses numbers: "1" for single window, "2" for dual window',
        'Removed the "Refresh dashboard" button from the top bar — pull down on the category page to refresh the dashboard instead',
      ]),
      _ChangeSection('🐛 Fixes', [
        'Fixed files in restricted directories (Android/data, Android/obb) failing to copy or move to normal folders: it used to ask for ROOT or Shizuku, and now copying and cutting work with no authorization at all, just like browsing and deleting (folders, multi-selection and name conflicts included)',
        'Fixed the back key leaving the player page while in full-screen mode',
      ]),
    ],
  );

  /// ── v3.6.3 ──────────────────────────────────────────────────────────
  static const _Changelog _v363 = _Changelog(
    version: 'v3.6.3',
    date: '2026-10-22',
    zh: [
      _ChangeSection('✨ 新功能', [
        '「流星坠落」重做为真正的飘落：唱过的字脱离格位，缓慢自转、左右摆动着一路飘到屏幕底部，并随机堆叠在底部（原先只是在行内坠一小段就烧完）；暂停时整片飘落的字一起静止',
        '歌词设置页新增「歌词动画风格」入口，副标题直接显示当前风格；改完返回播放页立即生效，不必再回到播放页菜单里切换',
      ]),
      _ChangeSection('✨ 界面焕新', [
        '标签栏的加号合并了两类动作：点击弹出「新建标签页 / 复制标签页」两个选项，原先放在底部操作栏的「复制标签页」不再单独占位',
        '双窗口的「互换左右窗口」移到底部操作栏：不再以悬浮按钮压在两个窗口中缝上（也就不再遮住窗口顶部状态条），单窗口时完全不显示',
        '「显示文件夹和文件计数标题」改为默认开启',
      ]),
      _ChangeSection('🐛 问题修复', [
        '修复歌词最后一个字迟迟不结束的问题：末字唱完后仍保持高亮与放大、坠落流星的末字也要等下一句开口才开始飘。原因是每行的结束时间被当成了下一行的起点，中间那段句间静默被算进了末字的演唱时间；现在行尾的静默会被切掉，末字在自己唱完的那一刻就结束，逐字歌词（QRC / KRC / 增强 LRC）的最后一个字还会按本行节奏补一个自然尾巴',
        '修复逐字歌词下「坠落流星」的末字还没唱到就提前飘落的问题',
        '修复播放队列里混入远程音频的问题：明明在播本地音频，队列里却出现远程文件（点它也不响应）；现在队列只保留与当前曲目同源的条目，此前已存下的旧混合队列也会自动收敛',
        '修复压缩包内的删除、粘贴与解压失效，以及 GZ 格式解压失败的问题',
        '修复逐字歌词中连续重复的字（叠词）时间戳错乱的问题',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'Reworked "Meteor fall" into a real drift: once a character has been sung it leaves its slot, spins slowly and sways as it drifts all the way down to the bottom of the screen, then piles up there at random (it used to drop only a short way inside the line and burn out); everything freezes together when playback is paused',
        'Lyrics settings gained a "Lyrics animation style" entry that shows the current style as its subtitle; changes apply as soon as you return to the player, with no need to open the player menu again',
      ]),
      _ChangeSection('✨ Interface', [
        'The tab bar plus button now covers both actions: it opens a menu with "New tab" and "Duplicate tab", and "Duplicate tab" no longer takes a slot in the bottom action bar',
        '"Swap panes" in dual-window mode moved to the bottom action bar: it no longer floats over the seam between the two panes (so it stops covering the pane status band), and it is hidden entirely in single-window mode',
        '"Show folder and file count titles" is now enabled by default',
      ]),
      _ChangeSection('🐛 Fixes', [
        'Fixed the last character of a line never finishing: it stayed highlighted and enlarged, and with Meteor fall it only started falling when the next line began. The cause was that a line\'s end time is actually the start of the next line, so the silence between lines was counted as singing time for the last character; the trailing silence is now trimmed, the last character ends the moment it is sung, and for word-timestamped lyrics (QRC / KRC / enhanced LRC) the final character also gets a natural tail derived from the line\'s own rhythm',
        'Fixed the last character falling before it was actually sung with "Meteor fall" on word-timestamped lyrics',
        'Fixed remote audio leaking into the playback queue: remote files showed up even while a local track was playing (and tapping them did nothing); the queue now keeps only entries from the same source as the current track, and older mixed queues are cleaned up automatically',
        'Fixed delete, paste and extract failing inside archives, and GZ archives failing to extract',
        'Fixed garbled timestamps for immediately repeated characters in word-timestamped lyrics',
      ]),
    ],
  );

  /// ── v3.6.2 ──────────────────────────────────────────────────────────
  static const _Changelog _v362 = _Changelog(
    version: 'v3.6.2',
    date: '2026-10-21',
    zh: [
      _ChangeSection('✨ 新功能', [
        '压缩包内可以直接浏览和操作：点开压缩包即可看到里面的目录结构，并能直接删除、重命名、粘贴，或把条目解压到压缩包所在的上级目录；所有写操作都先重写一份临时副本再原子替换，中途失败不会损坏原来的压缩包',
        '收藏夹支持长按拖动排序：在同一分组内长按收藏项即可上下拖动，松手后顺序自动保存',
        '远程连接支持长按拖动排序：「网络」分类页与侧边抽屉里的已保存连接都能拖动调整顺序，两处排序保持同步',
        '新增「流星坠落」歌词风格，替换原「沉浸巨幕」：整句歌词先完整亮起，每唱完一个字就带着流星尾迹向下坠走，唱过的字在原位留一道淡痕，继续跟读不会断',
        '重做五种逐字歌词风格：重力坠落（砸落溅起光环与碎屑）、左右弹射（左右交替高速弹入带拖影）、立体旋入（字块带厚度绕竖轴旋入）、冲击爆字（两倍大猛缩到位并炸开冲击波）、波纹漂浮（逐字起伏带水面倒影）；「辉光扫过」改为「打字机」（逐字敲出、当前字右侧带闪动光标）',
        '混合模式改为单句舞台：每句歌词随机获得一种完整风格，任意连续十句互不重复，真正做到一句一时一面',
        '歌词动画风格改为下拉列表：点开是一次性展开的完整列表，选中后自动收起、只显示当前风格，不再占用整页高度',
        '桌面歌词颜色改为跟随歌词配色：当前播放的字用「当前播放色」，其余用「未播放色」半透明，不再固定跟随主题色',
      ]),
      _ChangeSection('✨ 界面焕新', [
        '双窗口模式新增「互换左右窗口」按钮：矩形、悬浮在左右两窗口正中，高度跟随窗口顶部状态条自动变高变矮，不再占用窗口宽度把左右窗口撑开',
        '顶栏的单/双窗口切换图标改为与其它按钮同一套断线描边风格：单窗是方框，双窗是方框中间加一道竖线',
      ]),
      _ChangeSection('🐛 问题修复', [
        '修复半屏与全屏歌词下拖动波形快进或快退后，当前歌词不会自动回到屏幕正中的问题；流星坠落等大字号逐字风格偏移最明显，现已统一修正，手动翻动歌词后立刻快进也能正常回中',
        '修复波形拖动被其它手势打断后进度条卡住、歌词不再跟随播放的问题',
        '音频播放列表标题「Playing Queue」改为支持全部 10 种界面语言',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'You can now browse inside archives and act on their contents: open a zip to see its folder structure, then delete, rename, paste, or extract entries into the folder that holds the archive; every write rebuilds a temporary copy first and swaps it in atomically, so a failure never damages the original archive',
        'Favorites can be reordered by long-pressing and dragging: drag items up or down within a group and the new order is saved automatically',
        'Saved remote connections can be reordered by long-pressing and dragging, both on the Network category page and in the side drawer, and the order stays in sync between the two',
        'Added the "Meteor fall" lyrics style in place of "Immersive screen": the whole line lights up first, then each character falls away with a meteor trail as soon as it has been sung, leaving a faint trace behind so the line stays readable',
        'Reworked five character-by-character lyrics styles: Gravity drop (characters slam down, splashing rings and debris), Side burst (characters shoot in from left and right with motion trails), Cube spin (character blocks with thickness rotate in around a vertical axis), Impact punch (characters shrink down from double size and blast a shockwave ring) and Wave float (characters bob with a mirrored reflection); "Glow sweep" became "Typewriter" (characters typed out with a blinking cursor)',
        'Mixed mode is now a single-line stage: each line randomly takes one complete style, and no style repeats across ten consecutive lines',
        'The lyrics animation style is now a dropdown: it opens as a single list, collapses right after you pick a style, and shows only the current one instead of taking up a whole page',
        'Desktop lyrics now follow the lyric color scheme: the current word uses the "current" color and the rest use the "unplayed" color at reduced opacity, instead of following the theme',
      ]),
      _ChangeSection('✨ Interface', [
        'Dual-window mode has a new "Swap panes" button: a rectangle floating in the middle above both panes, growing taller or shorter with the pane top status band, and it no longer takes width away from the panes',
        'The single/dual window toggle in the top bar now uses the same broken-line outline style as the other buttons: a square for single window and a square with a vertical divider for dual window',
      ]),
      _ChangeSection('🐛 Fixes', [
        'Fixed the current lyric not returning to the centre of the screen after seeking with the waveform in half-screen and full-screen modes; the offset was worst with the large-type motion styles such as Meteor fall, and seeking right after scrolling the lyrics by hand now recentres as well',
        'Fixed the progress bar seizing up and the lyrics no longer following playback when a waveform drag was interrupted by another gesture',
        'Localized the audio playback queue title ("Playing Queue") into all 10 UI languages',
      ]),
    ],
  );

  /// ── v3.6.1 ──────────────────────────────────────────────────────────
  static const _Changelog _v361 = _Changelog(
    version: 'v3.6.1',
    date: '2026-10-21',
    zh: [
      _ChangeSection('✨ 新功能', [
        '歌词动画风格扩充至 6 种：新增「文字 PV」（唱字逐字飞入、逐渐揭示整句）与「回声碎片」（空心字碎片漂移）两种唱字特效，只呈现当前播放的一句歌词',
        '新增「混合模式」并作为默认动画风格：它是一个独立风格但没有单一形态——每句歌词随机呈现五种内置风格（经典、辉光、巨幕、文字 PV、回声碎片）中的一种，逐句变化；也可以固定为任意单一风格',
        '歌词显示菜单改版：用分隔线区分「显示模式」（关闭 / 单行 / 半屏 / 全屏）与「动画风格」；选择动画风格不再强制跳转全屏，而是按当前显示模式即时应用，单行与半屏同样支持全部 6 种风格',
        '歌词显示默认改为半屏：进入播放页即在内联歌词区显示歌词，仍可在显示菜单里切换为关闭 / 单行 / 全屏',
        '播放页三点菜单新增「歌词设置」：桌面歌词开关、动画风格、歌词配色与整体偏移集中在一处管理',
        '新增歌词整体偏移：全屏歌词页顶栏与「歌词设置」均可进入，支持只应用于当前歌曲或全局生效；拖动滑杆实时预览、点击数值可手动输入，范围 ±30 秒、步进 0.1 秒，桌面歌词同步应用，设置自动持久化',
        '新增歌词配色自定义：未播放 / 当前播放 / 已播放三色可分别调整，默认经典搭配（纯白 / 亮黄绿 / 草绿），支持一键恢复默认',
        '底部导航栏新增不透明度调节：「自定义快捷方式」页与「设置 → 常规与行为 → 导航栏设置」双入口，数值双向同步，可恢复默认，默认观感与之前一致',
      ]),
      _ChangeSection('✨ 界面焕新', [
        '播放页的歌曲名、歌手、收藏与波形整体下移，与播放控制按钮均匀排列',
        '歌词变色区分歌词源类型：普通 LRC（无逐字时间戳）整句一次性变色，不再逐字乱跳；带逐字时间戳的 LRC 仍严格逐字变色，逐字弹放动画与唱字特效保持原样',
        '全屏歌词模式下点击空白处可呼出顶部菜单，2 秒无操作自动隐藏，重回沉浸模式',
        '全屏歌词顶栏的「在线搜索歌词」与「本地导入歌词」合并为单一入口，点击弹出菜单选择',
        '单行歌词显示时，文字 PV 与回声碎片特效可向上穿过封面卡片显示',
        '半屏歌词未匹配到歌词文件时，在「导入本地歌词」上方新增「搜索在线歌词」入口',
      ]),
      _ChangeSection('⚡ 性能优化', [
        '浏览页文件列表滚动期间冻结底部操作栏玻璃层的背景模糊，滚动结束自动恢复，大目录滑动更顺畅',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'Expanded the lyrics animation library to 6 styles: added "Text PV" (characters fly in one by one to gradually reveal the whole line) and "Echo Shards" (hollow character fragments drifting), both showing only the line currently being sung',
        'Added "Mixed" as the default animation style: a standalone style with no single shape - each line randomly renders as one of the five built-in styles (classic, glow, immersive, text PV, echo shards), changing line by line; any single style can still be pinned',
        'Reworked the lyrics display menu: a divider now separates the display modes (off / single line / half screen / full screen) from the animation styles; picking a style no longer forces full screen, it applies to the current display mode instead, and single-line and half-screen modes support all 6 styles too',
        'Lyrics now default to half-screen display: opening the player shows the inline lyrics area right away, and you can still switch to off / single line / full screen in the display menu',
        'Added a "Lyric settings" page to the player three-dot menu, gathering the desktop lyrics switch, animation styles, lyric colors and the overall offset in one place',
        'Added an overall lyric offset: available from the full-screen lyrics top bar and from "Lyric settings"; it can apply to the current song only or globally, the slider previews in real time and the displayed value can be tapped for manual input (±30 seconds in 0.1-second steps), desktop lyrics follow along, and the setting persists',
        'Added lyric color customization: the unplayed / current / played colors can be adjusted independently, with a classic default set (white / lime / light green) and one-tap restore',
        'Added navigation bar opacity control: available from both "Custom shortcuts" and "Settings → General & behavior → Navigation bar settings", the two stay in sync, it can be restored to default, and the default look is unchanged',
      ]),
      _ChangeSection('✨ Interface', [
        'Moved the song title, artist, favorite button and waveform down on the player page so they line up evenly with the playback controls',
        'Lyric coloring now follows the lyric source: plain LRC files (without word timestamps) fill the whole line at once instead of jumping character by character, while enhanced LRC with word timestamps still colors strictly word by word; the character pop animation and singing effects are unchanged',
        'In full-screen lyrics mode, tapping the blank area reveals the top menu, which auto-hides after 2 seconds of inactivity and returns to immersive mode',
        'Merged "Search lyrics online" and "Import local lyrics" in the full-screen lyrics top bar into a single button that opens a menu',
        'In single-line lyrics mode, the Text PV and Echo Shards effects can now travel up across the cover card',
        'When no lyrics file is matched in half-screen mode, a "Search lyrics online" entry now sits above "Import local lyrics"',
      ]),
      _ChangeSection('⚡ Performance', [
        'The browser file list now freezes the action bar glass blur while scrolling and restores it afterwards, making large folders scroll more smoothly',
      ]),
    ],
  );

  /// ── v3.6.0 ─────────────────────────────────────────────────────────
  static const _Changelog _v360 = _Changelog(
    version: 'v3.6.0',
    date: '2026-10-19',
    zh: [
      _ChangeSection('✨ 界面焕新', [
        '浏览页底部操作栏与导航栏真正拼成一体：左右留白一致、上下零间距、同一套底色，接缝只描一次边；操作栏随列表滚动折叠与展开时，导航栏顶角在方角与圆角之间平滑过渡',
        '浅色模式改为三档层次：顶栏、底部导航栏、浏览操作栏共用同一底色（主题色 12% 混白），页面底色再浅一档（4% 混白），栏位从页面里「浮」出来而不再糊成一片',
        '标签页栏的点击与切换改用与底部导航栏同一套弹簧动效：指示器在标签之间滑动，按下时轻微鼓包、被滑动速度横向拉长，不再生硬跳变',
        '长按标签页的关闭菜单改为从标签栏正下方弹出，并贴合被长按的那个标签；菜单内新增「双击可关闭当前标签页」提示，已支持全部 10 种界面语言',
        '双窗口模式下标签高亮分三档：焦点窗口保持主题色高亮，已显示在副窗口的标签降为中性灰底与淡描边，未参与双窗口的标签维持原样，一眼就能分清主次',
      ]),
      _ChangeSection('🐛 问题修复', [
        '修复加密图片打开后无法左右滑动的问题，覆盖原地加密、保险箱沙盒与远程加密三种入口：现在打开即可在整组加密图片之间连续翻页',
        '修复长按标签页没有反应、不弹出关闭按钮的问题：此前定位方式取到了错误的渲染对象，导致长按回调直接中断',
        '修复打开文档后会停留在上次的编辑模式：现在每次打开都从查看（只读）模式进入，需要编辑时主动切换；「自动换行 / 显示行号」改为独立的显示偏好，不再与编辑模式绑定',
        '修复重启后切到「记住上次打开文件夹」恢复出来的标签页是一片空白、必须手动下拉才出内容的问题：切换过去时会自动补一次目录加载',
        '修复副窗口的标签高亮反而比焦点窗口更抢眼的问题：副窗口不再使用主题色与加粗描边',
      ]),
      _ChangeSection('⚡ 性能优化', [
        '大幅优化软键盘弹出与收起的卡顿（文件越多越明显）：窗口不再随键盘逐帧改变尺寸，常驻页面在键盘动画期间完全不重排；解锁进入首页后先等键盘彻底收起，再开始扫描目录与加载媒体库；浏览页改为切入时才构建，解锁那一帧不再整页初始化',
        '优化全局搜索：输入新关键词会真正取消上一轮扫描、限制同时扫描的目录数量、结果分批刷新界面，大存储设备上输入时基本不再卡顿',
      ]),
    ],
    en: [
      _ChangeSection('✨ Interface', [
        'The browser action bar and the navigation bar are now genuinely joined into one piece: same side margins, zero gap, one shared background color, and a single hairline along the seam; when the action bar collapses or expands with scrolling, the navigation bar top corners ease between square and rounded',
        'Light mode now uses three background tiers: the top bar, the bottom navigation bar and the browser action bar share one color (12% primary over white), while pages sit one step lighter (4% primary over white), so the bars lift off the page instead of blending in',
        'Tab bar taps and switches now use the same spring as the bottom navigation bar: the indicator slides between tabs, bulges slightly while pressed and stretches with the swipe velocity instead of jumping',
        'Long-pressing a tab now drops the close menu from directly below the tab bar, aligned to the tab you pressed, and adds a "double-tap to close the current tab" hint localized into all 10 UI languages',
        'In dual-window mode tab highlights now have three levels: the focused window keeps the primary highlight, tabs already shown in the secondary window drop to a neutral fill with a faint border, and tabs outside both windows stay unchanged',
      ]),
      _ChangeSection('🐛 Bug Fixes', [
        'Fixed encrypted images not swiping left and right, across in-place encryption, vault sandbox and remote encryption: an opened image can now page through the whole encrypted set',
        'Fixed long-pressing a tab doing nothing and never showing the close button: the old code resolved the wrong render object, which aborted the long-press callback',
        'Fixed documents reopening in the last editing mode: every document now opens in view-only mode and must be unlocked to edit, while "word wrap / line numbers" became independent display preferences no longer tied to the mode',
        'Fixed tabs restored by "remember the last opened folder" showing a blank list after a restart until a manual pull-to-refresh: switching to such a tab now loads its directory automatically',
        'Fixed the secondary window highlight looking stronger than the focused one: the secondary window no longer uses the primary color or a heavier border',
      ]),
      _ChangeSection('⚡ Performance', [
        'Greatly reduced keyboard open and close jank, which was worse with more files: the window no longer resizes frame by frame with the keyboard and resident pages skip relayout entirely during the animation; after unlocking, directory scanning and media loading wait until the keyboard has fully retracted; the browser page is now built on first visit instead of on the unlock frame',
        'Improved global search: a new keyword now truly cancels the previous scan, the number of concurrently scanned directories is capped, and results refresh in batches, so typing stays smooth on devices with large storage',
      ]),
    ],
  );

  /// ── v3.5.9 ──────────────────────────────────────────────────────────
  static const _Changelog _v359 = _Changelog(
    version: 'v3.5.9',
    date: '2026-10-18',
    zh: [
      _ChangeSection('✨ 界面焕新', [
        '底部导航栏改为「液态玻璃」样式：选中项是一整块会在四个入口之间弹簧滑动的胶囊，按下时会轻微鼓包、被滑动速度横向拉长，图标随之放大；外层是半透明玻璃，带背景模糊、细描边与顶部高光',
        '底部导航栏支持左右拖动直接切换页面；任意入口长按都可以替换成自己常用的功能',
        '文件浏览页的底部操作栏与导航栏拼成一整块「底部控制台」：左右留白一致、上下零间距、同一套玻璃配色，只在最上沿受光一次；操作栏随列表滚动折叠与展开时，导航栏顶角在方角与圆角之间平滑过渡',
        '分类卡片、文件与文件夹条目、抽屉条目、传输卡片、标签页与面包屑按钮、顶栏图标都加入了同源的按压回弹：按下去略缩、松手弹回，点按更有手感',
        '修正底部导航栏在浏览页偏黑的问题：浏览页背景此前在深色模式下被强制压成纯黑，与分类 / 传输 / 设置页差一档，底部胶囊看起来像贴在一块更黑的底板上。现在全应用背景同色，开启「AMOLED 纯黑模式」时仍然保持纯黑',
      ]),
      _ChangeSection('🐛 问题修复', [
        '修复后台播放音乐时在列表里点另一首，播放器仍停留在上一首的问题：现在会立即切歌，并以新列表重建后台播放会话，通知栏的歌曲信息同步更新',
        '修复打开设置等不属于底部导航的页面后，导航栏里「文件」入口仍显示为选中、胶囊停留在原处的问题：不在四个入口对应的页面时，胶囊会淡出并整体隐藏',
      ]),
      _ChangeSection('⚙️ 默认值调整', [
        '「记住上次打开的文件夹」默认改为开启',
        '「导航栏常驻其他页面」默认改为关闭',
        '以上仅调整新安装的默认值，已手动改过设置的用户不受影响',
      ]),
    ],
    en: [
      _ChangeSection('✨ Interface', [
        'The bottom navigation bar now uses a "liquid glass" style: the selected item is a single capsule that springs between the four entries, bulges slightly while pressed, stretches horizontally with the swipe velocity, and scales its icon up; the whole bar is translucent glass with background blur, a hairline border and a top highlight',
        'The bottom navigation bar can be dragged left and right to switch pages, and any entry can be long-pressed to be replaced with your own shortcut',
        'On the file browser, the bottom action bar and the navigation bar are now joined into one "bottom console": same side margins, zero gap, one shared glass palette and a single highlight along the top edge; when the action bar collapses or expands with scrolling, the top corners of the navigation bar ease between square and rounded',
        'Category cards, file and folder rows, drawer entries, transfer cards, tab chips, breadcrumb buttons and top bar icons now share the same press feedback: a slight shrink while held and a spring back on release',
        'Fixed the bottom navigation bar looking darker on the file browser: the browser background used to be forced to pure black in dark mode, one step darker than the categories, transfers and settings pages, so the capsule looked like it sat on a darker plate. The background is now identical across the app, and still pure black with "AMOLED black mode" enabled',
      ]),
      _ChangeSection('🐛 Bug Fixes', [
        'Fixed tapping another song in the list while music was playing in the background leaving the player on the previous track: playback now switches immediately and rebuilds the background session with the new queue, keeping the notification in sync',
        'Fixed the "Files" entry still appearing selected (and the capsule staying in place) after opening a page outside the bottom navigation, such as Settings: the capsule now fades out and hides on such pages',
      ]),
      _ChangeSection('⚙️ Defaults', [
        '"Remember the last opened folder" now defaults to on',
        '"Keep the navigation bar on other pages" now defaults to off',
        'Only the defaults for fresh installs changed; existing preferences are untouched',
      ]),
    ],
  );

  /// ── v3.5.8 ──────────────────────────────────────────────────────────
  static const _Changelog _v358 = _Changelog(
    version: 'v3.5.8',
    date: '2026-10-16',
    zh: [
      _ChangeSection('✨ 新增功能', [
        '「自定义快捷方式」页新增「分类卡片样式」：分类页的卡片可在「极简」（只保留图标、名称与数量/说明，默认）与「边框」之间切换，用来按自己的喜好调整视觉密度',
        '「导航栏显示位置」改用与「每行显示」一致的下拉框样式，整个设置列表的控件风格统一',
      ]),
      _ChangeSection('🐛 问题修复', [
        '修复在其它应用的 Android/data、Android/obb 目录里删除文件或文件夹失败、提示「权限不足（errno = 13）」的问题',
        '修复受限目录里的条目被删空之后，列表误判为「需要授权」并弹出授权提示的问题',
        '修复把搜索范围选到 Android/data 时永远搜不到文件或文件夹（一直显示「未找到结果」）的问题',
        '修复受限目录内的复制、粘贴、重命名、移入回收站与从回收站还原在部分通道下失败或写入不完整的问题',
      ]),
      _ChangeSection('⚡ 性能优化', [
        '修复远程服务器（SFTP / SMB / FTP / WebDAV）进入目录偶发卡顿一两秒的问题：去掉了一次多余的列表排序、同一个文件夹的条目数改为只查询一次（此前重复请求会排队串行执行）、远程文件夹不再做无意义的本地扫描、WebDAV 不再把整份目录响应打进日志并补上了读取超时、SMB 回到前台时的连接体检不再强制重跑一遍共享枚举',
        '分类页左右留白收窄，卡片排列更舒展；上下间距与原来保持一致，一屏能显示的类别数量不变',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'New "Category card style" option under Custom shortcuts: the cards on the categories page can switch between "Minimal" (icon, name and count only - now the default) and "Border", so you can tune the visual density to taste',
        'The "Navigation bar position" option now uses the same dropdown style as "Items per row", unifying the controls across the settings list',
      ]),
      _ChangeSection('🐛 Bug Fixes', [
        'Fixed deleting files or folders inside another app\'s Android/data or Android/obb directory failing with a "permission denied (errno = 13)" error',
        'Fixed a restricted folder being wrongly reported as "permission required" once everything inside it had been deleted',
        'Fixed searching with the scope set to Android/data never finding any file or folder (it always showed "No results")',
        'Fixed copy, paste, rename, move-to-recycle-bin and restore-from-recycle-bin failing or writing incomplete data for items inside restricted directories on some of the fallback channels',
      ]),
      _ChangeSection('⚡ Performance', [
        'Fixed occasional one-to-two second stalls when opening folders on remote servers (SFTP / SMB / FTP / WebDAV): one redundant list sort was removed, a folder\'s item count is now queried only once (repeated requests used to queue up and run serially), remote folders no longer trigger a pointless local scan, WebDAV no longer dumps the whole directory response into the log and now has a read timeout, and the SMB health check on returning to the foreground no longer forces a full share enumeration',
        'The categories page now uses narrower side margins so the cards sit more comfortably; vertical spacing is unchanged, so the number of rows visible on one screen stays the same',
      ]),
    ],
  );

  /// ── v3.5.7 ──────────────────────────────────────────────────────────
  static const _Changelog _v357 = _Changelog(
    version: 'v3.5.7',
    date: '2026-10-14',
    zh: [
      _ChangeSection('✨ 新增功能', [
        '压缩新增「分卷压缩」与「逐文件压缩」：可把大目录压成 .001 / .002 … 分卷包，也可以让每个选中的文件 / 目录各自生成独立压缩包（此前这两个选项在主压缩路径下会静默失效）',
        '其他应用的 Android/data、Android/obb 目录支持直接浏览与读写（无需授权），包名目录下的文件数不再显示为 0',
      ]),
      _ChangeSection('🐛 问题修复', [
        '修复压缩 / 解压进度条长时间不动、看着像卡死的问题：压缩改为逐块进行并实时上报进度，进度环、百分比、速度与剩余时间全程连续推进（此前一个大文件从头到尾进度都停在 0 B / 0 B）',
        '修复压缩时设置了密码、解压时却不要求密码的问题：加密压缩包现在会先要求输入密码，密码错误会明确提示并可重新输入；此前无密码解压会「成功」产出 0 字节文件且没有任何提示，让人误以为压缩包损坏',
        '修复压缩 / 解压完成后必须点弹窗里的「确定（打开所在位置）」才会刷新列表的问题：完成后自动刷新所在目录，新生成的压缩包 / 解压出的文件立刻出现在列表里，不再需要手动下拉刷新',
        '修复打开大 PDF 文件（约 20MB 以上）被系统判定「无响应」而闪退的问题：大文件自动改用原生渲染引擎在后台分页解析，界面全程可操作',
        '修复重命名文件时偶发自动创建同名文件夹、文件被放进文件夹里的问题：名称包含路径分隔符等非法字符时会直接提示「名称不合法」；批量重命名的查找 / 替换同样受到保护',
        '修复从远程服务器（SMB / FTP / WebDAV 等）复制文件到手机时偶发自动创建同名文件夹的问题：目标位置已有同名文件夹时会明确提示并跳过，不会再静默把文件嵌进去',
        '新建文件 / 文件夹时名称包含路径分隔符等非法字符同样会被拒绝',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'Archiving gained "Split into volumes" and "One archive per file": a large folder can now be compressed into .001 / .002 ... volumes, and every selected file / folder can get its own archive (both options used to be silently ignored on the main compression path)',
        'The Android/data and Android/obb folders of other apps can now be browsed and edited directly (no permission required), and the item count under package folders no longer shows 0',
      ]),
      _ChangeSection('🐛 Bug Fixes', [
        'Fixed the compress / extract progress bar standing still for a long time and looking stuck: compression now runs block by block and reports progress continuously, so the ring, percentage, speed and remaining time keep moving (previously a single large file showed 0 B / 0 B from start to finish)',
        'Fixed archives created with a password not asking for it on extraction: encrypted archives now ask for the password first, and a wrong password is reported clearly with a retry - previously extracting without the password "succeeded" and produced 0-byte files with no message at all, which looked like a corrupted archive',
        'Fixed the file list only refreshing after tapping "Confirm (open location)" in the completion prompt: the folder is now refreshed automatically, so the new archive or the extracted files show up right away without a manual pull-to-refresh',
        'Fixed large PDF files (roughly 20 MB and up) being killed by the system as "not responding": files above the safe size now fall back to the native rendering engine, which parses pages in the background while the UI stays responsive',
        'Fixed renaming a file occasionally creating a folder with the same name and putting the file inside it: names containing path separators or other invalid characters are now rejected with an "invalid name" notice; the find / replace of batch rename is protected the same way',
        'Fixed copying files from a remote server (SMB / FTP / WebDAV, ...) to the phone occasionally creating a folder with the same name: when a folder with that name already exists at the destination, the copy is skipped with a clear notice instead of silently nesting the file inside',
        'Creating a new file / folder with a name that contains path separators or other invalid characters is rejected as well',
      ]),
    ],
  );

  /// ── v3.5.6 ──────────────────────────────────────────────────────────
  static const _Changelog _v356 = _Changelog(
    version: 'v3.5.6',
    date: '2026-10-13',
    zh: [
      _ChangeSection('🐛 问题修复', [
        '修复分类页的「幽灵条目」：音频、下载、文档、压缩包、安装包里会列出 0 字节、或实际已经不存在的文件 —— 点「打开所在位置」跳过去却找不到该文件，在列表里删掉后一刷新它又回来了。根因是分类列表有 5 条数据入口绕过了「文件是否真实存在 / 是否为 0 字节」的校验（系统媒体索引读出了大小却没拿它过滤、磁盘缓存恢复完全信任旧路径、与旧列表合并时把空条目原样保留），现在统一在后台一次性核对并剔除，删掉的条目也不会再从缓存被带回来',
        '修复分类卡片与快捷入口显示的数量多于列表实际条数（卡片上写着 12、点进去只有 8）的问题：数量的统计口径与列表统一为「过滤后的条数」',
        '修复浏览页把 RMVB 显示成「未知格式」（同一个文件在分类页却能正常识别播放）：补齐浏览页的视频后缀（WMV / 3GP / M4V / RMVB / RM / ASF / F4V）、音频后缀（AMR / MID / MIDI）与图片后缀（ICO / RAW），与分类页对齐',
      ]),
      _ChangeSection('🎨 界面与交互', [
        '设置—语言里的「自动（跟随系统）」改为跟随应用语言显示，此前在英文等界面下固定显示为中文',
        '压缩 / 解压、复制 / 粘贴等进度弹窗的文案不再带黄色下划线（此前每行文字下方都有一条黄线）',
        '进度弹窗的水平分隔线不再超出圆形进度环、也不再与进度环或「后台 / 取消」按钮重叠：分隔线宽度按圆环内缘重新对齐（圆周直径 300、内圈环内缘距圆边 17px，分隔线取 260px、两端各留 20px，贴住内缘但不压环）',
      ]),
    ],
    en: [
      _ChangeSection('🐛 Bug Fixes', [
        'Fixed the "ghost entries" in the category pages: Audio, Downloads, Documents, Archives and Packages used to list files that are 0 bytes or no longer exist on disk - tapping "Open containing folder" jumped to a folder that does not contain the file, and deleting such an entry brought it right back after a refresh. The category lists had five data paths that bypassed the "does the file really exist / is it 0 bytes" check (the system media index read the size but never filtered by it, the on-disk cache restore trusted the old paths as-is, and merging with the previous list kept the empty entries unchanged); they are now all verified once in the background and dropped, and deleted entries are no longer restored from the cache',
        'Fixed category cards and shortcut tiles showing a higher count than the list actually contains (the card said 12 while only 8 were listed): the count now uses the same filtered result as the list',
        'Fixed the file browser showing RMVB as "Unknown format" while the same file was recognised and played fine from the category pages: the browser now knows the video extensions (WMV / 3GP / M4V / RMVB / RM / ASF / F4V), audio extensions (AMR / MID / MIDI) and image extensions (ICO / RAW) that the categories already supported',
      ]),
      _ChangeSection('🎨 UI & Interaction', [
        'The "Automatic (follow system)" entry under Settings - Language now follows the app language; it used to stay in Chinese even on an English UI',
        'Text in the progress dialogs (compress / extract, copy / paste, ...) no longer carries a yellow underline under every line',
        'The horizontal dividers in the progress dialogs no longer stick out of the circular progress ring or overlap the ring and the "Background / Cancel" buttons: the divider width is re-aligned to the inner edge of the ring (the circle is 300 px across and the inner ring edge sits 17 px from the border, so the divider is 260 px with 20 px on each side - flush with the inner edge without covering the ring)',
      ]),
    ],
  );

  /// ── v3.5.5 ──────────────────────────────────────────────────────────
  static const _Changelog _v355 = _Changelog(
    version: 'v3.5.5',
    date: '2026-10-08',
    zh: [
      _ChangeSection('✨ 新增功能', [
        '文件属性新增「校验和」标签页：单个本地文件可即时计算 MD5 / SHA-1 / SHA-256（流式分块读取、显示进度），还能粘贴官方哈希自动比对（按长度识别算法，忽略大小写、空格与 - / : 分隔符），用来验证下载的大文件是否损坏或被篡改',
      ]),
      _ChangeSection('🎨 界面与交互', [
        '文件属性页由弹窗改为全屏页（左右满铺，关闭按钮在左上角）；校验和的长哈希各占一行，底部的粘贴比对框与结论始终可见 —— 此前 SHA-256 会被窄列挤断换行，还把比对框顶出屏幕、必须上滑才能用',
        '分类页长按文件进入的属性页与文件浏览页完全统一（此前分类页是另一套简化弹窗，缺 SHA-1 与粘贴比对）；并修复分类页里的远程媒体进属性页时大小显示为 0 的问题',
      ]),
      _ChangeSection('⚡ 性能优化', [
        '大目录移入回收站不再退化成整份拷贝：删除 1.2GB 的 Telegram 文件夹此前要等约一分钟 —— 受限目录（其它应用的 Android/data、Android/obb）改用原子 mv、普通目录在 rename 失败后先试 mv，都只改元数据；同时目录体积改为移动完成后后台补算，不再在删除前遍历整棵目录树（几万个小文件时这一步本身就要几十秒）',
        '打开图片更快：扫描同目录图片时不再逐个读取非图片文件（视频、压缩包等）的文件头，图片多、且同目录混有大量视频的文件夹改善尤其明显',
      ]),
      _ChangeSection('🐛 问题修复', [
        '修复从文件浏览页打开图片时「先空白等一两秒才显示、并且左右滑动切不了图」的问题：图片计数器一直显示「1 of 1」；从分类页 / 相册打开同一张图不受影响（论坛反馈）',
        '修复视频播放页每次进入都会把手机媒体音量顶回上次记忆值的问题：用户把音量调低或静音后再播放视频会被强制拉回原来的音量（默认为最大），并连带之后播放音频也变响（issue #41）',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'Added a "Checksum" tab to file properties: compute MD5 / SHA-1 / SHA-256 for a single local file on the spot (streamed in chunks, with progress), and paste an official hash to compare against it (the algorithm is detected from the hash length; case, spaces and - / : separators are ignored) to verify that a downloaded large file is intact and untampered',
      ]),
      _ChangeSection('🎨 UI & Interaction', [
        'File properties is now a full-screen page instead of a dialog (full width, with the close button at the top-left). In the Checksum tab each long hash value gets its own line and the paste-and-compare box at the bottom stays visible - previously SHA-256 was broken across a narrow column and pushed the compare box off screen, so it required scrolling',
        'The properties page opened by long-pressing a file in a category now matches the file browser exactly (the category used to show a separate simplified dialog without SHA-1 or hash comparison); also fixed the size showing as 0 for remote media opened from a category',
      ]),
      _ChangeSection('⚡ Performance', [
        'Moving a large folder to the recycle bin no longer degrades into a full copy: deleting a 1.2 GB Telegram folder used to take about a minute. Restricted folders (the Android/data and Android/obb of other apps) now use an atomic mv, and normal folders try mv before falling back to copy - both only touch metadata. The folder size is now computed in the background after the move instead of walking the whole tree before deleting (which alone costs tens of seconds on folders with tens of thousands of small files)',
        'Faster image opening: the folder scan no longer reads the file header of every non-image file (videos, archives, ...). The gain is largest in folders with many images mixed with lots of videos',
      ]),
      _ChangeSection('🐛 Bug Fixes', [
        'Fixed images opened from the file browser taking a second or two of blank screen and then refusing to swipe left / right, with the counter stuck on "1 of 1". The same image opened from a category or the gallery was unaffected (reported on the forum)',
        'Fixed the video player forcing the phone media volume back to the last remembered value on every launch: after the user lowered the volume or muted it, playing a video was pushed back up (to maximum by default) and audio playback became louder too (issue #41)',
      ]),
    ],
  );

  /// ── v3.5.4 ──────────────────────────────────────────────────────────
  static const _Changelog _v354 = _Changelog(
    version: 'v3.5.4',
    date: '2026-10-05',
    zh: [
      _ChangeSection('🎨 界面与交互', [
        '「打开方式」系统选择器（安装包、未知类型文件弹出的应用选择框）的标题改为跟随应用语言，此前固定显示中文',
        '压缩 / 解压的后台通知按钮「打开 / 取消」改为跟随应用语言',
        '补齐大量此前写死在代码里的界面文案多语言：音量、亮度、静音 / 取消静音、全屏 / 退出全屏、重命名失败、删除失败、重新加载、显示设置、查找、端口、固定标签页 / 关闭标签页等（新增 26 条文案 × 10 种语言）',
        '进度弹窗的文件计数器改用常规文字色，不再使用主题色高亮',
      ]),
      _ChangeSection('🐛 问题修复', [
        '修复压缩 / 解压、加密 / 解密进度弹窗偶发变成「浅灰蒙层 + 没有进度环 + 按钮全部点不动 + 只能重启应用」的问题：根因是总文件数为 0 时进度计数计算抛异常，整个弹窗被替换成了错误占位块',
        '修复云端备份卡在 100% 时「取消 / 后台 / 返回」全部无响应的问题：弹窗与页面分属不同导航栈，关闭动作弹错了对象；现在「取消」会真正中断同步并关闭弹窗',
        '修复云端备份到远程时内圈、外圈进度条都不滚动的问题',
        '修复加密 / 解密时外圈进度条不滚动的问题',
        '修复多处界面把占位符原样显示出来的问题（如「打开失败：{e}」「路径不存在: {path}」「已替换 {count} 处」）',
        '修复本地复制 / 剪切到远程时外圈整体进度条偶发回退闪烁、以及目录粘贴计数器错位（第一个文件显示成 2/N）的问题',
      ]),
    ],
    en: [
      _ChangeSection('🎨 UI & Interaction', [
        'The title of the system "Open with" chooser (shown for packages and unknown file types) now follows the app language; it used to be hardcoded in Chinese',
        'The background notification buttons for compression / extraction ("Open" / "Cancel") now follow the app language',
        'Localised a large set of UI strings that were hardcoded in code: Volume, Brightness, Mute / Unmute, Fullscreen / Exit fullscreen, Rename failed, Delete failed, Reload, Display settings, Find, Port, Pin tab / Close tab and more (26 new strings x 10 languages)',
        'The file counter in the progress dialogs now uses the regular text colour instead of the accent colour',
      ]),
      _ChangeSection('🐛 Bug Fixes', [
        'Fixed the compress / extract and encrypt / decrypt progress dialogs occasionally turning into a "grey overlay with no progress ring, unresponsive buttons, app restart required": when the total file count was 0 the counter calculation threw an exception and the whole dialog was replaced by an error placeholder',
        'Fixed cloud backup getting stuck at 100% with Cancel / Send to background / Back all unresponsive: the dialog and the page live on different navigator stacks, so the close action popped the wrong route; Cancel now really aborts the sync and closes the dialog',
        'Fixed both the inner and outer progress rings not moving when backing up to a remote server',
        'Fixed the outer progress ring not moving during encryption / decryption',
        'Fixed several places showing raw placeholders on screen (e.g. "Open failed: {e}", "Path not found: {path}", "Replaced {count} occurrence(s)")',
        'Fixed the outer overall progress ring occasionally flickering backwards, and a wrong file counter (the first file in a folder shown as 2/N) when copying / cutting from local to a remote server',
      ]),
    ],
  );

  /// ── v3.5.3 ──────────────────────────────────────────────────────────
  static const _Changelog _v353 = _Changelog(
    version: 'v3.5.3',
    date: '2026-10-05',
    zh: [
      _ChangeSection('✨ 新功能', [
        '多文件操作新增进度计数器：复制 / 剪切、压缩 / 解压、加密 / 解密、云备份同步现在会显示「3/10」形式的进度（当前第几个 / 共几个文件）；复制 / 剪切弹窗中位于文件总大小与剩余时间之间，单文件操作不显示',
      ]),
      _ChangeSection('🎨 界面与交互', [
        '四类进度弹窗（复制剪切 / 压缩解压 / 加密解密 / 云备份同步）统一为同一个圆环进度组件，外观与布局完全一致，后续调整只需改一处',
      ]),
      _ChangeSection('🐛 问题修复', [
        '安装包的「已安装」判定改为严格匹配：包名、版本号、架构三者必须全部一致才显示「已安装」。同一应用的不同架构分包（arm64-v8a / armeabi-v7a / x86_64）或不同版本不再被统统判为已安装，只有与设备上实际安装的那一个相符才会亮起',
        '修复分类页的安装包、文档、压缩包、下载等类别扫不到深层文件的问题（例如放在 ZenFile/Backups/Apps 里的安装包），现在会扫描到更深的子目录',
        '修复从图片 / 视频 / 音频等分类页打开查看器后按返回直接跳回分类页网格的问题：现在按层级逐层返回，在文件夹视图里也能正常退回文件列表',
        '修复底部导航栏同时高亮多个标签的问题：打开自定义槽位页面（最近页 / 分类快捷入口）后，内置标签的高亮会自动熄灭，任意时刻只有一个高亮',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'Multi-file operations now show a progress counter: copy / cut, compress / extract, encrypt / decrypt and cloud backup sync display progress in the form "3/10" (current file / total files). In the copy / cut dialog it sits between the total size and the estimated time; single-file operations do not show it',
      ]),
      _ChangeSection('🎨 UI & Interaction', [
        'The four progress dialogs (copy/cut, compress/extract, encrypt/decrypt, cloud backup sync) now share a single ring-progress component, so their appearance and layout are fully consistent and future tweaks only need one change',
      ]),
      _ChangeSection('🐛 Bug Fixes', [
        'The "Installed" check for packages now matches strictly: package name, version and CPU architecture must all match before a package shows as installed. The per-architecture builds of the same app (arm64-v8a / armeabi-v7a / x86_64) or a different version are no longer all marked as installed - only the one that actually matches the device lights up',
        'Fixed category pages (packages, documents, archives, downloads, etc.) not finding deeply nested files such as packages inside ZenFile/Backups/Apps; scanning now reaches deeper folders',
        'Fixed pressing Back after opening the media viewer from a category page (photos / videos / audio) jumping straight back to the category grid; navigation now goes back one level at a time and works correctly inside the folder view too',
        'Fixed the bottom navigation bar highlighting several tabs at once: after opening a custom slot page (Recent / Categories shortcut) the built-in tab highlight now turns off, so only one item is highlighted at any time',
      ]),
    ],
  );

  /// ── v3.5.2 ──────────────────────────────────────────────────────────
  static const _Changelog _v352 = _Changelog(
    version: 'v3.5.2',
    date: '2026-10-04',
    zh: [
      _ChangeSection('✨ 新功能', [
        '第三方 App 选文件时可直接使用 ZenFile 自己的文件浏览器：在 QQ / 微信等应用的「发送文件」「添加图片/视频/文件」里选择 ZenFile，打开的就是与文件浏览器一致的界面（列表 / 网格、缩略图、压缩包格式图标、选中态），选完自动回传，起始目录默认停在内部存储',
        '压缩包新增 .7z / .rar 支持：解压与内置浏览均可（纯 Dart 解码，无需额外组件），支持带密码（含中文密码）的压缩包',
        '文件浏览页与分类页的安装包（.apk / .xapk / .apks / .apkm / .aab）在图标下方显示「已安装 / 未安装」，无需逐个点开查看',
      ]),
      _ChangeSection('🎨 界面与交互', [
        'ZenFile 自己的文件选择器界面与文件浏览器完全一致（复用同一套列表 / 网格条目、缩略图、文件类型图标与选中高亮），并新增列表 / 网格视图切换',
        '系统文件选择器的抽屉里，ZenFile 重新以「ZenFile」应用条目与「ZenFile Storage」根并存出现；根条目提示改为引导语，降低误点',
      ]),
      _ChangeSection('🐛 问题修复', [
        '修复从 QQ 等第三方 App 调起 ZenFile 选文件时页面停在「文件夹为空」：起始目录现在按 指定目录 → 根目录 → 内部存储 依次回退，不再出现空白页（论坛反馈）',
        '修复 ZenFile 在后台未关闭时被调起选文件却停在普通首页、无法选文件的问题（缓存引擎下回到前台会自动补查状态）',
        '修复「打开文档」场景下 ZenFile 不出现在候选列表的问题（OPEN_DOCUMENT 过滤器缺少 CATEGORY_OPENABLE）',
        '修复 ZenFile 已在后台时再次被第三方调起时不刷新选文件界面（新增 onNewIntent 处理）',
        '修复 SMB 远程目录加载失败后路径错位（面包屑停在目标共享、内容却仍是上一层）且没有提示：现在失败即回滚并弹出真实错误（论坛反馈）',
        '修复 SMB 共享列表少显示共享的问题：不再静默以匿名（guest）身份登录，未勾选「匿名登录」时必须填写用户名（论坛反馈）',
        '修复远程媒体缩略图不全与播放卡顿：修复带宽令牌桶死循环导致的队列卡死，视频头部探测加宽（2MB → 8MB）、完整下载兜底放宽（100MB → 300MB），播放期间暂停缩略图下载以让出带宽（论坛反馈）',
        '修复中文密码解压 ZIP 失败：密码候选改用 CRC32 校验判定，不再被错误的第一个候选误判命中',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'Third-party apps can now use ZenFile\'s own file browser when picking files: choose ZenFile in "Send file" / "Add photo, video or file" in QQ, WeChat and others and you get the full file-browser UI (list / grid, thumbnails, archive-format icons, selection state) with results returned automatically, starting in internal storage by default',
        'Archive support for .7z / .rar: both extraction and in-app browsing work (pure-Dart decoders, no extra components), including password-protected archives (Chinese passwords supported)',
        'Installation packages (.apk / .xapk / .apks / .apkm / .aab) in the file browser and category pages now show an "Installed / Not installed" badge under the icon, no need to open each one',
      ]),
      _ChangeSection('🎨 UI & Interaction', [
        'ZenFile\'s own file picker now looks exactly like the file browser (same list / grid entries, thumbnails, file-type icons and selection highlight) and gains a list / grid view toggle',
        'In the system file-picker drawer, ZenFile once again appears as both a "ZenFile" app entry and a "ZenFile Storage" root; the root entry hint is now a guidance line to reduce mistaps',
      ]),
      _ChangeSection('🐛 Bug Fixes', [
        'Fixed the picker showing an empty folder when launched from QQ and other third-party apps: the start directory now falls back through requested path, root path and internal storage, so no more blank pages (forum feedback)',
        'Fixed the picker landing on the normal home screen (with no way to pick a file) when ZenFile was still alive in the background (state is now re-checked on resume with the cached engine)',
        'Fixed ZenFile not appearing as a candidate in the "Open document" flow (the OPEN_DOCUMENT filter was missing CATEGORY_OPENABLE)',
        'Fixed the picker UI not refreshing when ZenFile was already in the background and got launched again (added onNewIntent handling)',
        'Fixed SMB remote directories going out of sync after a failed load (breadcrumb at the target share while the list still showed the parent) with no error shown: failures now roll back the path and surface the real error (forum feedback)',
        'Fixed some SMB shares missing from the share list: ZenFile no longer logs in silently as anonymous (guest); a username is now required unless "Anonymous login" is checked (forum feedback)',
        'Fixed incomplete remote video thumbnails and playback stutter: a token-bucket deadlock that stalled the thumbnail queue, a wider video header probe (2MB to 8MB), a higher full-download fallback cap (100MB to 300MB), and thumbnails are paused during playback to free up bandwidth (forum feedback)',
        'Fixed ZIP archives with a Chinese password failing to extract: password candidates are now validated by CRC32 instead of wrongly accepting the first candidate',
      ]),
    ],
  );

  static const _Changelog _v351 = _Changelog(
    version: 'v3.5.1',
    date: '2026-10-03',
    zh: [
      _ChangeSection('✨ 新功能', [
        '全局备份新增「敏感信息加密」：远程服务器密码、保险箱密码与哈希、网盘令牌等敏感项可整体加密进备份文件。备份时设置口令，恢复时输入对口令即自动还原，无需逐项重配；口令留空则保持仅备份非敏感设置（论坛反馈）',
      ]),
      _ChangeSection('🐛 问题修复', [
        '修复 SMB 连接切后台较久后彻底冻结：前两轮修复未覆盖「客户端缓存的树连接已关闭」形态，现已在取出缓存时校验连接状态并自动重建，回前台不再冻结（论坛反馈）',
        '修复 SMB 断连后 Dart 侧会话失效判定漏匹配（原生异常的关键文案未回传）导致远程页面卡死、只能重启应用的问题',
        '修复保险箱「自动加密」在相机重建同名明文目录场景下 pending 监听永不转正、以及目录名解密冲突（同名明文目录已存在）卡死无法收敛的问题',
        '修复自动加密前台服务对带 IN_ISDIR 标志的目录级 inotify 事件做精确等值比较失配，导致同名目录重建后不再被监听、新增文件不被自动加密',
      ]),
      _ChangeSection('🛠️ 安全与维护', [
        '关闭发布版本的调试日志输出（SMB/WebDAV 取证日志、自动加密日志），不再在用户设备上落盘',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'Settings backup now supports "sensitive-data encryption": remote-server passwords, vault passwords/hashes and cloud-drive tokens are encrypted into the backup as a block. Set a passphrase when backing up; restoring with the matching passphrase brings everything back automatically - no more re-entering credentials one by one. Leaving the passphrase empty keeps the previous behavior of backing up only non-sensitive settings (forum feedback)',
      ]),
      _ChangeSection('🐛 Bug Fixes', [
        'Fixed SMB connections freezing hard after staying in the background for a while: a form not covered by the previous two fixes ("the cached tree connection was closed on the client side") is now detected by checking the connection state when the cache is fetched and rebuilt automatically, so returning to the app no longer freezes (forum feedback)',
        'Fixed SMB drops going undetected on the Dart side (the key exception text in the cause chain was not forwarded) which left the remote page stuck until the app was restarted',
        'Fixed the vault "auto-encrypt" getting stuck when the camera recreated a plain-text folder with the same name (pending watch never promoted) and when decrypting a directory name clashed with an existing plain-text folder (conflict never converged)',
        'Fixed the auto-encrypt foreground service doing an exact match on directory-level inotify events carrying the IN_ISDIR flag, so a recreated same-name folder stopped being watched and new files were no longer auto-encrypted',
      ]),
      _ChangeSection('🛠️ Security & Maintenance', [
        'Debug logging (SMB/WebDAV forensic logs, auto-encrypt logs) is turned off in release builds and no longer writes to the device',
      ]),
    ],
  );

  static const _Changelog _v350 = _Changelog(
    version: 'v3.5.0',
    date: '2026-10-03',
    zh: [
      _ChangeSection('✨ 新功能', [
        '保险箱新增「自动加密新增文件」：开启后，原地加密目录（如相机目录）里新出现的照片和视频会被自动加密，无需再手动点「加密新增文件」；即使相机重建了同名明文目录，也会自动并入已加密目录并实时刷新浏览页（论坛反馈）',
        '空间分析页新增「垃圾清理」：一键统计并清理应用缓存、旧版缓存目录与临时文件（24 小时内的更新安装包会自动保留，避免安装器读不到）',
        '文件与分类页的三点菜单新增「置顶 / 取消置顶」',
        '安全分享扩展到 ZIP 压缩包与 PDF 文档：同样先剥离元数据再分享临时副本',
        'Web 分享新增可选访问口令；启用公网隧道时强制鉴权，未设口令会自动生成 8 位口令并弹窗展示',
        'FTP 服务器新增用户名/密码认证模式（也可切回匿名）；SFTP 首次连接记录服务器主机密钥指纹，之后指纹不匹配即拒绝连接，防止中间人攻击',
      ]),
      _ChangeSection('🎨 界面与交互', [
        '加密目录与重建的同名明文目录并存时，两个条目都能正确进入：点加密条目看到已加密内容，点明文条目看到新文件，不再互相遮住',
        '加密冲突期间（同名目录并存时）浏览页面包屑改显解密后的明文名，点击仍导航到真实位置',
        '保险箱配置页的四个密钥空间参数（目录名/文件名加密方式等）创建后锁定并显示提示条，防止误改导致已有密文无法解回',
        '分类页「空间」卡片小字改为「清理」，与新增的垃圾清理功能呼应；加密/解密操作图标统一为 Broken 风格',
      ]),
      _ChangeSection('🐛 问题修复', [
        '修复 SMB 连接切后台或切页后回来「目录失效、必须关掉重进」：会话假死现在能被可靠识别，回前台或下次操作时自动重建连接，全程无感（论坛反馈）',
        '修复保险箱「原地加密」列表把普通文件夹误显示为密文目录（某些配置下判据恒真所致）',
        '修复「加密新增文件」合并完成后浏览页不自动刷新、需要手动下拉的问题',
        '修复在 FTP 服务器设置里只改用户名不改密码可能把认证配置改坏的问题',
      ]),
      _ChangeSection('🛠️ 安全与维护', [
        '远程连接密码、SSH 密钥口令、网盘令牌迁入系统安全存储：旧数据自动迁移，新写入不再含明文凭据',
        '应用解锁 PIN 哈希从单轮 SHA-256 升级为 scrypt：存量记录首次验证通过时透明升级，无需重设',
        '关闭 Android 云备份导出应用数据；设置备份文件不再包含 PIN 哈希、FTP 密码、分享口令、加密主密码等敏感项',
        '封堵 Web 分享与 FTP 服务器的路径逃逸（../ 绕过）及 FTP 主动模式端口反弹；FTPS 证书默认严格校验',
        '远程图片缩略图解码移入后台线程，10~30MB 大图不再卡住界面；缩略图缓存改为上限管理（400 条 / 64MB），不再无限增长',
        '加密文件覆盖写入改为块级读-改-写，大文件局部改写明显提速；应用字体本地打包，首次启动不再联网拉取',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'The vault now offers "Auto-encrypt new files": once enabled, photos and videos appearing in an in-place encrypted directory (such as the camera folder) are encrypted automatically - no more tapping "Encrypt new files" by hand. Even if the camera recreates a plain-text folder with the same name, it is merged into the encrypted directory and the browser refreshes on its own (forum feedback)',
        'Storage analysis gains "Junk cleanup": scan and clean app caches, legacy cache directories and temp files in one tap (update packages younger than 24 hours are kept so the installer can still read them)',
        '"Pin / Unpin" added to the three-dot menus of file and category pages',
        'Secure share now covers ZIP archives and PDF documents: metadata is stripped before a temporary copy is shared',
        'Web sharing gains an optional access password; when a public tunnel is active, authentication is enforced and an 8-character password is generated automatically if none was set',
        'The FTP server now supports username/password authentication (anonymous mode remains available); SFTP records the server host key fingerprint on first connection (TOFU) and rejects mismatches afterwards, preventing man-in-the-middle attacks',
      ]),
      _ChangeSection('🎨 UI & Interaction', [
        'When an encrypted directory and a recreated plain-text directory with the same name coexist, both entries now work: the encrypted one shows encrypted content, the plain one shows new files - they no longer hide each other',
        'While such a conflict exists, breadcrumbs in the local browser show the decrypted plain name while still navigating to the real location',
        'The four key-space parameters of a vault profile (directory/file name encryption, etc.) are locked after creation with an amber notice, preventing accidental changes that would make existing ciphertext undecryptable',
        'The "Storage" card caption on the Categories page now reads "Clean" to match the new junk cleanup; encrypt/decrypt icons unified to the Broken style',
      ]),
      _ChangeSection('🐛 Bug Fixes', [
        'Fixed SMB sessions dying silently after switching away from the app ("directory no longer valid, must reopen"): the dead session is now detected reliably and rebuilt transparently when you return or on the next operation (forum feedback)',
        'Fixed the vault in-place encryption list treating ordinary folders as encrypted directories under certain configurations',
        'Fixed the browser not refreshing automatically after "Encrypt new files" finished merging a directory',
        'Fixed the FTP server settings allowing the password to be wiped when only the username was changed',
      ]),
      _ChangeSection('🛠️ Security & Maintenance', [
        'Remote connection passwords, SSH key passphrases and cloud-drive tokens moved into the system secure storage: legacy data migrates automatically and new writes never contain plain credentials',
        'The unlock PIN hash was upgraded from single-round SHA-256 to scrypt: existing records upgrade transparently on the first successful verification, no re-setup needed',
        'Android cloud backup of app data is now disabled; settings backup files no longer contain the PIN hash, FTP password, share password, vault master password or other sensitive items',
        'Path traversal (../ escape) in Web sharing and the FTP server is blocked, as is FTP active-mode port bounce; FTPS certificate verification is strict by default',
        'Remote image thumbnails are decoded on a background thread - 10~30 MB images no longer freeze the UI; the thumbnail cache is now LRU-capped (400 entries / 64 MB) instead of growing forever',
        'Encrypted-file overwrite switched to block-level read-modify-write, visibly speeding up partial rewrites of large files; fonts are bundled locally so the first launch no longer fetches them online',
      ]),
    ],
  );

  /// ── 当前版本：v3.4.1 ────────────────────────────────────────────────
  static const _Changelog _v341 = _Changelog(
    version: 'v3.4.1',
    date: '2026-10-01',
    zh: [
      _ChangeSection('✨ 新功能', [
        '分享图片时可以选择「安全分享」：先去掉 EXIF 等元数据，再分享一份临时副本，原图完全不受影响',
        '「版本更新」页新增「启动时弹窗提醒」开关：关掉后启动时不再检测更新（连网络请求都不会发），随时能在同一张卡片里开回来',
        '启动时的「发现新版本」弹窗新增「不再提醒」按钮：点一下等同于关掉上面那个开关，两处状态永远同步',
      ]),
      _ChangeSection('🎨 界面与交互', [
        '「版本更新」页 GitHub 检测卡片的标题图标换成更贴切的「系统更新」图标（旧图标与右侧「重试」的刷新图标撞脸，容易被误认成刷新按钮）',
        '启动弹窗的「忽略」改为**只忽略本次**：下次启动遇到同一个版本仍会提醒，不再被一次性永久静音；想彻底安静请点「不再提醒」',
        '底部 4-tab 的「连接」槽位默认图标由「快传」改为「连接」，与分类页的连接入口保持一致',
      ]),
      _ChangeSection('🐛 问题修复', [
        '修复文件夹「属性」里的「创建时间」整行消失（issue #39 回归）：改为读取文件系统真实的创建时间，取不到时继续隐藏该行，不再拿「修改时间」冒充',
        '修复自动下载的更新安装包在应用私有缓存里无限堆积：改为统一管理，每次启动清理超过 24 小时的旧包，下载失败或被取消留下的半成品立刻删除（正在安装的那个不动，否则安装器会读不到文件）',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'Images can now be shared with "Secure share": a temporary copy with EXIF metadata stripped out is shared, leaving the original file untouched',
        'The Update page has a new "Prompt on startup" switch: turn it off and the app no longer checks for updates on launch (it does not even make a network request); flip it back on any time from the same card',
        'The startup "New version available" dialog has a new "Do not remind again" button: tapping it is the same as turning that switch off, so the two always stay in sync',
      ]),
      _ChangeSection('🎨 UI & Interaction', [
        'The title icon of the GitHub check card on the Update page is now a proper system-update icon (the old one clashed with the "Retry" refresh icon next to it and read as a refresh button)',
        '"Ignore" in the startup dialog now ignores that one prompt only: the next launch shows it again for the same version instead of silencing it forever; use "Do not remind again" to go fully quiet',
        'The default icon of the "Connection" slot in the 4-tab bar changed from "Quick transfer" to "Connection", matching the Connection entry on the Categories page',
      ]),
      _ChangeSection('🐛 Bug Fixes', [
        'Fixed the folder "Creation Time" row disappearing entirely in Properties (issue #39 regression): the real filesystem creation time is now read, and the row stays hidden when it is unavailable instead of falling back to "Modified"',
        'Fixed downloaded update packages piling up forever in the app private cache: they are managed centrally now - packages older than 24 hours are cleaned on every launch, and half-written files from failed or cancelled downloads are deleted immediately (the package being installed is left alone, otherwise the installer cannot read it)',
      ]),
    ],
  );

  /// ── 上一版：v3.4.0 ─────────────────────────────────────────────────
  static const _Changelog _v340 = _Changelog(
    version: 'v3.4.0',
    date: '2026-09-30',
    zh: [
      _ChangeSection('✨ 新功能', [
        '文件 / 文件夹「属性」对话框新增「创建时间」一行（类似 MiXplorer）：取自 MediaStore 加入时间（DATE_ADDED），与「修改时间」来源不同、绝大多数文件天然不相等；分类页属性页也已补齐这一行',
        '多任务剪贴板（issue #36）：复制 / 剪切现在累计为多个任务，面板用分割线区分，每个任务可单独粘贴 / 删除；远程（FTP / SMB / WebDAV）任务一并纳入，最多保留 20 个',
        '文件属性新增「计算哈希值」按钮：点击后才流式计算 MD5 / SHA-256（非打开属性即算），本地文件可用，大文件也只占少量内存',
        '分类页属性对话框对文件夹显示「包含 N 子文件夹 / M 文件」（与浏览页一致），并统计其总大小',
        '底部 4-tab 可常驻其他页面（默认开启）：从抽屉、分类、「最近」等入口进入的页面同样保留底部导航栏，随时切换标签；进入视频播放 / 图片查看的沉浸态时自动收起，唤出控制条或操作按钮时恢复（设置 → 常规与行为 → 导航栏中可关闭）',
        '时间与日期格式可自定义（issue #38）：日期支持 DD/MM/YYYY、MM/DD/YYYY、YYYY-MM-DD 三种格式，时间支持 12 / 24 小时制，选择后整个应用统一生效',
        '「显示三点操作按钮」设置方式优化：打开开关即弹出模式选择（全部显示 / 仅单窗口 / 仅双窗口），选完自动收起，不再内联展开占位',
      ]),
      _ChangeSection('🎨 界面与交互', [
        '分类页（视频、音频、图片、文档、下载、截图、压缩包、安装包）的多选操作栏，与浏览页、「最近」页改用同一套按钮组件',
        '开启「隐藏操作栏文字标签」后，上述所有分类页的多选操作栏现在都会同步隐藏文字、只显示图标，与浏览页 /「最近」页习惯一致',
        '「更多」操作（分享、详情、收藏等）在隐藏文字标签时同样只显示图标，不再露出文字',
        '剪贴板面板底部改为「清除（窄）+ 粘贴全部（右侧）」，粘贴全部按每任务勾选状态决定保留 / 清除；面板顶部标题已移除，更紧凑',
        '设置页「时间与日期格式」与「在列表中隐藏时间和日期」合并为「时间与日期显示」单一条目，点开弹出合并面板（日期 / 时间格式选择 + 隐藏开关）',
        '远程添加向导的协议卡片改为单行卡片（图标 + 标题 + 描述 + 右箭头），纵向排列、点选区域更大，整体风格统一',
        '分类页多选时，操作栏改为覆盖并收起底部导航栏，不再叠在它上方',
      ]),
      _ChangeSection('🛠️ 维护优化', [
        '将操作栏按钮渲染逻辑抽离为共用的 ActionBarButton 组件，浏览页与分类页共享同一份隐藏文字 / 配色 / 尺寸规则，后续只改一处',
        '剪贴板面板每个任务拥有独立的「清除」与「粘贴后保留」勾选，粘贴后默认自动清除该任务（复制不勾选则清除、剪切始终清除）',
        '远程添加向导的协议选项改为复用同一套卡片组件，后续调整只需改一处',
      ]),
      _ChangeSection('🐛 问题修复', [
        '修复「隐藏操作栏文字标签」设置对分类页（除「最近」外）不生效的问题',
        '修复新增的 4 个备用图标（蓝白 / 渐变蓝 / 深蓝鎏金 / 暮色）在设置中切换不生效的问题',
        '修复时间 / 日期格式选择弹窗点不中：选中状态被反复重置，选项永远停在默认值',
        '修复「时间与日期格式」「显示三点操作按钮」的开关点不动，只能整行点击弹窗',
        '修复远程连接（SMB 等）切到别的页面再回来就连不上、必须重启应用：重连判定补齐 socket 超时类错误，返回目录时自动重建连接',
        '修复远程文件列表的日期不跟随「时间与日期格式」设置',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'The file / folder "Properties" dialog now shows a "Creation Time" row (like MiXplorer): sourced from MediaStore DATE_ADDED, a different clock from "Modified" so they differ for most files; the category-page properties dialog now shows this row too',
        'Multi-task clipboard (issue #36): copy / cut now accumulate into separate tasks, divided by dividers in the panel, each pannable and deletable on its own; remote (FTP / SMB / WebDAV) tasks are included too, up to 20 kept',
        'The file "Properties" dialog now has a "Calculate Hash" button: MD5 / SHA-256 are computed on demand (streaming, not at open) for local files, using little memory even for large files',
        'The category-page properties dialog now shows "N subfolder(s) / M file(s)" for folders (matching the Browse page) and their total size',
        'The bottom 4-tab bar can now stay visible on other pages (on by default): pages opened from the drawer, categories or Recent keep the bottom navigation so tabs are always reachable; it slides away when you enter immersive video playback or image viewing, and returns when the controls are shown (can be turned off in Settings -> General & Behavior -> Navigation bar)',
        'Customizable date & time format (issue #38): pick DD/MM/YYYY, MM/DD/YYYY or YYYY-MM-DD, and 12- or 24-hour time; the choice applies across the whole app',
        '"Show the three-dot action button" is easier to set up now: turning the switch on pops up the mode picker (Always / Single pane only / Dual pane only) and closes itself once chosen',
      ]),
      _ChangeSection('🎨 UI & Interaction', [
        'The multi-select action bar of category pages (Video, Audio, Image, Document, Downloads, Screenshots, Archives, APK) now shares the same button widget as the Browse and Recent pages',
        'With "Hide action bar text labels" on, those category pages now also hide the text and show icons only, matching the Browse and Recent pages',
        'The "More" overflow (Share, Details, Favorite, etc.) also shows icon only when labels are hidden',
        'Clipboard panel bottom is now "Clear (narrow) + Paste All (right)"; Paste All respects each task keep-after-paste choice; the top title was removed for a more compact panel',
        'In Settings, "Date & Time Format" and "Hide time and date in list" are merged into a single "Date & Time Display" item that opens a combined sheet (date / time format pickers + hide toggle)',
        'Protocol cards in the Add Remote wizard are now single-row cards (icon + title + description + arrow), stacked vertically with a bigger tap area and a consistent look',
        'In category pages, the multi-select action bar now covers and hides the bottom navigation bar instead of stacking above it',
      ]),
      _ChangeSection('🛠️ Maintenance', [
        'Extracted the action bar button into a shared ActionBarButton widget so the Browse and Category pages use one source of truth for label-hiding, color and sizing',
        'In the clipboard panel each task has its own "Clear" and "Keep after paste" toggle; after pasting a task is cleared by default (copy without the toggle is cleared, cut is always cleared)',
        'Protocol options in the Add Remote wizard now reuse one shared card widget, so future changes are made in a single place',
      ]),
      _ChangeSection('🐛 Bug Fixes', [
        'Fixed "Hide action bar text labels" having no effect on category pages (except Recent)',
        'Fixed the 4 newly added alternative icons (Blue-White / Gradient-Blue / Blue-Gold / Sunset) not taking effect when selected in Settings',
        'Fixed the date / time format picker not being selectable: the selection was reset on every rebuild and always fell back to the default',
        'Fixed the "Date & Time Format" and "Show three-dot action button" switches not being tappable - only tapping the whole row worked',
        'Fixed remote connections (SMB etc.) becoming unreachable after switching pages until the app was restarted: the reconnect check now recognizes socket-timeout errors and rebuilds the connection automatically',
        'Fixed remote file lists not following the "Date & Time Format" setting',
      ]),
    ],
  );

  /// ── 上一版：v3.3.0 ─────────────────────────────────────────────────
  static const _Changelog _v330 = _Changelog(
    version: 'v3.3.0',
    date: '2026-09-28',
    zh: [
      _ChangeSection('✨ 新功能', [
        '剪贴板粘贴后可选「保留剪贴板」或「自动清空」，并记住上次的选择',
        '双窗口剪切新增「剪切到另一窗口」与「剪切到剪贴板」',
        '新建文件夹后自动进入该文件夹（设置内可关闭）',
        '存储空间 / 应用管理的扫描结果本地缓存，重开页面秒出，下拉刷新才重新统计',
        '「版本更新」页可查看并一键复制更新日志；启动时发现新版本会弹窗提醒，可忽略该版本',
      ]),
      _ChangeSection('🎨 界面与交互', [
        '底部导航「传输」改名为「连接」，「网络」改名为「远程」，图标同步更新（10 种语言）',
        '剪贴板「粘贴后保留」勾选项改为整行可点，不再只有小方框点得中',
        '多选操作栏不再被底部导航栏遮挡',
        '设置新增「新建文件夹自动打开」开关',
      ]),
      _ChangeSection('🐛 问题修复', [
        '修复播放 / 切歌时闪退：通知栏小图标被资源裁剪，导致没有有效图标',
        '修复通知栏进度刷新过于频繁造成的「无响应」（ANR）',
        '修复后台播放：切歌偶尔跳到播放列表之外、断开耳机后音乐不暂停',
        '修复反复进出视频播放页的闪退（后台播放会话改为接管退役，同一时刻只保留一个播放实例）',
        '修复播放器事件订阅未释放，反复进出播放页时监听层层叠加',
        '修复存储分析 / 应用管理点刷新仍是旧数据、必须重启应用才正确',
        '修复已删除的崩溃报告被自动补回',
        '修复双窗口复制 / 剪切后文件列表空白',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'Clipboard: after pasting you may keep the clipboard or clear it automatically, and the choice is remembered',
        'Dual-pane cut now offers "Cut to the other pane" and "Cut to clipboard"',
        'New folders open automatically right after creation (can be turned off in Settings)',
        'Storage and Apps scan results are cached, so reopening the page is instant; pull to refresh to re-scan',
        'The Version Update page shows the changelog with one-tap copy, and a dialog appears on startup when a new version is found (the version can be ignored)',
      ]),
      _ChangeSection('🎨 UI & Interaction', [
        'Bottom navigation: "Transfer" renamed to "Connections" and "Network" renamed to "Remote", with matching new icons (10 languages)',
        'The clipboard "keep after paste" option is now tappable across the whole row, not just the small checkbox',
        'The multi-select action bar is no longer covered by the bottom navigation bar',
        'New "Open new folder automatically" switch in Settings',
      ]),
      _ChangeSection('🐛 Bug Fixes', [
        'Fixed crashes while playing or skipping tracks: the notification small icon was stripped by resource shrinking',
        'Fixed "not responding" (ANR) caused by notification progress being refreshed too often',
        'Fixed background playback: skipping a track could land outside the playlist, and unplugging headphones did not pause playback',
        'Fixed crashes when repeatedly entering and leaving the video player (the background session now takes over and retires the old player, keeping only one instance alive)',
        'Fixed player event subscriptions never being cancelled, which piled up listeners when entering the player repeatedly',
        'Fixed Storage / Apps showing stale numbers after a refresh until the app was restarted',
        'Fixed deleted crash reports being restored automatically',
        'Fixed blank file lists after copy or cut in dual-pane mode',
      ]),
    ],
  );

  /// ── 上一版：v3.2.0（原文案原样保留，不再删除，改为折叠展示）──────────
  static const _Changelog _v320 = _Changelog(
    version: 'v3.2.0',
    date: '2026-09-28',
    zh: [
      _ChangeSection('✨ 新功能', [
        '目录加解密采用多核并行处理，速度提升约 2 倍',
        '视频后台播放支持随时开启与关闭（带提示），首次开启引导通知权限，开启后播放页不再退出',
        '音频播放器进度条常驻显示，支持倍速 / 音量记忆',
        '图片查看器新增宽度 / 高度 / 原始三态显示切换',
        '应用图标新增 4 款：浅灰纸纹、磨砂金属、蓝色文件夹、深蓝鎏金；深蓝鎏金设为默认图标，原默认图标转为备选「经典图标」',
      ]),
      _ChangeSection('🎨 界面与交互', [
        '新增「传输」页面：网络、FTP 共享、Web 共享入口迁入；「我的」页面入口保留',
        '收藏夹改为底部半屏面板，可从底部上滑唤起，附带使用提示',
        '导航栏显示 / 位置整合为统一入口并双向同步，默认显示在底部；分类页与浏览页顶部背景统一',
        '单 / 双窗口切换按钮点击后自动跳转文件浏览页',
      ]),
      _ChangeSection('🐛 问题修复', [
        '修复后台播放、切换软硬解码、退出播放等场景下的偶发闪退',
        '互联网分享链接修复：不再被管理后台地址顶替、不再卡在占位，多节点隧道自动切换',
        '修复「最近」页打开本地文件被误判为远程文件而无法打开的问题',
        '远程缩略图改为按顺序单文件加载并限制带宽，打开远程目录不再卡顿、占用大量流量',
        'SAF 提示与新增界面文案全部支持多语言',
      ]),
    ],
    en: [
      _ChangeSection('✨ New Features', [
        'Directory encryption/decryption now runs on multiple CPU cores in parallel — up to ~2x faster',
        'Video background playback can be toggled on/off anytime (with a toast), guides notification permission on first use, and the player page no longer closes',
        'Audio player: seek bar always visible, playback speed and volume remembered',
        'Image viewer: new fit modes — fit width / fit height / original size',
        '4 new app icons: Light Gray Paper, Frosted Metal, Blue Folder and Blue Gold; Blue Gold is now the default icon, and the original default becomes the "Classic Icon" alternative',
      ]),
      _ChangeSection('🎨 UI & Interaction', [
        'New "Transfer" page hosting Network, FTP Sharing and Web Sharing entries; the "Mine" page entry is kept',
        'Favorites is now a bottom half-screen panel, swipe up from the bottom edge to open, with a usage hint',
        'Navigation bar visibility and position merged into one setting with two-way sync, defaulting to the bottom; unified top backgrounds for Categories and Browse pages',
        'The single/dual-pane toggle now jumps to the file browser first',
      ]),
      _ChangeSection('🐛 Bug Fixes', [
        'Fixed occasional crashes when toggling background playback, switching hardware/software decoding, or leaving the player',
        'Internet sharing link fixed: no longer hijacked by the dashboard address or stuck at the placeholder; auto-fallback between multiple tunnel nodes',
        'Fixed "Recent" page misidentifying local files as remote and failing to open them',
        'Remote thumbnails now load one file at a time with a bandwidth cap, so opening remote folders no longer lags or eats bandwidth',
        'SAF prompts and all new UI copy are now fully translated',
      ]),
    ],
  );

  /// 折叠状态：旧版本卡片默认收起，键为版本号（如 `v3.2.0`）。
  final Set<String> _expandedOldChangelogs = <String>{};

  void _toggleOldChangelog(String version) {
    setState(() {
      if (!_expandedOldChangelogs.remove(version)) {
        _expandedOldChangelogs.add(version);
      }
    });
  }

  /// 把某版本的更新日志（中英双语）复制成**纯文本**。
  ///
  /// 与屏幕展示同源（都从 [_Changelog] 生成）⇒ 粘出去的内容不会跟界面走偏；
  /// 不带任何界面文案，粘出去就是干净的 release notes。
  Future<void> _copyChangelogText(L10n l10n, _Changelog data) async {
    final buffer = StringBuffer()
      ..writeln('ZenFile ${data.version} (${data.date})')
      ..writeln();
    void writeSections(List<_ChangeSection> sections) {
      for (var k = 0; k < sections.length; k++) {
        if (k > 0) buffer.writeln();
        buffer.writeln(sections[k].title);
        for (final it in sections[k].items) {
          buffer.writeln('\u00b7 $it');
        }
      }
    }

    writeSections(data.zh);
    buffer
      ..writeln()
      ..writeln('---------------- English ----------------')
      ..writeln();
    writeSections(data.en);

    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: buffer.toString().trimRight()));
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.msg4fb42e6e), // 「已复制到剪贴板」
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// 全部版本的更新日志列表：最新版展开，其余折叠。
  Widget _buildChangelogList(ThemeData theme, L10n l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final c in _changelogs)
          _buildChangelogCard(
            theme: theme,
            l10n: l10n,
            data: c,
            collapsible: c.version != _latestChangelogVersion,
          ),
      ],
    );
  }

  /// 一张更新日志卡片。
  ///
  /// [collapsible] 为 true = 旧版本（默认收起，点标题行展开）；
  /// false = 当前版本（始终展开，不给折叠入口）。
  Widget _buildChangelogCard({
    required ThemeData theme,
    required L10n l10n,
    required _Changelog data,
    required bool collapsible,
  }) {
    final expanded =
        !collapsible || _expandedOldChangelogs.contains(data.version);
    final textStyle = TextStyle(
      fontSize: 13.5,
      height: 1.6,
      color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
    );
    final dividerColor = theme.colorScheme.onSurface.withValues(alpha: 0.15);

    Widget item(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text('\u00b7 $text', style: textStyle),
    );
    Widget section(String title) => Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          height: 1.6,
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    Widget divider() => Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Container(height: 1, color: dividerColor),
    );
    Widget langDivider() => Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Row(
        children: [
          Expanded(child: Container(height: 1, color: dividerColor)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              'English',
              style: TextStyle(
                fontSize: 12,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
          ),
          Expanded(child: Container(height: 1, color: dividerColor)),
        ],
      ),
    );

    /// 一个语言的全部分区（区间插分隔线）。
    List<Widget> sectionsOf(List<_ChangeSection> sections) {
      final out = <Widget>[];
      for (var k = 0; k < sections.length; k++) {
        if (k > 0) out.add(divider());
        out.add(section(sections[k].title));
        for (final t in sections[k].items) {
          out.add(item(t));
        }
      }
      return out;
    }

    final copyButton = IconButton(
      onPressed: () => _copyChangelogText(l10n, data),
      tooltip: l10n.ui_copy,
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.all(4),
      constraints: const BoxConstraints(),
      icon: Icon(Broken.copy, size: 16, color: theme.colorScheme.primary),
    );

    final title = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            data.version,
            style: TextStyle(
              color: theme.colorScheme.primary,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          data.date,
          style: TextStyle(
            fontSize: 12,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
          ),
        ),
      ],
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!collapsible)
            Row(children: [title, const Spacer(), copyButton])
          else
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _toggleOldChangelog(data.version),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          title,
                          const Spacer(),
                          Icon(
                            expanded ? Icons.expand_less : Icons.expand_more,
                            size: 20,
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.55,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                copyButton,
              ],
            ),
          if (expanded) ...[
            const SizedBox(height: 14),
            ...sectionsOf(data.zh),
            langDivider(),
            ...sectionsOf(data.en),
          ],
        ],
      ),
    );
  }
}

/// 更新日志里的一个分区（标题 + 若干条目）。
class _ChangeSection {
  const _ChangeSection(this.title, this.items);

  final String title;
  final List<String> items;
}

/// 一个版本的完整更新日志（中文 + 英文双语，硬编码，不走 l10n）。
///
/// 界面与「复制按钮」的纯文本**都从这里生成** ⇒ 两处永远一致。
class _Changelog {
  const _Changelog({
    required this.version,
    required this.date,
    required this.zh,
    required this.en,
  });

  /// 形如 `v3.3.0`。同时用作折叠状态表的键。
  final String version;

  /// 形如 `2026-09-28`。
  final String date;

  final List<_ChangeSection> zh;
  final List<_ChangeSection> en;
}
