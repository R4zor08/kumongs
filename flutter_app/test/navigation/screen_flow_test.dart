import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:splatik/app.dart';
import 'package:splatik/core/routing/app_router.dart';
import 'package:splatik/core/routing/routes.dart';
import 'package:splatik/data/ids.dart';
import 'package:splatik/services/app_services.dart';
import 'package:splatik/state/splatik_session.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    AppServices.debugReset();
    await AppServices.initialize(force: true, preloadAssets: false);
  });

  testWidgets('session.go drives router to settings and back', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = createAppRouter();
    await tester.pumpWidget(SplatikApp(router: router));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final session = AppServices.instance.session;
    session.go(SplatikRoutes.settings, back: SplatikRoutes.mainMenu);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(router.state.matchedLocation, SplatikRoutes.settings);
    expect(find.textContaining('SETTINGS'), findsWidgets);

    session.go(session.returnTo);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(router.state.matchedLocation, SplatikRoutes.mainMenu);
  });

  testWidgets('quick-start path reaches live gameplay shell', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = createAppRouter();
    await tester.pumpWidget(SplatikApp(router: router));
    await tester.pump();

    final session = AppServices.instance.session;
    session
      ..setContext(PlayContext.solo)
      ..setCompetition(Competition.single)
      ..playMatch();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(router.state.matchedLocation, SplatikRoutes.gameplay);
    expect(find.text('HEALTH'), findsOneWidget);
    expect(find.textContaining('PHASE 4'), findsNothing);
  });

  testWidgets('lobby and join screens mount with live room UI', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = createAppRouter();
    await tester.pumpWidget(SplatikApp(router: router));
    await tester.pump();

    final session = AppServices.instance.session;
    session
      ..setContext(PlayContext.host)
      ..go(SplatikRoutes.lobby);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(router.state.matchedLocation, SplatikRoutes.lobby);
    expect(find.textContaining('PHASE 7'), findsNothing);
    expect(find.text('YOUR ROOM'), findsWidgets);
    // Join card shows OPENING… until LAN bind completes, then scan hint.
    final joinHint =
        find.textContaining('Scan with a phone camera').evaluate().isNotEmpty ||
        find.textContaining('Opening your room').evaluate().isNotEmpty ||
        find.textContaining('OPENING').evaluate().isNotEmpty;
    expect(joinHint, isTrue);

    session.go(SplatikRoutes.join);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(router.state.matchedLocation, SplatikRoutes.join);
    expect(find.textContaining('JOIN ROOM'), findsWidgets);
  });

  testWidgets('landscape aspect ratios do not throw on main menu', (
    tester,
  ) async {
    for (final size in const [
      Size(1280, 720), // 16:9
      Size(1440, 720), // 18:9
      Size(1600, 720), // ~20:9-ish phone landscape
      Size(1920, 1080),
      Size(2560, 1440),
    ]) {
      AppServices.debugReset();
      await AppServices.initialize(force: true, preloadAssets: false);
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(SplatikApp(router: createAppRouter()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull, reason: 'size $size');
      expect(find.textContaining('PLAY'), findsWidgets, reason: 'size $size');
    }
    await tester.binding.setSurfaceSize(null);
  });
}
