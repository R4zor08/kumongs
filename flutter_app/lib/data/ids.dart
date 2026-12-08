/// Identity enums mirrored from `src/shared/splatik/data.ts`.
library;

enum CharId { mango, tiki, miso, ube }

enum MapId {
  seasideMarket('seaside-market'),
  barangayPlaza('barangay-plaza'),
  bambooForest('bamboo-forest'),
  volcanicIsland('volcanic-island'),
  midnightFiesta('midnight-fiesta'),
  pirateHarbor('pirate-harbor'),
  crystalCavern('crystal-cavern'),
  riceTerrace('rice-terrace'),
  coconutBeach('coconut-beach'),
  waterPark('water-park');

  const MapId(this.wire);
  final String wire;

  static MapId fromWire(String value) => MapId.values.firstWhere(
    (id) => id.wire == value,
    orElse: () => MapId.seasideMarket,
  );
}

enum ModeId {
  tagRush('tag-rush'),
  lastSplash('last-splash'),
  duoDash('duo-dash'),
  onePop('one-pop');

  const ModeId(this.wire);
  final String wire;

  static ModeId fromWire(String value) => ModeId.values.firstWhere(
    (id) => id.wire == value,
    orElse: () => ModeId.tagRush,
  );
}

enum Difficulty { chill, standard, challenge }

enum Competition { single, cup }

enum Team { sun, surf }

enum ObstacleKind {
  stall,
  crate,
  barrel,
  palm,
  planter,
  bamboo,
  rock,
  lantern,
  crystal,
  hut,
  slide,
  umbrella,
  pool,
  fence,
  fountain,
  stage,
}

enum FloorPattern { tiles, planks, grass, stone, sand, pooltile, dirt }

enum EdgeKind { ocean, lava, foliage, cave, night, terrace, water }

enum GraphicsPreset { auto, high, balanced, battery }
