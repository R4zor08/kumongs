/// Route paths mirroring the original prototype screen graph
/// (`src/gw67ranxf2aJfyHwDHE44D.prototype/index.tsx`).
abstract final class SplatikRoutes {
  static const bootstrap = '/boot';
  static const mainMenu = '/';
  static const chooseHowToPlay = '/mode';
  static const matchSetup = '/setup';
  static const characterSelect = '/characters';
  static const mapSelect = '/maps';
  static const gameplay = '/game';
  static const results = '/results';
  static const lobby = '/lobby';
  static const join = '/join';
  static const cup = '/cup';
  static const settings = '/settings';
  static const system = '/system';
  static const designGallery = '/design';

  /// Original Magic Patterns frame IDs (documentation / parity mapping).
  static const frameIds = <String, String>{
    mainMenu: 'vrFyfaY7w3dXdfSpUtLwh7',
    chooseHowToPlay: 'oBCpPZqTAvg5aNxvQiJ6qn',
    matchSetup: 'u5AAR8gewULcHi14kTX15P',
    characterSelect: 'v6xEixRnbyGHAvzaqczZyZ',
    mapSelect: 'gLBBZH6NcKunao4NcM6WBC',
    gameplay: 'gRU3roHWgVfMrcrvkhRAxb',
    results: 's5rF3wfuysqAed5SWYrAdb',
    lobby: 'x18LzbrhjGRaH94ZY6FYQ7',
    join: 'i5t7uJCTg9JEsfdZXr8raK',
    cup: 'pPJz9M5ySXrdYx7ADtbsqo',
    settings: 'qHJgEpaKpYcC8mpJDMCB3S',
  };
}
