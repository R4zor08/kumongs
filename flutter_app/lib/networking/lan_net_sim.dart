/// Deterministic latency / loss / jitter injector for LAN reliability tests.
library;

import 'dart:async';
import 'dart:math' as math;

/// Delivers messages after simulated network conditions (does not use sockets).
class LanNetSim {
  LanNetSim({this.latencyMs = 0, this.loss = 0, this.jitterMs = 0, int? seed})
    : _rng = math.Random(seed ?? 1);

  /// One-way delay before delivery.
  final int latencyMs;

  /// Probability in `[0, 1]` that a send is dropped.
  final double loss;

  /// Extra uniform delay in `[0, jitterMs]`.
  final int jitterMs;

  final math.Random _rng;
  int sent = 0;
  int delivered = 0;
  int dropped = 0;
  final List<Timer> _pending = [];

  /// Queue [msg] for [onDeliver]. Returns false if dropped by loss model.
  bool send<T>(T msg, void Function(T msg) onDeliver) {
    sent++;
    if (_rng.nextDouble() < loss.clamp(0.0, 1.0)) {
      dropped++;
      return false;
    }
    final extra = jitterMs <= 0 ? 0 : _rng.nextInt(jitterMs + 1);
    final wait = Duration(milliseconds: latencyMs + extra);
    if (wait == Duration.zero) {
      delivered++;
      onDeliver(msg);
      return true;
    }
    late final Timer t;
    t = Timer(wait, () {
      _pending.remove(t);
      delivered++;
      onDeliver(msg);
    });
    _pending.add(t);
    return true;
  }

  void dispose() {
    for (final t in _pending) {
      t.cancel();
    }
    _pending.clear();
  }
}
