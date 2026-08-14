import 'package:flutter/material.dart';

import '../storage/esim_list.dart';
import '../storage/matching_id_store.dart';
import 'entry_page.dart';
import 'home_tokens.dart';

const esimListTitle = 'eSIM-ovi';
const esimListAddTooltip = 'Dodaj eSIM';
const esimListDeleteTooltip = 'Obriši eSIM';
const esimListFullMessage =
    'Maksimalno 20 eSIM-ova. Obrišite jedan da biste dodali novi.';
const deleteEsimTitle = 'Obriši eSIM?';
const deleteEsimBody = 'eSIM će biti uklonjen s ovog uređaja.';
const deleteEsimCancelLabel = 'Odustani';
const deleteEsimConfirmLabel = 'Obriši';

class EsimListPop {
  const EsimListPop._(this.pendingMatchingId, this.deletedLast);

  const EsimListPop.selected() : this._(null, false);

  const EsimListPop.pendingAdd(String matchingId) : this._(matchingId, false);

  const EsimListPop.deletedLast() : this._(null, true);

  final String? pendingMatchingId;
  final bool deletedLast;
}

class EsimListPage extends StatefulWidget {
  const EsimListPage({super.key, required this.store});

  final MatchingIdStore store;

  @override
  State<EsimListPage> createState() => _EsimListPageState();
}

class _EsimListPageState extends State<EsimListPage> {
  EsimListBlob _blob = EsimListBlob.empty;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final blob = await widget.store.load();
    if (!mounted) {
      return;
    }
    setState(() {
      _blob = blob;
      _ready = true;
    });
  }

  Future<void> _select(EsimRecord row) async {
    await widget.store.select(row.matchingId);
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop(const EsimListPop.selected());
  }

  Future<void> _add() async {
    final added = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (entryContext) {
          return EntryPage(
            onContinue: (matchingId) async {
              if (!await widget.store.canAdd(matchingId)) {
                return esimListFullMessage;
              }
              if (!entryContext.mounted) {
                return null;
              }
              Navigator.of(entryContext).pop(matchingId);
              return null;
            },
          );
        },
      ),
    );
    if (!mounted || added == null) {
      return;
    }
    Navigator.of(context).pop(EsimListPop.pendingAdd(added));
  }

  Future<void> _confirmDelete(EsimRecord row) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text(deleteEsimTitle),
          content: const Text(deleteEsimBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(deleteEsimCancelLabel),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(deleteEsimConfirmLabel),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }
    await widget.store.delete(row.matchingId);
    if (!mounted) {
      return;
    }
    final blob = await widget.store.load();
    if (!mounted) {
      return;
    }
    if (blob.isEmpty) {
      Navigator.of(context).pop(const EsimListPop.deletedLast());
      return;
    }
    setState(() {
      _blob = blob;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HomeTokens.background,
      appBar: AppBar(
        backgroundColor: HomeTokens.background,
        foregroundColor: HomeTokens.primaryText,
        elevation: 0,
        title: const Text(esimListTitle),
        actions: [
          IconButton(
            tooltip: esimListAddTooltip,
            onPressed: _add,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                HomeTokens.pageInset,
                8,
                HomeTokens.pageInset,
                24,
              ),
              itemCount: _blob.esims.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final row = _blob.esims[index];
                final selected = row.matchingId == _blob.activeMatchingId;
                final subtitle = row.listSecondaryLabel;
                return Material(
                  color: HomeTokens.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(HomeTokens.cardRadius),
                    side: BorderSide(
                      color: selected
                          ? HomeTokens.remaining
                          : HomeTokens.border,
                    ),
                  ),
                  child: ListTile(
                    onTap: () => _select(row),
                    title: Text(
                      row.listPrimaryLabel,
                      style: const TextStyle(
                        color: HomeTokens.primaryText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: subtitle == null
                        ? null
                        : Text(
                            subtitle,
                            style: const TextStyle(
                              color: HomeTokens.secondaryText,
                            ),
                          ),
                    trailing: IconButton(
                      tooltip: esimListDeleteTooltip,
                      onPressed: () => _confirmDelete(row),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
