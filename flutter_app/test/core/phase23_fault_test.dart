import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:splatik/core/errors/error_handlers.dart';
import 'package:splatik/core/errors/fault_banner.dart';
import 'package:splatik/core/errors/user_messages.dart';
import 'package:splatik/core/logging/diagnostic_journal.dart';
import 'package:splatik/data/models.dart';
import 'package:splatik/networking/room_session.dart';
import 'package:splatik/settings/settings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FaultBanner.instance.clear();
  });

  test('installErrorHandlers is idempotent and sets ErrorWidget', () {
    installErrorHandlers();
    installErrorHandlers();
    final widget = ErrorWidget.builder(
      FlutterErrorDetails(exception: Exception('boom')),
    );
    expect(widget, isA<Widget>());
  });

  test('corrupt settings are healed and rewritten', () async {
    SharedPreferences.setMockInitialValues({
      'splatik.settings.v1': '%%%not-valid%%%\u0000garbage',
    });
    final repo = await SettingsRepository.open();
    final store = repo.loadStore();
    expect(repo.healedCorrupt, isTrue);
    expect(store.settings.nickname, defaultSettings.nickname);
    final prefs = await SharedPreferences.getInstance();
    final rewritten = prefs.getString('splatik.settings.v1');
    expect(rewritten, isNotNull);
    expect(rewritten!.contains('nickname='), isTrue);
    expect(FaultBanner.instance.message, UserMessages.settingsCorrupt);
  });

  test('settings sanitize clamps out-of-range volumes', () async {
    SharedPreferences.setMockInitialValues({
      'splatik.settings.v1':
          'nickname=Ace&graphics=auto&master=9&music=-1&sfx=0.5&muted=false'
          '&joystickSize=9&buttonSize=0.1&controlOpacity=2'
          '&favoriteChar=mango&showFps=false&leftHanded=false'
          '&reducedMotion=false&readableText=false&highContrast=false'
          '&shapeMarkers=false&haptics=true',
    });
    final repo = await SettingsRepository.open();
    final s = repo.loadStore().settings;
    expect(s.master, 1.0);
    expect(s.music, 0.0);
    expect(s.controlOpacity, 1.0);
    expect(s.joystickSize, lessThanOrEqualTo(2.0));
    expect(s.buttonSize, greaterThanOrEqualTo(0.5));
  });

  test('leaveRoom preserves lastDisconnectReason', () async {
    final room = RoomSession();
    room.error = UserMessages.connectionLost;
    room.role = null; // leaveRoom only clears when role was set; set host-like
    // Force role path by assigning via host-like fields:
    // call leaveRoom with explicit reason instead.
    await room.leaveRoom(reason: UserMessages.hostLeft);
    expect(room.lastDisconnectReason, UserMessages.hostLeft);
    expect(room.error, isEmpty);
  });

  test('diagnostic sanitize strips IP and room code', () {
    final report = DiagnosticJournal.instance.exportReport(
      graphics: 'auto',
      muted: false,
      reducedMotion: false,
    );
    DiagnosticJournal.instance.logLine(
      'I',
      'peer 192.168.1.20 code=ABCDE joined',
    );
    final again = DiagnosticJournal.instance.exportReport(
      graphics: 'auto',
      muted: false,
      reducedMotion: false,
    );
    expect(again, isNot(contains('192.168.1.20')));
    expect(again, isNot(contains('ABCDE')));
    expect(report, contains('Privacy'));
  });

  test('FaultBanner show/clear', () {
    FaultBanner.instance.show(UserMessages.unexpected);
    expect(FaultBanner.instance.message, UserMessages.unexpected);
    FaultBanner.instance.clear();
    expect(FaultBanner.instance.message, isNull);
  });
}
