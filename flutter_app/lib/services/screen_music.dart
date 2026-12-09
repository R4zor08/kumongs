import 'package:flutter/widgets.dart';

import 'app_services.dart';

/// Starts menu music when a screen mounts (idempotent via [AudioService]).
mixin ScreenMusic<T extends StatefulWidget> on State<T> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppServices.instance.audio.startMusic();
    });
  }
}
