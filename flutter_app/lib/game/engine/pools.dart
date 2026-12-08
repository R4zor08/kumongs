/// Simple object pools for match simulation hot paths.
library;

import 'types.dart';

class ObjectPool<T> {
  ObjectPool(this._create, {this.maxFree = 512});

  final T Function() _create;
  final int maxFree;
  final List<T> _free = [];

  int get freeCount => _free.length;

  T acquire() {
    if (_free.isEmpty) return _create();
    return _free.removeLast();
  }

  void release(T value) {
    // Cap free-list growth across long sessions (Phase 15).
    if (_free.length >= maxFree) return;
    _free.add(value);
  }
}

class EnginePools implements EngineObjectPools {
  final _shots = ObjectPool(Shot.new);
  final _lobs = ObjectPool(Lob.new);
  final _particles = ObjectPool(Particle.new);
  final _floaters = ObjectPool(Floater.new);
  final _paintSplats = ObjectPool(PaintSplat.new);

  @override
  Shot takeShot() => _shots.acquire();

  @override
  void recycleShot(Shot s) => _shots.release(s);

  @override
  Lob takeLob() => _lobs.acquire();

  @override
  void recycleLob(Lob l) => _lobs.release(l);

  @override
  Particle takeParticle() => _particles.acquire();

  @override
  void recycleParticle(Particle p) => _particles.release(p);

  @override
  Floater takeFloater() => _floaters.acquire();

  @override
  void recycleFloater(Floater f) => _floaters.release(f);

  @override
  PaintSplat takePaintSplat() => _paintSplats.acquire();

  @override
  void recyclePaintSplat(PaintSplat s) => _paintSplats.release(s);

  /// Free-list sizes for soak / leak harnesses (Phase 15).
  int get shotFreeCount => _shots.freeCount;
  int get lobFreeCount => _lobs.freeCount;
  int get particleFreeCount => _particles.freeCount;
  int get floaterFreeCount => _floaters.freeCount;
  int get paintFreeCount => _paintSplats.freeCount;
}
