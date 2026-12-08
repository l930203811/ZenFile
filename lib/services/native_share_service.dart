import 'dart:io';

import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

/// 原生分享通道（修复 vivo 智慧小窗分享授权丢失，2026-12-08）。
///
/// share_plus 12.0.2 的 Android Share.kt 不设置 ClipData：vivo 智慧小窗把分享
/// Intent 转发给目标应用（QQ/微信）时逐包授权不会复制 → iQOO 小窗选好友发送
/// 静默失败、后表现为选好友页黑屏。本通道走原生 ACTION_SEND(_MULTIPLE)，同时
/// 设置 ClipData 双保险（授权随 ClipData 传播，转发链路不丢）。
///
/// 兜底策略：原生通道异常（MissingPluginException / share_failed）时退回
/// share_plus 旧链路，功能不降级。
class NativeShareService {
  static const MethodChannel _channel = MethodChannel(
    'com.sequl.zenfile/share',
  );

  /// 分享本地文件列表（[paths] 必须是真实存在的磁盘文件路径）。
  ///
  /// [text] 为可选附带文本（对应 EXTRA_TEXT）。
  static Future<void> shareFiles(List<String> paths, {String? text}) async {
    final existing = paths.where((p) => File(p).existsSync()).toList();
    if (existing.isEmpty) return;
    try {
      await _channel.invokeMethod<dynamic>('shareFiles', {
        'paths': existing,
        'text': text,
      });
    } on PlatformException catch (e) {
      // 原生分享失败（如 chooser 启动异常）：退回 share_plus 旧链路兜底
      await _fallback(existing, text, reason: e.code);
    } on MissingPluginException {
      await _fallback(existing, text, reason: 'missing_plugin');
    }
  }

  static Future<void> _fallback(
    List<String> paths,
    String? text, {
    required String reason,
  }) async {
    assert(() {
      // debug 下留痕，release 静默兜底
      // ignore: avoid_print
      print('[ZenFile] 原生分享失败($reason)，回退 share_plus');
      return true;
    }());
    await Share.shareXFiles(
      paths.map((p) => XFile(p)).toList(),
      text: text,
    );
  }
}
