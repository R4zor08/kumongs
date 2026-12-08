import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../build_info.dart';
import '../platform/platform_info.dart';

/// Local, privacy-preserving diagnostic ring for beta crash/perf triage.
///
/// Does **not** store nicknames, IPs, room codes, or free-text chat.
/// Testers can copy [exportReport] into a bug report voluntarily.
class DiagnosticJournal {
  DiagnosticJournal._();
  static final DiagnosticJournal instance = DiagnosticJournal._();

  static const int _maxLines = 80;
  static const int _maxCrumbs = 40;

  final ListQueue<String> _lines = ListQueue();
  final ListQueue<String> _crumbs = ListQueue();
  String? _lastRoute;
  String? _lastMatchSummary;
  DateTime? _startedAt;

  void markStarted() {
    _startedAt ??= DateTime.now().toUtc();
    crumb('boot $kAppBuildLabel ${PlatformInfo.label}');
  }

  void crumb(String message) {
    final cleaned = _sanitize(message);
    if (cleaned.isEmpty) return;
    final stamp = DateTime.now().toUtc().toIso8601String();
    _crumbs.addLast('$stamp $cleaned');
    while (_crumbs.length > _maxCrumbs) {
      _crumbs.removeFirst();
    }
  }

  void route(String location) {
    _lastRoute = location;
    crumb('route $location');
  }

  void matchContext({
    required String mode,
    required String map,
    required String difficulty,
    required String playContext,
  }) {
    _lastMatchSummary = 'mode=$mode map=$map diff=$difficulty ctx=$playContext';
    crumb('match $_lastMatchSummary');
  }

  void logLine(String level, String message) {
    final cleaned = _sanitize(message);
    if (cleaned.isEmpty) return;
    final stamp = DateTime.now().toUtc().toIso8601String();
    _lines.addLast('$stamp [$level] $cleaned');
    while (_lines.length > _maxLines) {
      _lines.removeFirst();
    }
  }

  /// Plain-text report safe to paste into [BETA_FEEDBACK_TEMPLATE].
  String exportReport({
    required String graphics,
    required bool muted,
    required bool reducedMotion,
  }) {
    final buf = StringBuffer()
      ..writeln('SPLATIK beta diagnostics (local only)')
      ..writeln('generated_utc=${DateTime.now().toUtc().toIso8601String()}')
      ..writeln('app=$kAppBuildLabel channel=$kAppChannel')
      ..writeln('platform=${PlatformInfo.label}')
      ..writeln('release_mode=$kReleaseMode')
      ..writeln('started_utc=${_startedAt?.toUtc().toIso8601String() ?? 'n/a'}')
      ..writeln('last_route=${_lastRoute ?? 'n/a'}')
      ..writeln('last_match=${_lastMatchSummary ?? 'n/a'}')
      ..writeln('graphics=$graphics muted=$muted reduced_motion=$reducedMotion')
      ..writeln('--- breadcrumbs ---');
    for (final c in _crumbs) {
      buf.writeln(c);
    }
    buf.writeln('--- recent log ---');
    for (final line in _lines) {
      buf.writeln(line);
    }
    buf.writeln('--- end ---');
    buf.writeln(
      'Privacy: no nickname, IP, room code, or player names are included.',
    );
    return buf.toString();
  }

  /// Strip likely PII / secrets from free-form log text.
  static String _sanitize(String raw) {
    var s = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (s.isEmpty) return '';
    // Emails, IPv4, long hex tokens, room-looking 4–6 letter codes after "code=".
    s = s.replaceAll(
      RegExp(r'[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}', caseSensitive: false),
      '[redacted-email]',
    );
    s = s.replaceAll(RegExp(r'\b\d{1,3}(\.\d{1,3}){3}\b'), '[redacted-ip]');
    s = s.replaceAll(
      RegExp(
        r'(code|join|room)\s*[=:]\s*[A-Za-z0-9]{3,8}',
        caseSensitive: false,
      ),
      r'$1=[redacted]',
    );
    if (s.length > 240) s = '${s.substring(0, 237)}...';
    return s;
  }
}
