import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../providers/file_manager_provider.dart';

/// 缩放 HUD 显示值（null = 隐藏浮层）。捏合激活后实时刷新为当前缩放比例，
/// 松手约 800ms 后归零隐藏——既是视觉反馈，也便于真机上确认手势是否送达。
final ValueNotifier<double?> pinchZoomHud = ValueNotifier(null);

/// 浏览页双指捏合缩放包装器。
///
/// 实现方式：**原始 [Listener] 跟踪指针**，不走 GestureDetector / 手势竞技场
/// —— 不会与列表滚动、长按多选、拖拽落点争抢手势，单指行为完全不受影响。
///
/// 与「双指切页」（home_screen 的 Listener 计数方案）的防误触分工：
/// * 切页看两指**中心位移**且要求**横向主导**（|ΔX| > |ΔY|×1.2）；
/// * 本缩放要求两指**间距变化纵向主导**（纵向变化 > 横向×1.2 且超过 8%）
///   才激活；横向间距波动占主导则判为切页手势，本次接触不再激活缩放；
/// * 激活后置位 [interacting]，home_screen 在其后 400ms 内抑制双指切页，
///   避免捏合的中心漂移误触发切页。
///
/// 缩放值写入 [FileManagerProvider.setZoomForCurrentMode]，[dual] 由目录屏
/// 单 / 双窗口两个布局分支**显式指定**，各自落到独立比例，松手即持久化。
class PinchZoomScaler extends StatefulWidget {
  final Widget child;

  /// 缩放落点：true = 双窗口独立比例，false = 单窗口独立比例。
  final bool dual;

  const PinchZoomScaler({
    super.key,
    required this.child,
    this.dual = false,
  });

  /// 捏合缩放进行中（供 home_screen 抑制双指切页误触）。
  static bool interacting = false;

  /// 最近一次捏合结束时刻：结束后 400ms 内仍抑制切页（盖住抬手瞬间
  /// 中心漂移导致的切页误判）。
  static DateTime? _lastEndAt;

  static bool get recentlyInteracting {
    if (interacting) return true;
    final t = _lastEndAt;
    return t != null &&
        DateTime.now().difference(t) < const Duration(milliseconds: 400);
  }

  @override
  State<PinchZoomScaler> createState() => _PinchZoomScalerState();
}

class _PinchZoomScalerState extends State<PinchZoomScaler> {
  /// 激活阈值：两指间距相对起始变化超过 8% 才认定是「捏合缩放」，
  /// 纯平移（双指切页）永远到不了这个阈值，从源头防误触。
  static const double _activateRatioDelta = 0.08;

  /// 通知节流：缩放值变化小于 2% 或距上次通知不足 32ms 不触发整页重建。
  /// 浏览页整页包在 Consumer<FileManagerProvider> 中，捏合期间高频
  /// notifyListeners 会让整个文件列表反复 build，叠加 SharedPreferences 写盘
  /// 可能造成输入分发超时（issue #127 Android 16 ANR）。
  static const double _notifyDelta = 0.02;
  static const Duration _notifyInterval = Duration(milliseconds: 32);

  final Map<int, Offset> _pointers = {};
  Offset? _startSep;
  double? _startDistance;
  double? _startZoom;
  double? _lastApplied;
  DateTime? _lastNotifyAt;
  bool _engaged = false;

  /// 本次接触已被判定为「非纵向缩放手势」（如横向双指切页滑动）：
  /// 永不再激活缩放，直到全部指针抬起复位。
  bool _rejected = false;

  OverlayEntry? _hudEntry;
  Timer? _hudHideTimer;

  /// 两指实时间距（按登记顺序取前两个指针）。
  double _distance() {
    final p = _pointers.values.toList();
    return (p[0] - p[1]).distance;
  }

  // ===== 缩放 HUD 浮层 =====

  void _showHud() {
    if (_hudEntry != null) return;
    _hudHideTimer?.cancel();
    _hudEntry = OverlayEntry(
      builder: (_) => ValueListenableBuilder<double?>(
        valueListenable: pinchZoomHud,
        builder: (context, zoom, _) {
          final shown = zoom;
          if (shown == null) return const SizedBox.shrink();
          return Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text(
                    '${(shown * 100).round()}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
    Overlay.of(context, rootOverlay: true).insert(_hudEntry!);
  }

  void _scheduleHideHud() {
    _hudHideTimer?.cancel();
    _hudHideTimer = Timer(const Duration(milliseconds: 800), () {
      pinchZoomHud.value = null;
      _hudEntry?.remove();
      _hudEntry = null;
    });
  }

  // ===== 指针跟踪 =====

  void _onPointerDown(PointerDownEvent event) {
    _pointers[event.pointer] = event.position;
    if (_pointers.length == 2) {
      final p = _pointers.values.toList();
      final sep = p[0] - p[1];
      final d = sep.distance;
      // 起始间距过小（两指并拢误触）不建立基准，避免比例被无限放大。
      if (d > 10) {
        _startSep = sep;
        _startDistance = d;
        _startZoom = widget.dual
            ? context.read<FileManagerProvider>().dualWindowZoom
            : context.read<FileManagerProvider>().singleWindowZoom;
        _lastApplied = _startZoom;
        _rejected = false;
      } else {
        _startDistance = null;
        _startZoom = null;
      }
    } else {
      _startDistance = null;
      _startZoom = null;
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!_pointers.containsKey(event.pointer)) return;
    _pointers[event.pointer] = event.position;
    final startDistance = _startDistance;
    final startZoom = _startZoom;
    if (_pointers.length < 2 || startDistance == null || startZoom == null) {
      return;
    }
    final d = _distance();
    if (d <= 0) return;
    final ratio = d / startDistance;

    // 未激活：要求两指间距变化「纵向主导」才认定是捏合缩放。
    // * 横向双指切页滑动（两指同向平移）的间距波动以横向为主 → 判为切页，
    //   本次接触标记 _rejected，永不再激活（从源头解决缩放误触切页）；
    // * 常规捏合（拇指-食指纵向张开/收拢）纵向变化量显著大于横向 → 激活。
    if (!_engaged) {
      if (_rejected) return;
      final sepDelta = (_pointers.values.toList()[0] -
              _pointers.values.toList()[1]) -
          _startSep!;
      final dvy = sepDelta.dy.abs();
      final dvx = sepDelta.dx.abs();
      if (dvy > dvx * 1.2 && dvy > startDistance * _activateRatioDelta) {
        _engaged = true;
        PinchZoomScaler.interacting = true;
        HapticFeedback.selectionClick();
        _showHud();
      } else if (dvx > dvy * 1.2 && dvx > startDistance * 0.05) {
        // 横向间距变化显著占主导：双指切页类手势，放弃本次缩放。
        _rejected = true;
        return;
      } else {
        return;
      }
    }

    final zoom = (startZoom * ratio).clamp(0.7, 1.5);
    // 双层节流（值变化 + 时间间隔）：浏览页整页包在 Consumer 中，
    // 捏合期间高频 notifyListeners 会反复重建整个文件列表，是 ANR 隐患。
    // 被节流跳过的中间值先缓存在 _lastApplied，抬手时由 _onPointerEnd 兜底写入。
    final now = DateTime.now();
    final lastNotify = _lastNotifyAt;
    final last = _lastApplied;
    _lastApplied = zoom;
    pinchZoomHud.value = zoom;
    if (last != null && (zoom - last).abs() < _notifyDelta) return;
    if (lastNotify != null && now.difference(lastNotify) < _notifyInterval) {
      return;
    }
    _lastNotifyAt = now;
    context
        .read<FileManagerProvider>()
        .setZoomForCurrentMode(zoom, dual: widget.dual);
  }

  void _onPointerEnd(PointerEvent event) {
    _pointers.remove(event.pointer);
    if (_pointers.length < 2) {
      if (_engaged) {
        // 兜底：把节流期间缓存的最终值写入，并一次性持久化（避免手势中
        // 每次通知都写 SharedPreferences，见 issue #127 ANR）。
        if (mounted) {
          final provider = context.read<FileManagerProvider>();
          final finalZoom = _lastApplied;
          if (finalZoom != null) {
            provider.setZoomForCurrentMode(finalZoom, dual: widget.dual);
          }
          provider.persistCurrentZoom(dual: widget.dual);
        }
        PinchZoomScaler.interacting = false;
        PinchZoomScaler._lastEndAt = DateTime.now();
        _scheduleHideHud();
        _engaged = false;
      }
      _rejected = false;
      _startSep = null;
      _startDistance = null;
      _startZoom = null;
      _lastApplied = null;
      _lastNotifyAt = null;
    }
  }

  @override
  void dispose() {
    _hudHideTimer?.cancel();
    _hudEntry?.remove();
    _hudEntry = null;
    if (_engaged) PinchZoomScaler.interacting = false;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerEnd,
      onPointerCancel: _onPointerEnd,
      child: widget.child,
    );
  }
}
