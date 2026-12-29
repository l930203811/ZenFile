import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/icon_fonts/broken_icons.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../services/quick_transfer_pair.dart';
import 'quick_transfer_screen.dart';

/// 扫一扫：基于 flutter_zxing（zxing-cpp，MIT/Apache-2.0，无 ML Kit、
/// 无 Google Play services）。此前自研 zxing2 纯 Dart 解码在多台设备上
/// 扫不出，这里改用原生 C++ 引擎，相机与相册走同一套解码器。
///
/// 除通用的「复制链接 / 打开链接」外，识别到 zenfile 快传配对码时直接
/// 打开快传页完成 P2P 配对（issue #108）。
class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key, this.returnPairPayload = false});

  /// 由快传页打开时设为 true：配对码以 Navigator.pop 结果回传，由调用方
  /// 在当前快传实例里完成连接，避免栈里叠加多个快传页面。
  final bool returnPairPayload;

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  String? _result;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // 等本页完成入栈再 push 相机页，避免 Navigator 在 build 期间被操作。
    WidgetsBinding.instance.addPostFrameCallback((_) => _scanWithCamera());
  }

  Future<void> _scanWithCamera() async {
    if (!mounted || _busy) return;
    setState(() => _busy = true);
    try {
      final barcode = await scanBarcode(
        context,
        formats: {BarcodeFormat.qrCode},
        hint: L10n.of(context).scan_hint,
      );
      if (!mounted) return;
      if (barcode == null) {
        // 用户主动关闭相机且尚未拿到结果：退出扫一扫，避免停留在空白页。
        if (_result == null) Navigator.of(context).pop();
        return;
      }
      await _handle(barcode.text);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(L10n.of(context).scan_camera_error)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _scanFromGallery() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );
      final path = picked?.files.single.path;
      if (path == null) return;
      final barcode = await const BarcodeReader(
        formats: {BarcodeFormat.qrCode},
      ).read(await File(path).readAsBytes());
      if (!mounted) return;
      if (barcode == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(L10n.of(context).scan_no_barcode)),
        );
        return;
      }
      await _handle(barcode.text);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(L10n.of(context).scan_no_barcode)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handle(String value) async {
    // 快传「局域网直连码」（统一配对界面的二维码）：returnPairPayload 时
    // 把载荷交回快传页解析连接；否则直接进快传页自动直连。
    final lanPair = QuickLanPair.tryParse(value);
    if (lanPair != null) {
      if (widget.returnPairPayload) {
        Navigator.of(context).pop(value);
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) =>
                QuickTransferScreen(initialLanPair: lanPair),
          ),
        );
      }
      return;
    }
    // 快传配对码（WiFi 直连版 zenfile://quick-transfer）：交给快传页，
    // 落在 WiFi 直连页完成 P2P 配对。
    if (QuickTransferPair.tryParse(value) != null) {
      if (widget.returnPairPayload) {
        Navigator.of(context).pop(value);
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => QuickTransferScreen(pairPayload: value),
          ),
        );
      }
      return;
    }
    setState(() => _result = value);
    _showResultDialog(value);
  }

  bool _isUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null && (uri.isScheme('http') || uri.isScheme('https'));
  }

  Future<void> _openUrl(String value) async {
    final uri = Uri.tryParse(value);
    if (uri == null) return;
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _copy(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(L10n.of(context).scan_copied),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showResultDialog(String value) {
    final l10n = L10n.of(context);
    final isUrl = _isUrl(value);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Broken.scan, size: 22),
            const SizedBox(width: 8),
            Expanded(child: Text(l10n.scan_result_title)),
          ],
        ),
        content: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(ctx).colorScheme.onSurface.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(10),
          ),
          child: SelectableText(
            value,
            style: const TextStyle(fontSize: 14, height: 1.4),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _scanWithCamera();
            },
            child: Text(l10n.scan_continue),
          ),
          TextButton(
            onPressed: () => _scanFromGallery(),
            child: Text(l10n.scan_from_gallery),
          ),
          TextButton(
            onPressed: () => _copy(value),
            child: Text(l10n.scan_copy),
          ),
          if (isUrl)
            FilledButton(
              onPressed: () => _openUrl(value),
              child: Text(l10n.scan_open_link),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.toolbox_scan)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Broken.scan, size: 56, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                _result ?? l10n.scan_hint,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              FilledButton.tonalIcon(
                onPressed: _busy ? null : _scanWithCamera,
                icon: const Icon(Broken.scan),
                label: Text(l10n.toolbox_scan),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _busy ? null : _scanFromGallery,
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(l10n.scan_from_gallery),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
