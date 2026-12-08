import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:splatik/app.dart';
import 'package:splatik/core/routing/app_router.dart';
import 'package:splatik/core/routing/routes.dart';
import 'package:splatik/services/app_services.dart';
import 'package:splatik/ui/logo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    AppServices.debugReset();
    await AppServices.initialize(force: true, preloadAssets: false);
  });

  testWidgets('main menu shows SPLATIK logo and PLAY', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(SplatikApp(router: createAppRouter()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(SplatikLogo), findsOneWidget);
    expect(find.textContaining('PLAY'), findsWidgets);
  });

  testWidgets('PLAY navigates to choose how to play', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final router = createAppRouter();
    await tester.pumpWidget(SplatikApp(router: router));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final play = find.textContaining('PLAY');
    expect(play, findsWidgets);
    await tester.tap(play.first, warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(router.state.matchedLocation, SplatikRoutes.chooseHowToPlay);
    expect(find.textContaining('CHOOSE HOW TO PLAY'), findsWidgets);
  });
}
