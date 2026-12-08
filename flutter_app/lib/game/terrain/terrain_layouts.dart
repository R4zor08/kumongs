/// Per-map hazard polygons, bridges, decals and spawn points.
/// Source: `src/shared/splatik/terrain.ts`
library;

import '../../data/ids.dart';
import 'terrain_types.dart';

List<double> R(double x, double y, double w, double h) =>
    [x, y, x + w, y, x + w, y + h, x, y + h];

final Map<MapId, TerrainLayout> terrainLayouts = {
  MapId.seasideMarket: TerrainLayout(
    rule: 'Surf along the south shore. Weave between stalls, counters and planters.',
    hazards: [
      Hazard(
        kind: HazardKind.water,
        pts: [
          0, 840, 260, 880, 520, 852, 700, 905, 900, 912, 1100, 862, 1340, 892,
          1600, 850, 1600, 1000, 0, 1000,
        ],
      ),
    ],
    bridges: [
      Bridge(kind: BridgeKind.planks, x: 660, y: 870, w: 280, h: 130, vertical: true),
    ],
    decals: [
      Decal(kind: DecalKind.path, x: 0, y: 440, w: 1600, h: 110),
    ],
    spawns: [
      TerrainPoint(130, 120),
      TerrainPoint(1470, 760),
      TerrainPoint(1470, 120),
      TerrainPoint(130, 760),
    ],
  ),
  MapId.barangayPlaza: TerrainLayout(
    rule: 'Houses hem in the corners. Fight around the fountain and the stage.',
    hazards: [
      Hazard(kind: HazardKind.building, pts: R(0, 0, 300, 170)),
      Hazard(kind: HazardKind.building, pts: R(1300, 0, 300, 170)),
      Hazard(kind: HazardKind.building, pts: R(620, 870, 360, 130)),
    ],
    bridges: [],
    decals: [
      Decal(kind: DecalKind.mosaic, x: 620, y: 300, w: 360, h: 360),
    ],
    spawns: [
      TerrainPoint(390, 100),
      TerrainPoint(1420, 890),
      TerrainPoint(1210, 100),
      TerrainPoint(180, 890),
    ],
  ),
  MapId.bambooForest: TerrainLayout(
    rule: 'Thickets and ponds wall off the clearings. Stick to the trails.',
    hazards: [
      Hazard(
        kind: HazardKind.foliage,
        pts: [0, 0, 1600, 0, 1600, 60, 1300, 92, 1000, 50, 700, 96, 400, 56, 0, 80],
      ),
      Hazard(
        kind: HazardKind.foliage,
        pts: [
          0, 1000, 0, 930, 350, 900, 650, 946, 950, 905, 1250, 950, 1600, 920,
          1600, 1000,
        ],
      ),
      Hazard(
        kind: HazardKind.foliage,
        pts: [250, 200, 420, 170, 470, 300, 400, 420, 280, 400, 220, 300],
      ),
      Hazard(
        kind: HazardKind.foliage,
        pts: [1150, 600, 1330, 580, 1380, 720, 1300, 820, 1180, 790, 1130, 690],
      ),
      Hazard(
        kind: HazardKind.foliage,
        pts: [640, 570, 780, 545, 830, 650, 720, 730, 620, 670],
      ),
      Hazard(
        kind: HazardKind.foliage,
        pts: [890, 200, 1040, 180, 1070, 300, 970, 360, 880, 300],
      ),
      Hazard(
        kind: HazardKind.water,
        pts: [540, 250, 690, 228, 760, 320, 700, 420, 580, 410, 510, 330],
      ),
      Hazard(
        kind: HazardKind.water,
        pts: [290, 650, 420, 630, 465, 720, 380, 790, 285, 745],
      ),
    ],
    bridges: [
      Bridge(kind: BridgeKind.stone, x: 590, y: 300, w: 120, h: 60),
    ],
    decals: [
      Decal(kind: DecalKind.path, x: 120, y: 470, w: 1360, h: 70),
    ],
    spawns: [
      TerrainPoint(120, 170),
      TerrainPoint(1480, 830),
      TerrainPoint(1480, 170),
      TerrainPoint(120, 840),
    ],
  ),
  MapId.volcanicIsland: TerrainLayout(
    rule: 'A lava river splits the island. Three stone bridges are the only way across.',
    hazards: [
      Hazard(
        kind: HazardKind.lava,
        pts: [
          740, 0, 860, 0, 880, 150, 830, 300, 900, 450, 860, 600, 920, 780, 880,
          1000, 760, 1000, 790, 780, 740, 600, 780, 450, 720, 300, 760, 150,
        ],
      ),
      Hazard(
        kind: HazardKind.lava,
        pts: [0, 0, 1600, 0, 1600, 50, 1200, 82, 800, 40, 400, 76, 0, 46],
      ),
      Hazard(
        kind: HazardKind.lava,
        pts: [0, 1000, 1600, 1000, 1600, 950, 1200, 924, 800, 960, 400, 930, 0, 956],
      ),
      Hazard(
        kind: HazardKind.lava,
        pts: [250, 380, 380, 360, 430, 460, 360, 560, 240, 530, 200, 450],
      ),
      Hazard(
        kind: HazardKind.lava,
        pts: [1220, 420, 1350, 400, 1400, 500, 1330, 590, 1210, 570, 1180, 480],
      ),
    ],
    bridges: [
      Bridge(kind: BridgeKind.stone, x: 660, y: 190, w: 330, h: 96),
      Bridge(kind: BridgeKind.stone, x: 660, y: 490, w: 330, h: 96),
      Bridge(kind: BridgeKind.stone, x: 660, y: 790, w: 330, h: 96),
    ],
    decals: [],
    spawns: [
      TerrainPoint(130, 150),
      TerrainPoint(1470, 850),
      TerrainPoint(1470, 150),
      TerrainPoint(130, 850),
    ],
  ),
  MapId.midnightFiesta: TerrainLayout(
    rule: 'Shops box in the street. The dance floor is open ground below the stage.',
    hazards: [
      Hazard(kind: HazardKind.building, pts: R(0, 0, 420, 150)),
      Hazard(kind: HazardKind.building, pts: R(1180, 0, 420, 150)),
      Hazard(kind: HazardKind.building, pts: R(500, 880, 600, 120)),
    ],
    bridges: [],
    decals: [
      Decal(kind: DecalKind.dance, x: 600, y: 500, w: 400, h: 260),
    ],
    spawns: [
      TerrainPoint(100, 250),
      TerrainPoint(1500, 900),
      TerrainPoint(1500, 250),
      TerrainPoint(100, 900),
    ],
  ),
  MapId.pirateHarbor: TerrainLayout(
    rule: 'Open water everywhere. Stay on the wharves, piers and gangways.',
    hazards: [
      Hazard(kind: HazardKind.water, pts: R(0, 0, 1600, 1000)),
    ],
    bridges: [
      Bridge(kind: BridgeKind.planks, x: 60, y: 60, w: 300, h: 880, vertical: true),
      Bridge(kind: BridgeKind.planks, x: 1240, y: 60, w: 300, h: 880, vertical: true),
      Bridge(kind: BridgeKind.planks, x: 360, y: 140, w: 880, h: 92),
      Bridge(kind: BridgeKind.planks, x: 360, y: 770, w: 880, h: 92),
      Bridge(kind: BridgeKind.planks, x: 610, y: 380, w: 380, h: 240),
      Bridge(kind: BridgeKind.planks, x: 755, y: 232, w: 90, h: 148, vertical: true),
      Bridge(kind: BridgeKind.planks, x: 755, y: 620, w: 90, h: 150, vertical: true),
      Bridge(kind: BridgeKind.planks, x: 360, y: 458, w: 250, h: 86),
    ],
    decals: [],
    spawns: [
      TerrainPoint(290, 110),
      TerrainPoint(1310, 890),
      TerrainPoint(1440, 110),
      TerrainPoint(200, 890),
    ],
  ),
  MapId.crystalCavern: TerrainLayout(
    rule: 'Cave walls pinch the lanes and chasms cut the floor. Cross where the rock holds.',
    hazards: [
      Hazard(
        kind: HazardKind.wall,
        pts: [
          0, 0, 1600, 0, 1600, 110, 1350, 142, 1100, 92, 800, 132, 500, 86, 250,
          136, 0, 100,
        ],
      ),
      Hazard(
        kind: HazardKind.wall,
        pts: [
          0, 1000, 1600, 1000, 1600, 890, 1300, 860, 1000, 912, 700, 872, 400,
          916, 0, 880,
        ],
      ),
      Hazard(kind: HazardKind.wall, pts: [0, 380, 120, 400, 160, 500, 110, 620, 0, 640]),
      Hazard(
        kind: HazardKind.wall,
        pts: [1600, 360, 1480, 390, 1440, 500, 1490, 610, 1600, 630],
      ),
      Hazard(kind: HazardKind.chasm, pts: [290, 430, 560, 405, 590, 480, 320, 515]),
      Hazard(kind: HazardKind.chasm, pts: [1030, 515, 1300, 492, 1330, 568, 1060, 595]),
    ],
    bridges: [
      Bridge(kind: BridgeKind.stone, x: 410, y: 390, w: 70, h: 140, vertical: true),
      Bridge(kind: BridgeKind.stone, x: 1150, y: 480, w: 70, h: 140, vertical: true),
    ],
    decals: [],
    spawns: [
      TerrainPoint(210, 220),
      TerrainPoint(1400, 790),
      TerrainPoint(1400, 220),
      TerrainPoint(210, 790),
    ],
  ),
  MapId.riceTerrace: TerrainLayout(
    rule:
        'Paddies drop away on both sides and a canal splits the square. Cross on the footbridges.',
    hazards: [
      Hazard(
        kind: HazardKind.terrace,
        pts: [0, 0, 170, 0, 192, 250, 150, 500, 200, 750, 170, 1000, 0, 1000],
      ),
      Hazard(
        kind: HazardKind.terrace,
        pts: [1600, 0, 1430, 0, 1410, 250, 1450, 500, 1400, 750, 1430, 1000, 1600, 1000],
      ),
      Hazard(
        kind: HazardKind.water,
        pts: [150, 482, 600, 460, 1000, 490, 1450, 466, 1450, 536, 1000, 556, 600, 530, 150, 548],
      ),
    ],
    bridges: [
      Bridge(kind: BridgeKind.planks, x: 360, y: 430, w: 130, h: 150, vertical: true),
      Bridge(kind: BridgeKind.planks, x: 735, y: 440, w: 130, h: 150, vertical: true),
      Bridge(kind: BridgeKind.planks, x: 1110, y: 430, w: 130, h: 150, vertical: true),
    ],
    decals: [],
    spawns: [
      TerrainPoint(260, 90),
      TerrainPoint(1340, 910),
      TerrainPoint(1340, 90),
      TerrainPoint(260, 910),
    ],
  ),
  MapId.coconutBeach: TerrainLayout(
    rule: 'The sea eats the east side. Take the jetty out, or hold the sand by the huts.',
    hazards: [
      Hazard(
        kind: HazardKind.water,
        pts: [
          1250, 0, 1600, 0, 1600, 1000, 900, 1000, 1050, 850, 1180, 650, 1150, 420,
          1300, 200,
        ],
      ),
      Hazard(
        kind: HazardKind.water,
        pts: [150, 330, 330, 310, 385, 430, 300, 520, 150, 500, 100, 420],
      ),
    ],
    bridges: [
      Bridge(kind: BridgeKind.planks, x: 1120, y: 470, w: 330, h: 90),
      Bridge(kind: BridgeKind.planks, x: 1400, y: 400, w: 150, h: 230, vertical: true),
    ],
    decals: [],
    spawns: [
      TerrainPoint(100, 100),
      TerrainPoint(790, 910),
      TerrainPoint(1080, 100),
      TerrainPoint(100, 900),
    ],
  ),
  MapId.waterPark: TerrainLayout(
    rule: 'Pools and a lazy river carve up the deck. Bridges and the pool walkway connect it.',
    hazards: [
      Hazard(kind: HazardKind.water, pts: R(340, 280, 340, 200)),
      Hazard(kind: HazardKind.water, pts: R(920, 520, 340, 200)),
      Hazard(
        kind: HazardKind.water,
        pts: [
          770, 0, 830, 0, 842, 300, 818, 700, 832, 1000, 768, 1000, 758, 700, 782,
          300,
        ],
      ),
    ],
    bridges: [
      Bridge(kind: BridgeKind.planks, x: 690, y: 130, w: 220, h: 90),
      Bridge(kind: BridgeKind.planks, x: 690, y: 450, w: 220, h: 100),
      Bridge(kind: BridgeKind.planks, x: 690, y: 780, w: 220, h: 90),
      Bridge(kind: BridgeKind.stone, x: 480, y: 270, w: 80, h: 220, vertical: true),
    ],
    decals: [],
    spawns: [
      TerrainPoint(150, 150),
      TerrainPoint(1450, 850),
      TerrainPoint(1450, 150),
      TerrainPoint(150, 850),
    ],
  ),
};

TerrainLayout terrainOf(MapId id) => terrainLayouts[id]!;