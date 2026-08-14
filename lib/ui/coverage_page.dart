import 'package:flutter/material.dart';

import '../api/public_status.dart';
import 'home_card.dart';
import 'home_tokens.dart';

class CoveragePage extends StatelessWidget {
  const CoveragePage({super.key, required this.coverage});

  final PublicCoverage coverage;

  @override
  Widget build(BuildContext context) {
    final rows = coverage.countries;
    return Scaffold(
      backgroundColor: HomeTokens.background,
      appBar: AppBar(
        backgroundColor: HomeTokens.background,
        foregroundColor: HomeTokens.primaryText,
        title: const Text('Coverage'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: HomeTokens.maxContentWidth,
          ),
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              HomeTokens.pageInset,
              12,
              HomeTokens.pageInset,
              32,
            ),
            itemCount: rows.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final row = rows[index];
              final name = (row.countryName ?? '').trim().isEmpty
                  ? row.countryCode
                  : row.countryName!;
              final networks = row.operators.join(' · ');
              return HomeCard(
                semanticLabel: name,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          color: HomeTokens.primaryText,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (networks.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          networks,
                          style: const TextStyle(
                            color: HomeTokens.secondaryText,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
