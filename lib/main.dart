import 'package:flutter/material.dart';

import 'api/mock_public_status_client.dart';
import 'api/public_status_client.dart';
import 'config/app_config.dart';
import 'storage/matching_id_store.dart';
import 'ui/entry_page.dart';
import 'ui/home_tokens.dart';
import 'ui/status_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    RoamKitStatusApp(
      store: SecureMatchingIdStore(),
      client: AppConfig.mockEnabled
          ? const MockPublicStatusClient()
          : HttpPublicStatusClient(),
    ),
  );
}

class RoamKitStatusApp extends StatelessWidget {
  const RoamKitStatusApp({
    super.key,
    required this.store,
    this.client,
  });

  final MatchingIdStore store;
  final PublicStatusClient? client;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RoamKit Status',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: HomeTokens.background,
        colorScheme: const ColorScheme.dark(
          primary: HomeTokens.remaining,
          surface: HomeTokens.card,
        ),
      ),
      home: _Root(store: store, client: client ?? HttpPublicStatusClient()),
    );
  }
}

class _Root extends StatefulWidget {
  const _Root({required this.store, required this.client});

  final MatchingIdStore store;
  final PublicStatusClient client;

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  String? _matchingId;
  String? _entryDraft;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final stored = await widget.store.read();
    if (!mounted) {
      return;
    }
    setState(() {
      _matchingId = stored;
      _entryDraft = stored;
      _ready = true;
    });
  }

  Future<void> _onContinue(String matchingId) async {
    setState(() {
      _matchingId = matchingId;
      _entryDraft = matchingId;
    });
  }

  void _onChangeEsim() {
    setState(() {
      _matchingId = null;
      _entryDraft = null;
    });
  }

  void _onEnterDifferentMatchingId() {
    setState(() {
      _matchingId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(
        backgroundColor: HomeTokens.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final matchingId = _matchingId;
    if (matchingId == null) {
      return EntryPage(
        initialMatchingId: _entryDraft,
        onContinue: _onContinue,
      );
    }
    return StatusPage(
      matchingId: matchingId,
      client: widget.client,
      store: widget.store,
      onChangeEsim: _onChangeEsim,
      onEnterDifferentMatchingId: _onEnterDifferentMatchingId,
    );
  }
}
