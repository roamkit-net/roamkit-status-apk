import 'dart:async';

import 'package:flutter/material.dart';

import '../matching_id/matching_id.dart';
import 'camera_permission.dart';
import 'home_tokens.dart';
import 'qr_scanner_page.dart';

class EntryPage extends StatefulWidget {
  const EntryPage({
    super.key,
    required this.onContinue,
    this.initialMatchingId,
    this.requestCamera = requestCameraPermission,
    this.openScanner,
  });

  final FutureOr<String?> Function(String matchingId) onContinue;
  final String? initialMatchingId;
  final CameraPermissionCheck requestCamera;
  final Future<String?> Function(BuildContext context)? openScanner;

  @override
  State<EntryPage> createState() => _EntryPageState();
}

class _EntryPageState extends State<EntryPage> {
  late final TextEditingController _controller;
  String? _error;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialMatchingId ?? '');
  }

  @override
  void didUpdateWidget(EntryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialMatchingId != oldWidget.initialMatchingId) {
      _controller.text = widget.initialMatchingId ?? '';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final normalized = normalizeMatchingId(_controller.text);
    if (normalized == null) {
      setState(() {
        _error = 'Matching ID not found.';
      });
      return;
    }
    setState(() {
      _error = null;
      _submitting = true;
    });
    final error = await Future<String?>.sync(
      () => widget.onContinue(normalized),
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _submitting = false;
      _error = error;
    });
  }

  Future<void> _scan() async {
    final allowed = await widget.requestCamera();
    if (!mounted) {
      return;
    }
    if (!allowed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kamera nije dostupna. Unesite Matching ID ručno.'),
        ),
      );
      return;
    }
    final opener = widget.openScanner ?? _defaultOpenScanner;
    final parsed = await opener(context);
    if (!mounted || parsed == null) {
      return;
    }
    setState(() {
      _controller.text = parsed;
      _error = null;
    });
  }

  Future<String?> _defaultOpenScanner(BuildContext context) {
    return Navigator.of(context).push<String>(
      MaterialPageRoute<String>(builder: (_) => const QrScannerPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeTokens.background,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: HomeTokens.maxContentWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                HomeTokens.pageInset,
                48,
                HomeTokens.pageInset,
                24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'RoamKit Status',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: HomeTokens.primaryText,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 36),
                  const Text(
                    'Matching ID',
                    style: TextStyle(
                      color: HomeTokens.secondaryText,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          enabled: !_submitting,
                          style: const TextStyle(color: HomeTokens.primaryText),
                          decoration: InputDecoration(
                            hintText: 'TN…',
                            hintStyle: const TextStyle(
                              color: HomeTokens.secondaryText,
                            ),
                            filled: true,
                            fillColor: HomeTokens.card,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: HomeTokens.border,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: HomeTokens.border,
                              ),
                            ),
                          ),
                          onSubmitted: (_) => _submit(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: HomeTokens.minTap,
                        height: HomeTokens.minTap,
                        child: IconButton(
                          tooltip: 'QR camera',
                          onPressed: _submitting ? null : _scan,
                          icon: const Icon(
                            Icons.qr_code_scanner,
                            color: HomeTokens.primaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(
                        color: HomeTokens.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  SizedBox(
                    height: HomeTokens.minTap,
                    child: FilledButton(
                      onPressed: _submitting ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: HomeTokens.remaining,
                        foregroundColor: HomeTokens.background,
                      ),
                      child: const Text('Nastavi'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
