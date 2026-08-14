import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../matching_id/lpa_parser.dart';
import 'home_tokens.dart';

const invalidQrMessage = 'Ovo nije valjani eSIM QR kod';

/// Local QR scan. Camera is used only while this route is open.
class QrScannerPage extends StatefulWidget {
  const QrScannerPage({super.key});

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
  );
  bool _handled = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) {
      return;
    }
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null || raw.trim().isEmpty) {
        continue;
      }
      final matchingId = parseMatchingIdFromQr(raw);
      if (matchingId == null) {
        setState(() {
          _error = invalidQrMessage;
        });
        return;
      }
      _handled = true;
      Navigator.of(context).pop(matchingId);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeTokens.background,
      appBar: AppBar(
        backgroundColor: HomeTokens.background,
        foregroundColor: HomeTokens.primaryText,
        title: const Text('QR'),
      ),
      body: Column(
        children: [
          Expanded(
            child: MobileScanner(
              controller: _controller,
              onDetect: _onDetect,
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: HomeTokens.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
