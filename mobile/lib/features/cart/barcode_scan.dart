import 'package:flutter/foundation.dart' show kIsWeb, TargetPlatform, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// `mobile_scanner` only has real camera support on Android, iOS,
/// macOS, and Web — not Linux/Windows desktop. On those, fall back to
/// manual barcode entry instead of showing a scanner that can't work.
bool get cameraScanSupported {
  if (kIsWeb) return true;
  return defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;
}

/// Shows the camera scanner (or a manual-entry fallback on unsupported
/// platforms) and returns the scanned/entered code, or null if cancelled.
Future<String?> showBarcodeScanner(BuildContext context) {
  if (!cameraScanSupported) {
    return _showManualEntryDialog(context);
  }
  return Navigator.of(context).push<String>(
    MaterialPageRoute(builder: (_) => const _CameraScannerScreen()),
  );
}

Future<String?> _showManualEntryDialog(BuildContext context) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Enter barcode'),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'Barcode or item code'),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(controller.text),
          child: const Text('Add'),
        ),
      ],
    ),
  );
}

class _CameraScannerScreen extends StatefulWidget {
  const _CameraScannerScreen();

  @override
  State<_CameraScannerScreen> createState() => _CameraScannerScreenState();
}

class _CameraScannerScreenState extends State<_CameraScannerScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    if (capture.barcodes.isEmpty) return;
    final value = capture.barcodes.first.rawValue;
    if (value == null || value.isEmpty) return;
    _handled = true;
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan barcode')),
      body: MobileScanner(controller: _controller, onDetect: _onDetect),
    );
  }
}
