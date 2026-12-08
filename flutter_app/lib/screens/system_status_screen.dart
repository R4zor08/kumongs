import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../core/build_info.dart';
import '../core/constants.dart';
import '../core/logging/diagnostic_journal.dart';
import '../core/platform/platform_info.dart';
import '../core/theme.dart';
import '../data/game_content.dart';
import '../services/app_services.dart';

/// Functional diagnostics — live init state + beta export (no PII).
class SystemStatusScreen extends StatelessWidget {
  const SystemStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppServices.instance.settingsStore.settings;
    final rows = <_Row>[
      _Row('Build', kAppBuildLabel),
      _Row('Channel', kAppChannel),
      _Row('Platform', PlatformInfo.label),
      _Row('Android landscape target', PlatformInfo.isAndroid ? 'yes' : 'n/a'),
      _Row('Windows desktop target', PlatformInfo.isWindows ? 'yes' : 'n/a'),
      _Row('Design shell', '${designWidth.toInt()}×${designHeight.toInt()}'),
      _Row('Arena', '${arenaWidth.toInt()}×${arenaHeight.toInt()}'),
      _Row('Characters', '${characters.length}'),
      _Row('Maps', '${maps.length}'),
      _Row('Modes', '${modes.length}'),
      _Row('Graphics', settings.graphics.name),
      _Row('Shared codebase', 'android + windows'),
    ];

    return Scaffold(
      backgroundColor: SplatikColors.ink,
      appBar: AppBar(
        backgroundColor: SplatikColors.ink2,
        title: const Text('SYSTEM STATUS'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final text = DiagnosticJournal.instance.exportReport(
                graphics: settings.graphics.name,
                muted: settings.muted,
                reducedMotion: settings.reducedMotion,
              );
              await Clipboard.setData(ClipboardData(text: text));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Diagnostics copied')),
                );
              }
            },
            child: const Text('COPY DIAGNOSTICS'),
          ),
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: rows.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          final row = rows[i];
          return DecoratedBox(
            decoration: BoxDecoration(
              color: SplatikColors.ink2,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SplatikColors.ink, width: 2),
            ),
            child: ListTile(
              title: Text(
                row.label,
                style: const TextStyle(
                  color: SplatikColors.cream,
                  fontWeight: FontWeight.w700,
                ),
              ),
              trailing: Text(
                row.value,
                style: const TextStyle(
                  color: SplatikColors.gold,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Row {
  const _Row(this.label, this.value);
  final String label;
  final String value;
}
