import 'package:flutter/material.dart';

import 'api/mock_public_status_client.dart';
import 'api/public_status_client.dart';
import 'config/app_config.dart';
import 'storage/matching_id_store.dart';
import 'ui/entry_page.dart';
import 'ui/esim_list_page.dart';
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
  const RoamKitStatusApp({super.key, required this.store, this.client});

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

  Future<String?> _onContinue(String matchingId) async {
    if (!await widget.store.canAdd(matchingId)) {
      return esimListFullMessage;
    }
    widget.store.bumpGeneration();
    setState(() {
      _matchingId = matchingId;
      _entryDraft = matchingId;
    });
    return null;
  }

  void _onEnterDifferentMatchingId() {
    setState(() {
      _matchingId = null;
    });
  }

  Future<void> _openEsimList() async {
    final result = await Navigator.of(context).push<EsimListPop>(
      MaterialPageRoute<EsimListPop>(
        builder: (_) => EsimListPage(store: widget.store),
      ),
    );
    if (!mounted) {
      return;
    }
    if (result?.pendingMatchingId != null) {
      await _onContinue(result!.pendingMatchingId!);
      return;
    }
    final active = await widget.store.read();
    if (!mounted) {
      return;
    }
    setState(() {
      _matchingId = active;
      if (active == null) {
        _entryDraft = null;
      }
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
      return EntryPage(initialMatchingId: _entryDraft, onContinue: _onContinue);
    }
    return StatusPage(
      key: ValueKey<String>(matchingId),
      matchingId: matchingId,
      client: widget.client,
      store: widget.store,
      onOpenEsimList: _openEsimList,
      onEnterDifferentMatchingId: _onEnterDifferentMatchingId,
    );
  }
}
