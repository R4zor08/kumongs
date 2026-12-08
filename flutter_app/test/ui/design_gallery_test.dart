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
    SharedPreferences.setMockInitialValues({
      'splatik.settings.v1':
          'nickname=IslandAce&favoriteChar=mango&graphics=auto&showFps=false&master=0.8&music=0.5&sfx=0.8&muted=false&joystickSize=1&buttonSize=1&controlOpacity=0.85&leftHanded=false&reducedMotion=true&readableText=false&highContrast=false&shapeMarkers=true',
    });
    AppServices.debugReset();
    await AppServices.initialize(force: true, preloadAssets: false);
  });

  testWidgets('design gallery route shows logo and characters', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final router = createAppRouter();
    await tester.pumpWidget(SplatikApp(router: router));
    await tester.pump();

    AppServices.instance.session.go(SplatikRoutes.designGallery);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('DESIGN SYSTEM'), findsWidgets);
    expect(find.byType(SplatikLogo), findsOneWidget);
    expect(find.text('MANGO'), findsWidgets);
  });
}
