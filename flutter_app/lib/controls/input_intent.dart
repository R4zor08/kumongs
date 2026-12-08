/// Mirrors `Input` from `engine.ts` for later control wiring.
class InputIntent {
  const InputIntent({
    this.moveX = 0,
    this.moveY = 0,
    this.aim,
    this.aimDist,
    this.firing = false,
    this.roll = false,
    this.lob = false,
    this.refill = false,
  });

  final double moveX;
  final double moveY;
  final double? aim;
  final double? aimDist;
  final bool firing;
  final bool roll;
  final bool lob;
  final bool refill;
}
