import 'app_services.dart';

/// Safe UI sound helpers — no-op if services are not ready.
void sfxClick() {
  try {
    AppServices.instance.audio.click();
  } catch (_) {}
}

void sfxConfirm() {
  try {
    AppServices.instance.audio.confirm();
  } catch (_) {}
}
