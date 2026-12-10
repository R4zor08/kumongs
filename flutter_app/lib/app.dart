import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'core/errors/fault_banner.dart';
import 'core/platform/display_config.dart';
import 'core/theme.dart';
import 'services/app_services.dart';

class SplatikApp extends StatefulWidget {
  const SplatikApp({super.key, required this.router});

  final GoRouter router;

  @override
  State<SplatikApp> createState() => _SplatikAppState();
}

class _SplatikAppState extends State<SplatikApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        unawaited(reapplyImmersiveDisplay());
        if (AppServices.isInitialized) {
          AppServices.instance.audio.resumeAll();
        }
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        if (AppServices.isInitialized) {
          AppServices.instance.audio.pauseAll();
        }
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'SPLATIK',
      debugShowCheckedModeBanner: false,
      theme: buildSplatikTheme(),
      routerConfig: widget.router,
      builder: (context, child) {
        return ListenableBuilder(
          listenable: FaultBanner.instance,
          builder: (context, _) {
            final msg = FaultBanner.instance.message;
            return Stack(
              fit: StackFit.expand,
              children: [
                child ?? const SizedBox.shrink(),
                if (msg != null)
                  Positioned(
                    left: 16,
                    right: 16,
                    top: MediaQuery.paddingOf(context).top + 12,
                    child: Material(
                      color: const Color(0xEE3A2448),
                      elevation: 6,
                      borderRadius: BorderRadius.circular(14),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                msg,
                                style: const TextStyle(
                                  color: Color(0xFFFFF6E8),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Dismiss',
                              onPressed: FaultBanner.instance.clear,
                              icon: const Icon(
                                Icons.close,
                                color: Color(0xFFFFF6E8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
