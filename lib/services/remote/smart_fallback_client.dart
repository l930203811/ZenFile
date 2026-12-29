import '../webdav_debug_log.dart';
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zenfile/l10n/generated/app_localizations.dart';

import '../../models/network_connection_model.dart';
import 'remote_client.dart';
import 'socks5_socket.dart';

class RemoteShortcutGate {
  static final ValueNotifier<Map<String, String>?> pending =
      ValueNotifier<Map<String, String>?>(null);

  static void publish(Map<String, String> payload) {
    pending.value = Map<String, String>.from(payload);
  }

  static Map<String, String>? take() {
    final v = pending.value;
    if (v != null) pending.value = null;
    return v;
  }
}

enum DualHostRouteState { probing, directLan, tunnelFallback }

class DualHostRouteTracker {
  static const MethodChannel _channel = MethodChannel(
    'com.sequl.zenfile/native_transfer',
  );
  static final Map<String, ValueNotifier<DualHostRouteState>> _notifiers = {};
  static final ValueNotifier<bool> vpnActiveNotifier = ValueNotifier<bool>(
    false,
  );
  static final Set<String> _probingNow = {};
  static final Map<String, int> _bothFailedCount = {};
  static final Map<String, SmartFallbackRemoteClient> _clients = {};
  static final Map<String, NetworkConnectionModel> _latestConnections = {};
  static final Map<String, int> _generations = {};

  static void registerClient(
    String connectionId,
    SmartFallbackRemoteClient client,
  ) {
    _clients[connectionId] = client;
  }

  static void seedConnectionIfAbsent(NetworkConnectionModel conn) {
    _latestConnections.putIfAbsent(conn.id, () => conn);
  }

  static NetworkConnectionModel? latestConnectionFor(String connectionId) =>
      _latestConnections[connectionId];

  static void invalidateConnection(NetworkConnectionModel conn) {
    _generations[conn.id] = (_generations[conn.id] ?? 0) + 1;
    _latestConnections[conn.id] = conn;
    final oldClient = _clients.remove(conn.id);
    if (oldClient != null) {
      oldClient._invalidated = true;
      unawaited(oldClient.disconnect());
    }
    _bothFailedCount.remove(conn.id);
    _probingNow.remove(conn.id);
    if (conn.hasDualHost) {
      update(conn.id, DualHostRouteState.probing);
      unawaited(probeOnStartup(conn));
    } else {
      _notifiers.remove(conn.id);
    }
  }

  static bool isLanTargetHost(String host) {
    final h = host.trim().toLowerCase();
    if (h.isEmpty) return false;
    if (h == 'localhost' || h.endsWith('.local') || h.endsWith('.lan')) return true;
    final ip = InternetAddress.tryParse(h);
    if (ip == null) return !h.contains('.');
    if (ip.type != InternetAddressType.IPv4) return false;
    final b = ip.rawAddress;
    if (b[0] == 10 || b[0] == 127) return true;
    if (b[0] == 192 && b[1] == 168) return true;
    if (b[0] == 172 && (b[1] >= 16 && b[1] <= 31)) return true;
    if (b[0] == 169 && b[1] == 254) return true;
    return false;
  }

  static ValueNotifier<DualHostRouteState> notifierFor(String connectionId) {
    return _notifiers.putIfAbsent(
      connectionId,
      () => ValueNotifier<DualHostRouteState>(DualHostRouteState.probing),
    );
  }

  static void update(String connectionId, DualHostRouteState state) {
    final notifier = notifierFor(connectionId);
    if (notifier.value != state) {
      notifier.value = state;
    }
  }

  static Future<bool> hasLocalPrivateInterface() async {
    try {
      final hasLanTransport = await _channel.invokeMethod<bool>(
        'hasPhysicalLan',
      );
      if (hasLanTransport == false) return false;
    } catch (_) {}
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          final ip = addr.address;
          if (ip.startsWith('192.168.') ||
              ip.startsWith('10.') ||
              ip.startsWith('172.16.') ||
              ip.startsWith('172.17.') ||
              ip.startsWith('172.18.') ||
              ip.startsWith('172.19.') ||
              ip.startsWith('172.2') ||
              ip.startsWith('172.30.') ||
              ip.startsWith('172.31.')) {
            return true;
          }
        }
      }
      return false;
    } catch (_) {
      return true;
    }
  }

  static Future<bool> _pingEndpoint({
    required String scheme,
    required String host,
    required int port,
    String? proxyHost,
    int proxyPort = 0,
    String? proxyUser,
    String? proxyPass,
    int timeoutMs = 1800,
  }) async {
    try {
      final res = await _channel.invokeMethod<bool>('pingHttpUrl', {
        'url': '$scheme://$host:$port/',
        'proxyHost': proxyHost,
        'proxyPort': proxyPort,
        'proxyUser': proxyUser,
        'proxyPass': proxyPass,
        'timeoutMs': timeoutMs,
      });
      return res == true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> probeLanHost(
    String host,
    int port, {
    String scheme = 'http',
    int timeoutMs = 1600,
  }) async {
    if (!isLanTargetHost(host)) return false;
    if (!await hasLocalPrivateInterface()) return false;
    return _pingEndpoint(
      scheme: scheme,
      host: host,
      port: port,
      timeoutMs: timeoutMs,
    );
  }

  static Future<bool> probeTunnelNas(
    NetworkConnectionModel conn, {
    int timeoutMs = 3500,
  }) async {
    final secHost = conn.fallbackHost?.trim() ?? '';
    final secPort = conn.fallbackPort ?? conn.port;
    if (secHost.isEmpty || secPort <= 0) {
      return false;
    }
    final useProxy = conn.fallbackUseProxy && conn.hasProxy;
    if (useProxy) {
      Socket? s;
      try {
        s = await Socks5Socket.connectViaSocks5(
          proxyHost: conn.proxyHost!.trim(),
          proxyPort: conn.proxyPort!,
          targetHost: secHost,
          targetPort: secPort,
          username: conn.proxyUsername,
          password: conn.proxyPassword,
          timeout: Duration(milliseconds: timeoutMs),
        );
        return true;
      } catch (_) {
        return false;
      } finally {
        try {
          await s?.close();
        } catch (_) {}
      }
    } else {
      Socket? s;
      try {
        s = await Socket.connect(
          secHost,
          secPort,
          timeout: Duration(milliseconds: timeoutMs),
        );
        return true;
      } catch (_) {
        return false;
      } finally {
        try {
          await s?.close();
        } catch (_) {}
      }
    }
  }

  static Future<void> refreshVpnStatus() async {
    try {
      final res = await _channel.invokeMethod<bool>('isVpnActive');
      final active = res == true;
      if (vpnActiveNotifier.value != active) {
        vpnActiveNotifier.value = active;
      }
    } catch (_) {}
  }

  static Future<void> probeOnStartup(NetworkConnectionModel conn) async {
    unawaited(refreshVpnStatus());
    conn = _latestConnections[conn.id] ?? conn;
    if (!conn.hasDualHost || _probingNow.contains(conn.id)) return;
    final startGen = _generations[conn.id] ?? 0;
    _probingNow.add(conn.id);
    try {
      final scheme = conn.protocol == 'https' ? 'https' : 'http';
      final results = await Future.wait<bool>([
        probeLanHost(
          conn.host.trim(),
          conn.port,
          scheme: scheme,
          timeoutMs: 1600,
        ),
        probeTunnelNas(conn, timeoutMs: 2000),
      ]);
      if ((_generations[conn.id] ?? 0) != startGen) return;
      final lanOk = results[0];
      final tunnelOk = results[1];

      if (lanOk) {
        _bothFailedCount[conn.id] = 0;
        _clients[conn.id]?.forceSwitchToPrimary();
        update(conn.id, DualHostRouteState.directLan);
      } else if (tunnelOk) {
        _bothFailedCount[conn.id] = 0;
        _clients[conn.id]?.forceSwitchToSecondary();
        update(conn.id, DualHostRouteState.tunnelFallback);
      } else {
        final fails = (_bothFailedCount[conn.id] ?? 0) + 1;
        _bothFailedCount[conn.id] = fails;
        if (fails >= 2 ||
            notifierFor(conn.id).value == DualHostRouteState.probing) {
          _clients[conn.id]?.forceSwitchToSecondary();
          update(conn.id, DualHostRouteState.probing);
        }
      }
    } finally {
      _probingNow.remove(conn.id);
    }
  }
}

class SmartFallbackRemoteClient extends RemoteClient {
  final NetworkConnectionModel conn;
  final RemoteClient primaryClient;
  final RemoteClient secondaryClient;

  RemoteClient? _activeClient;
  bool _primaryConnected = false;
  bool _secondaryConnected = false;
  bool _isReprobing = false;
  bool _invalidated = false;
  int _activeOperations = 0;
  DateTime _lastReprobeAt = DateTime.fromMillisecondsSinceEpoch(0);

  void _updateRoute(DualHostRouteState state) {
    WebdavDebugLog.log('[Route] ${conn.name} -> $state');
    if (_invalidated) return;
    DualHostRouteTracker.update(conn.id, state);
  }

  static bool _isLogicalHttpError(Object e) {
    final msg = e.toString().toLowerCase();
    return msg.contains('cancelled') || msg.contains('free space') || msg.contains('not found') || msg.contains('does not exist') || msg.contains(': 401') || msg.contains(': 403') || msg.contains(': 404') || msg.contains(': 405') || msg.contains(': 409') || msg.contains(': 423');
  }

  SmartFallbackRemoteClient({
    required this.conn,
    required this.primaryClient,
    required this.secondaryClient,
  }) {
    DualHostRouteTracker.registerClient(conn.id, this);
    if (DualHostRouteTracker.notifierFor(conn.id).value == DualHostRouteState.directLan &&
        DualHostRouteTracker.isLanTargetHost(conn.host)) {
      _activeClient = primaryClient;
    }
  }

  RemoteClient get currentClient => _activeClient ?? secondaryClient;
  RemoteClient get _current => currentClient;

  void forceSwitchToPrimary() {
    if (_invalidated) return;
    _activeClient = primaryClient;
  }

  void forceSwitchToSecondary() {
    if (_invalidated) return;
    _primaryConnected = false;
    _activeClient = secondaryClient;
  }

  @override
  bool get supportsConcurrentUpload => _current.supportsConcurrentUpload;

  Future<bool> _probePrimaryLan({int timeoutMs = 1500}) {
    final scheme = conn.protocol == 'https' ? 'https' : 'http';
    return DualHostRouteTracker.probeLanHost(
      conn.host.trim(),
      conn.port,
      scheme: scheme,
      timeoutMs: timeoutMs,
    );
  }

  Future<void> _ensurePrimaryConnected() async {
    if (!_primaryConnected) {
      await primaryClient.connect();
      _primaryConnected = true;
    }
  }

  Future<void> _ensureSecondaryConnected() async {
    if (!_secondaryConnected) {
      await secondaryClient.connect();
      _secondaryConnected = true;
    }
  }

  Future<void> _switchToSecondary() async {
    _primaryConnected = false;
    _activeClient = secondaryClient;
    _lastReprobeAt = DateTime.now();
    await _ensureSecondaryConnected();
    _updateRoute(DualHostRouteState.tunnelFallback);
  }

  Future<T> _runWithFailover<T>(
    Future<T> Function(RemoteClient c) action,
  ) async {
    if (isCancelled) throw Exception('Cancelled');
    _activeOperations++;
    try {
    if (_activeClient == primaryClient) {
      if (!DualHostRouteTracker.isLanTargetHost(conn.host) || !await DualHostRouteTracker.hasLocalPrivateInterface()) {
        await _switchToSecondary();
        final res = await action(secondaryClient);
        _updateRoute(DualHostRouteState.tunnelFallback);
        return res;
      }
      try {
        return await action(primaryClient);
      } catch (e) {
        if (isCancelled || _isLogicalHttpError(e)) {
          rethrow;
        }
        for (int retry = 0; retry < 2; retry++) {
          if (isCancelled) throw Exception('Cancelled');
          await Future.delayed(Duration(milliseconds: 200 * (retry + 1)));
          if (isCancelled) throw Exception('Cancelled');
          if (await _probePrimaryLan(timeoutMs: 1800)) {
            if (isCancelled) throw Exception('Cancelled');
            try {
              try {
                await primaryClient.disconnect();
              } catch (_) {}
              _primaryConnected = false;
              await _ensurePrimaryConnected();
              if (isCancelled) throw Exception('Cancelled');
              _updateRoute(DualHostRouteState.directLan);
              return await action(primaryClient);
            } catch (retryErr) {
              if (isCancelled || _isLogicalHttpError(retryErr)) rethrow;
            }
          }
        }
        if (isCancelled) throw Exception('Cancelled');
        await _switchToSecondary();
        if (isCancelled) throw Exception('Cancelled');
        final res = await action(secondaryClient);
        _updateRoute(DualHostRouteState.tunnelFallback);
        return res;
      }
    }

    if (isCancelled) throw Exception('Cancelled');
    if (_activeClient == null && await _probePrimaryLan(timeoutMs: 1400)) {
      if (isCancelled) throw Exception('Cancelled');
      try {
        await _ensurePrimaryConnected();
        if (isCancelled) throw Exception('Cancelled');
        _activeClient = primaryClient;
        _updateRoute(DualHostRouteState.directLan);
        return await action(primaryClient);
      } catch (e) {
        if (isCancelled || _isLogicalHttpError(e)) rethrow;
        _primaryConnected = false;
      }
    }

    if (isCancelled) throw Exception('Cancelled');
    _scheduleSilentLanRecheck();
    await _ensureSecondaryConnected();
    if (isCancelled) throw Exception('Cancelled');
    final res = await action(secondaryClient);
    _updateRoute(DualHostRouteState.tunnelFallback);
    return res;
    } finally {
      _activeOperations--;
    }
  }

  void _scheduleSilentLanRecheck() {
    if (_invalidated || _activeClient == primaryClient || _isReprobing || _activeOperations > 0) return;
    final now = DateTime.now();
    if (now.difference(_lastReprobeAt).inSeconds < 5) return;
    _isReprobing = true;
    _lastReprobeAt = now;
    unawaited(() async {
      try {
        if (await _probePrimaryLan(timeoutMs: 1400)) {
          await _ensurePrimaryConnected();
          _activeClient = primaryClient;
          _updateRoute(DualHostRouteState.directLan);
        }
      } catch (_) {
        _primaryConnected = false;
      } finally {
        _isReprobing = false;
      }
    }());
  }

  @override
  Future<void> connect() async {
    final lanReachable = await _probePrimaryLan(timeoutMs: 1500);
    if (lanReachable) {
      try {
        _activeClient = primaryClient;
        await _ensurePrimaryConnected();
        _updateRoute(DualHostRouteState.directLan);
        return;
      } catch (_) {
        _primaryConnected = false;
      }
    }
    await _switchToSecondary();
  }

  @override
  Future disconnect() async {
    _primaryConnected = false;
    _secondaryConnected = false;
    try {
      await primaryClient.disconnect();
    } catch (_) {}
    try {
      await secondaryClient.disconnect();
    } catch (_) {}
  }

  @override
  Future<List<RemoteFileItem>> listDirectory(
    String path, {
    bool forceRefresh = false,
  }) {
    if (isCancelled) resetCancel();
    return _runWithFailover(
      (c) => c.listDirectory(path, forceRefresh: forceRefresh),
    );
  }

  @override
  Future createDirectory(String path) =>
      _runWithFailover((c) => c.createDirectory(path));
  @override
  Future createFile(String path) => _runWithFailover((c) => c.createFile(path));
  @override
  Future delete(String path, bool isDir) =>
      _runWithFailover((c) => c.delete(path, isDir));
  @override
  Future rename(String oldPath, String newPath) =>
      _runWithFailover((c) => c.rename(oldPath, newPath));
  @override
  Future<void> copy(String oldPath, String newPath) =>
      _runWithFailover((c) => c.copy(oldPath, newPath));
  @override
  void cancelActiveServerOp() {
    super.cancel();
    _activeClient?.cancelActiveServerOp();
  }
  @override
  Future<void> cleanupAbortedRemotePath(String remotePath, {int? expectedSize}) =>
      _activeClient?.cleanupAbortedRemotePath(remotePath, expectedSize: expectedSize) ?? Future.value();
  @override
  Future downloadFile(
    String remotePath,
    String localPath,
    Function(double progress) onProgress, {
    int? expectedSize,
  }) => _runWithFailover(
    (c) => c.downloadFile(remotePath, localPath, onProgress, expectedSize: expectedSize),
  );
  @override
  Future downloadRange(
    String remotePath,
    String localPath,
    int startByte,
    int length,
  ) => _runWithFailover(
    (c) => c.downloadRange(remotePath, localPath, startByte, length),
  );
  @override
  Future uploadFile(
    String localPath,
    String remotePath,
    Function(double progress) onProgress,
  ) => _runWithFailover((c) => c.uploadFile(localPath, remotePath, onProgress));
  @override
  Future<String?> getStreamUrl(String remotePath) =>
      _runWithFailover((c) => c.getStreamUrl(remotePath));
  @override
  Future<int> getFileSize(String remotePath) =>
      _runWithFailover((c) => c.getFileSize(remotePath));
  @override
  Future<bool> checkAlive() async {
    if (await _probePrimaryLan(timeoutMs: 1200)) {
      try {
        await _ensurePrimaryConnected();
        _activeClient = primaryClient;
        _updateRoute(DualHostRouteState.directLan);
        return await primaryClient.checkAlive();
      } catch (_) {
        _primaryConnected = false;
      }
    }
    await _switchToSecondary();
    return secondaryClient.checkAlive();
  }

  @override
  void cancel() {
    super.cancel();
    primaryClient.cancel();
    secondaryClient.cancel();
  }

  @override
  void resetCancel() {
    super.resetCancel();
    _primaryConnected = false;
    _secondaryConnected = false;
    primaryClient.resetCancel();
    secondaryClient.resetCancel();
  }

  @override
  bool get supportsRangeRead => _current.supportsRangeRead;
  @override
  bool get rangeViaPassthrough =>
      _activeClient == primaryClient && primaryClient.rangeViaPassthrough;
  @override
  Future<RemoteRangeResponse> openRangeResponse(
    String remotePath,
    String? rangeHeader, {
    required String tempDir,
    int maxChunk = 4 * 1024 * 1024,
    int? fileSize,
  }) => _runWithFailover(
    (c) => c.openRangeResponse(
      remotePath,
      rangeHeader,
      tempDir: tempDir,
      maxChunk: maxChunk,
      fileSize: fileSize,
    ),
  );
}

/// 「自动化 Intent（MacroDroid / Tasker）」帮助弹窗（issue #83）。
///
/// 展示三种触发方式（Action Intent / URI 深链）对应的参数与一键复制行，
/// 让高级用户能把「打开某条远程连接（可带子目录）」挂进自动化流程。
Future<void> showRemoteIntentHelpDialog(
  BuildContext context,
  NetworkConnectionModel conn,
) async {
  final l10n = L10n.of(context);
  final samplePath = (conn.rootPath.isNotEmpty && conn.rootPath != '/')
      ? conn.rootPath
      : '/Share';
  final uriExample =
      'zenfile://open_remote?connection_id=${Uri.encodeComponent(conn.name)}'
      '&remote_path=${Uri.encodeComponent(samplePath)}';

  Widget copyRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          Clipboard.setData(ClipboardData(text: value));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.msg4fb42e6e),
              duration: const Duration(seconds: 1),
            ),
          );
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: Theme.of(
              context,
            ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 12,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.copy_rounded, size: 16),
            ],
          ),
        ),
      ),
    );
  }

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.remote_intent_dialog_title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.remote_intent_dialog_body_intent,
              style: const TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 10),
            copyRow(
              l10n.remote_intent_label_action,
              'com.sequl.zenfile.OPEN_REMOTE',
            ),
            copyRow(l10n.remote_intent_label_conn_id, conn.name),
            copyRow(l10n.remote_intent_label_remote_path, samplePath),
            const SizedBox(height: 6),
            Text(
              l10n.remote_intent_dialog_body_url,
              style: const TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 8),
            copyRow(l10n.remote_intent_label_uri, uriExample),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(l10n.ui_close),
        ),
      ],
    ),
  );
}
