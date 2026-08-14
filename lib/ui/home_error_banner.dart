import 'package:flutter/material.dart';

import 'home_tokens.dart';

class HomeErrorBanner extends StatelessWidget {
  const HomeErrorBanner({
    super.key,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: HomeTokens.error.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text(
                  '!',
                  style: TextStyle(
                    color: HomeTokens.error,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: HomeTokens.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                height: HomeTokens.minTap,
                child: TextButton(
                  onPressed: onAction,
                  child: Text(
                    actionLabel,
                    textAlign: TextAlign.end,
                    style: const TextStyle(color: HomeTokens.error),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
