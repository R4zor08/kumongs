/// Non-PII user-facing copy for recoverable faults (Phase 23).
abstract final class UserMessages {
  static const matchLoadFailed =
      'Couldn’t load this match. Check storage space and try again.';
  static const settingsCorrupt =
      'Settings were reset because the saved file was unreadable.';
  static const settingsUnavailable =
      'Couldn’t open saved settings. Using defaults for this session.';
  static const hostLeft = 'Host left the room.';
  static const connectionLost =
      'Connection lost. Stay on the same Wi‑Fi or hotspot and try again.';
  static const networkUnavailable =
      'No local network address found. Connect to Wi‑Fi or a hotspot first.';
  static const roomBusy = 'Already in a room. Leave before starting another.';
  static const unexpected =
      'Something went wrong. You can return to the menu and keep playing.';
  static const bootFailed =
      'SPLATIK failed to start. Reinstall if this keeps happening.';
}
