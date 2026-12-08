import 'ids.dart';

/// Map-card play hints from `src/shared/splatik/terrain.ts` (rule field only).
String terrainRule(MapId id) => _rules[id] ?? _rules[MapId.seasideMarket]!;

const Map<MapId, String> _rules = {
  MapId.seasideMarket:
      'Surf along the south shore. Weave between stalls, counters and planters.',
  MapId.barangayPlaza:
      'Houses hem in the corners. Fight around the fountain and the stage.',
  MapId.bambooForest:
      'Thickets and ponds wall off the clearings. Stick to the trails.',
  MapId.volcanicIsland:
      'A lava river splits the island. Three stone bridges are the only way across.',
  MapId.midnightFiesta:
      'Shops box in the street. The dance floor is open ground below the stage.',
  MapId.pirateHarbor:
      'Open water everywhere. Stay on the wharves, piers and gangways.',
  MapId.crystalCavern:
      'Cave walls pinch the lanes and chasms cut the floor. Cross where the rock holds.',
  MapId.riceTerrace:
      'Paddies drop away on both sides and a canal splits the square. Cross on the footbridges.',
  MapId.coconutBeach:
      'The sea eats the east side. Take the jetty out, or hold the sand by the huts.',
  MapId.waterPark:
      'Pools and a lazy river carve up the deck. Bridges and the pool walkway connect it.',
};