import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'core/errors/fault_banner.dart';
import 'core/theme.dart';

class SplatikApp extends StatelessWidget {
  const SplatikApp({super.key, required this.router});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'SPLATIK',
      debugShowCheckedModeBanner: false,
      theme: buildSplatikTheme(),
      routerConfig: router,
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
