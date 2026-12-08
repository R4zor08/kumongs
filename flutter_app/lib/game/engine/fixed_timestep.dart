/// Fixed-timestep accumulator for deterministic simulation vs display rate.
library;

class FixedTimestep {
  FixedTimestep({this.dtFixed = 1 / 60, this.maxSteps = 5});

  final double dtFixed;

  /// Max sim steps per rendered frame (prevents spiral-of-death after stalls).
  int maxSteps;
  double accumulator = 0;

  /// Interpolation factor in `[0, 1)` between the last fixed step and the next.
  double alpha = 0;

  /// Advances wall-clock time [dtWall] and invokes [onStep] with [dtFixed] repeatedly.
  void advance(double dtWall, void Function(double dtFixed) onStep) {
    accumulator += dtWall;
    final steps = maxSteps < 1 ? 1 : maxSteps;
    final cap = dtFixed * steps;
    if (accumulator > cap) accumulator = cap;
    while (accumulator >= dtFixed) {
      onStep(dtFixed);
      accumulator -= dtFixed;
    }
    alpha = dtFixed > 0 ? accumulator / dtFixed : 0;
  }

  void reset() {
    accumulator = 0;
    alpha = 0;
  }
}
