import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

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
    );
  }
}
