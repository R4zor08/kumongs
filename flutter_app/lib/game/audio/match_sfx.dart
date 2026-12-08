import '../../services/audio_service.dart';
import '../../services/haptics.dart';
import '../engine/types.dart';

/// Maps simulation [GameEvent]s to [AudioService] (web `playEvents` parity).
///
/// [GameEvent.win] is intentionally omitted — results screen plays `win()` once
/// to avoid double fanfare (Phase 16).
void playGameEvents(AudioService? audio, List<GameEvent> events) {
  if (audio == null || events.isEmpty) {
    return;
  }
  var shotPlayed = false;
  var splatPlayed = false;
  var tagPlayed = false;
  for (final e in events) {
    switch (e) {
      case GameEvent.shoot:
        if (!shotPlayed) {
          audio.shoot();
          shotPlayed = true;
        }
      case GameEvent.splat:
      case GameEvent.ko:
        if (!splatPlayed) {
          audio.splat();
          splatPlayed = true;
        }
      case GameEvent.hurt:
        audio.hurt();
      case GameEvent.lob:
        audio.lob();
        matchHaptic();
      case GameEvent.roll:
        audio.roll();
        matchHaptic();
      case GameEvent.refill:
        audio.refill();
      case GameEvent.tag:
        if (!tagPlayed) {
          audio.tag();
          tagPlayed = true;
          matchHaptic(heavy: true);
        }
      case GameEvent.win:
        break;
    }
  }
}
