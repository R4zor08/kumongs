/// Lightweight in-match / soak timing sampler (no fabricated FPS claims).
library;

import 'dart:math' as math;

class PerfSample {
  const PerfSample({
    required this.count,
    required this.avgMs,
    required this.p95Ms,
    required this.p99Ms,
    required this.maxMs,
  });

  final int count;
  final double avgMs;
  final double p95Ms;
  final double p99Ms;
  final double maxMs;
}

/// Ring buffer of frame / step durations in milliseconds.
class PerfSampler {
  PerfSampler({this.capacity = 4096});

  final int capacity;
  final List<double> _ms = [];
  int _writes = 0;

  int get samples => _writes;
  int get retained => _ms.length;

  void clear() {
    _ms.clear();
    _writes = 0;
  }

  void recordMs(double ms) {
    if (ms < 0 || ms.isNaN) return;
    _writes++;
    if (_ms.length < capacity) {
      _ms.add(ms);
    } else {
      _ms[_writes % capacity] = ms;
    }
  }

  void recordStopwatch(Stopwatch sw) {
    recordMs(sw.elapsedMicroseconds / 1000.0);
  }

  PerfSample summarize() {
    if (_ms.isEmpty) {
      return const PerfSample(count: 0, avgMs: 0, p95Ms: 0, p99Ms: 0, maxMs: 0);
    }
    final sorted = List<double>.from(_ms)..sort();
    final n = sorted.length;
    var sum = 0.0;
    for (final v in sorted) {
      sum += v;
    }
    return PerfSample(
      count: _writes,
      avgMs: sum / n,
      p95Ms: _percentile(sorted, 0.95),
      p99Ms: _percentile(sorted, 0.99),
      maxMs: sorted.last,
    );
  }

  static double _percentile(List<double> sortedAsc, double p) {
    if (sortedAsc.isEmpty) return 0;
    final idx = ((sortedAsc.length - 1) * p).floor().clamp(
      0,
      sortedAsc.length - 1,
    );
    return sortedAsc[idx];
  }
}

/// Runs [body] [iterations] times and returns timing stats (sim/unit tests).
PerfSample measureIterations({
  required int iterations,
  required void Function() body,
}) {
  final sampler = PerfSampler(capacity: math.max(iterations, 64));
  final sw = Stopwatch();
  for (var i = 0; i < iterations; i++) {
    sw
      ..reset()
      ..start();
    body();
    sw.stop();
    sampler.recordStopwatch(sw);
  }
  return sampler.summarize();
}
