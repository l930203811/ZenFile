import 'package:flutter/services.dart';

/// 传输期间持有高性能 Wi-Fi 锁，禁用 Wi-Fi 省电模式（Power Save）。
///
/// 背景：Android 在屏幕熄灭或判定 Wi-Fi 空闲时会让无线电进入省电模式，
/// 满速上传/下载吞吐下降 20-40%，表现为「传输前半段跑满带宽、锁屏后略降」
/// 的用户反馈（终端实测硬阵列 + 风扇压温仍复现，排除服务端落盘与热节流）。
///
/// 原生侧使用 WifiManager.createWifiLock(WIFI_MODE_FULL_HIGH_PERF)：
/// - HIGH_PERF 为大吞吐场景设计，屏幕熄灭时依然有效；
/// - 不用 API 29+ 的 WIFI_MODE_FULL_LOW_LATENCY，它要求屏幕亮着才生效，
///   与「锁屏后继续传输」的场景冲突。
///
/// 引用计数：多个并发传输各持一份引用，最后一个释放时才真正释放原生锁。
class WifiLockService {
  WifiLockService._();

  static const MethodChannel _channel =
      MethodChannel('com.sequl.zenfile/root_shizuku');

  static int _refCount = 0;

  /// 传输开始时调用。重复调用安全（仅首次真正触达原生侧）。
  static Future<void> acquire() async {
    _refCount++;
    if (_refCount > 1) return;
    try {
      await _channel.invokeMethod<void>('acquireWifiLock');
    } catch (_) {
      _refCount = 0;
    }
  }

  /// 传输结束时调用。必须与 acquire 成对（建议放 finally）。
  static Future<void> release() async {
    if (_refCount <= 0) return;
    _refCount--;
    if (_refCount > 0) return;
    try {
      await _channel.invokeMethod<void>('releaseWifiLock');
    } catch (_) {}
  }
}
