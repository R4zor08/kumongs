import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:splatik/app.dart';
import 'package:splatik/core/errors/error_handlers.dart';
import 'package:splatik/core/routing/app_router.dart';
import 'package:splatik/services/app_services.dart';

/// Device/desktop boot smoke (Phase 24+).
/// Uses flutter_test bindings so release Android builds are not forced to
/// register the integration_test plugin (Flutter 3.47 classpath break).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    AppServices.debugReset();
    installErrorHandlers();
    await AppServices.initialize(force: true, preloadAssets: false);
  });

  tearDown(AppServices.debugReset);

  testWidgets('app router shell mounts main menu branding', (tester) async {
    final router = createAppRouter();
    await tester.pumpWidget(SplatikApp(router: router));
    // Avoid pumpAndSettle — menu music / ticker can keep the tree "busy".
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('PLAY'), findsWidgets);
  });
}
