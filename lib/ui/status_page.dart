import 'dart:async';

import 'package:flutter/material.dart';

import '../api/public_status.dart';
import '../api/public_status_client.dart';
import '../api/public_status_errors.dart';
import '../status/expiry_countdown.dart';
import '../status/status_chrome.dart';
import '../status/usage_bar_view.dart';
import '../storage/matching_id_store.dart';
import 'coverage_page.dart';
import 'home_card.dart';
import 'home_error_banner.dart';
import 'home_expiry_card.dart';
import 'home_iccid_card.dart';
import 'home_refresh_icon.dart';
import 'home_skeleton.dart';
import 'home_tokens.dart';
import 'home_usage_ring.dart';

const enterDifferentMatchingIdLabel = 'Unesi drugi Matching ID';
const retryStatusLabel = 'Pokušaj ponovno';
const changeEsimTitle = 'Promijeni eSIM';
const changeEsimBody =
    'Želite li promijeniti eSIM? Trenutačni Matching ID bit će uklonjen s ovog uređaja.';
const changeEsimCancelLabel = 'Odustani';
const changeEsimConfirmLabel = 'Promijeni';

class StatusPage extends StatefulWidget {
  const StatusPage({
    super.key,
    required this.matchingId,
    required this.client,
    required this.store,
    required this.onChangeEsim,
    required this.onEnterDifferentMatchingId,
    this.now,
  });

  final String matchingId;
  final PublicStatusClient client;
  final MatchingIdStore store;
  final VoidCallback onChangeEsim;
  final VoidCallback onEnterDifferentMatchingId;
  final DateTime Function()? now;

  @override
  State<StatusPage> createState() => _StatusPageState();
}

class _StatusPageState extends State<StatusPage> {
  PublicEsimStatus? _status;
  PublicStatusException? _error;
  bool _loading = true;
  bool _iccidCopied = false;
  Timer? _copiedTimer;
  Future<void>? _inFlight;

  DateTime _now() => widget.now?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    unawaited(_reload());
  }

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  Future<void> _reload() {
    return _inFlight ??= _reloadBody().whenComplete(() {
      _inFlight = null;
    });
  }

  Future<void> _reloadBody() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final snapshot = await widget.client.fetch(matchingId: widget.matchingId);
      if (!mounted) {
        return;
      }
      await widget.store.write(widget.matchingId);
      if (!mounted) {
        return;
      }
      setState(() {
        _status = snapshot;
        _error = null;
        _loading = false;
      });
    } on PublicStatusException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = const UnexpectedStatusException();
        _loading = false;
      });
    }
  }

  void _onIccidCopied() {
    _copiedTimer?.cancel();
    setState(() {
      _iccidCopied = true;
    });
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) {
        return;
      }
      setState(() {
        _iccidCopied = false;
      });
    });
  }

  void _openCoverage() {
    final coverage = _status?.coverage;
    if (coverage == null || coverage.countries.isEmpty) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CoveragePage(coverage: coverage),
      ),
    );
  }

  Future<void> _enterDifferentMatchingId() async {
    await widget.store.clear();
    if (!mounted) {
      return;
    }
    widget.onEnterDifferentMatchingId();
  }

  Future<void> _confirmChangeEsim() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text(changeEsimTitle),
          content: const Text(changeEsimBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(changeEsimCancelLabel),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(changeEsimConfirmLabel),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) {
      return;
    }
    await widget.store.clear();
    if (!mounted) {
      return;
    }
    widget.onChangeEsim();
  }

  String get _bannerActionLabel {
    return _error is MatchingIdNotFoundException
        ? enterDifferentMatchingIdLabel
        : retryStatusLabel;
  }

  VoidCallback get _bannerAction {
    return _error is MatchingIdNotFoundException
        ? _enterDifferentMatchingId
        : _reload;
  }

  @override
  Widget build(BuildContext context) {
    final status = _status;
    final chrome = status == null
        ? null
        : evaluateStatusChrome(status, now: _now());
    final bar = buildUsageBarView(
      dataRemaining: status?.usage?.dataRemaining,
      dataUsed: status?.usage?.dataUsed,
    );
    final showRing = chrome != null &&
        (chrome.kind == StatusKind.active ||
            (chrome.kind == StatusKind.inactive &&
                bar.kind != UsageBarKind.unavailable));
    final coverageAvailable =
        status?.plan?.coverageSummary?.available == true &&
        (status?.coverage?.countries.isNotEmpty ?? false);
    final planTitle = (status?.plan?.title ?? '').trim();
    final planSubtitle = formatPlanSubtitle(
      dataAllowance: status?.plan?.dataAllowance,
      validityDays: status?.plan?.validityDays,
    );
    final updated = status?.checkedAt != null
        ? formatUpdatedCaption(status!.checkedAt)
        : null;

    return Scaffold(
      backgroundColor: HomeTokens.background,
      appBar: AppBar(
        backgroundColor: HomeTokens.background,
        foregroundColor: HomeTokens.primaryText,
        elevation: 0,
        title: const Text('RoamKit Status'),
        actions: [
          IconButton(
            tooltip: changeEsimTitle,
            onPressed: _confirmChangeEsim,
            icon: const Icon(Icons.swap_horiz),
          ),
          IconButton(
            tooltip: 'Reload status',
            onPressed: _reload,
            icon: HomeRefreshIcon(spinning: _loading),
          ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: HomeTokens.maxContentWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                HomeTokens.pageInset,
                12,
                HomeTokens.pageInset,
                32,
              ),
              children: [
                if (_loading && status == null)
                  const HomeSkeleton()
                else if (_error != null && status == null)
                  HomeErrorBanner(
                    message: _error!.message,
                    actionLabel: _bannerActionLabel,
                    onAction: _bannerAction,
                  )
                else if (status != null && chrome != null) ...[
                  _HeroCard(
                    chrome: chrome,
                    title: planTitle.isEmpty ? null : planTitle,
                    subtitle: planSubtitle,
                    showCoverage: coverageAvailable,
                    onViewCoverage: _openCoverage,
                    showRing: showRing,
                    bar: bar,
                    autoTopupEnabled: status.autoTopup.enabled,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: HomeTokens.cardGap),
                    HomeErrorBanner(
                      message: _error!.message,
                      actionLabel: _bannerActionLabel,
                      onAction: _bannerAction,
                    ),
                  ],
                  const SizedBox(height: HomeTokens.cardGap),
                  HomeIccidCard(
                    iccid: status.esim.iccid,
                    copied: _iccidCopied,
                    onCopied: _onIccidCopied,
                  ),
                  const SizedBox(height: HomeTokens.cardGap),
                  HomeExpiryCard(
                    expiresAt: status.usage?.expiresAt,
                    now: _now(),
                    notYetInUse: esimNotYetInUse(status.esim.status),
                  ),
                  if (status.usage == null) ...[
                    const SizedBox(height: HomeTokens.cardGap),
                    const HomeCard(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(16, 14, 16, 14),
                        child: Text(
                          'Usage not synced',
                          style: TextStyle(
                            color: HomeTokens.secondaryText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
                if (updated != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    updated,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: HomeTokens.secondaryText,
                      fontSize: 13,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.chrome,
    required this.title,
    required this.subtitle,
    required this.showCoverage,
    required this.onViewCoverage,
    required this.showRing,
    required this.bar,
    required this.autoTopupEnabled,
  });

  final StatusChrome chrome;
  final String? title;
  final String? subtitle;
  final bool showCoverage;
  final VoidCallback onViewCoverage;
  final bool showRing;
  final UsageBarView bar;
  final bool autoTopupEnabled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomeTokens.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HomeTokens.cardRadius),
        side: const BorderSide(color: HomeTokens.border),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          children: [
            Semantics(
              label: chrome.semantics,
              child: Text(
                chrome.badge,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: HomeTokens.primaryText,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            if (chrome.secondary != null) ...[
              const SizedBox(height: 6),
              Text(
                chrome.secondary!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: HomeTokens.secondaryText),
              ),
            ],
            if (title != null) ...[
              const SizedBox(height: 10),
              Text(
                title!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: HomeTokens.primaryText,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: HomeTokens.secondaryText),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              autoTopupEnabled ? 'Auto top-up on' : 'Auto top-up off',
              style: const TextStyle(
                color: HomeTokens.secondaryText,
                fontSize: 13,
              ),
            ),
            if (showCoverage) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: onViewCoverage,
                child: const Text('View coverage'),
              ),
            ],
            if (showRing) ...[
              const SizedBox(height: 16),
              HomeUsageRing(bar: bar),
            ],
          ],
        ),
      ),
    );
  }
}
