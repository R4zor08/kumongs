const fs = require('fs');
const path = 'lib/data/maps.dart';
let s = fs.readFileSync(path,'utf8');
if (!s.includes('asset_paths')) {
  s = s.replace("import 'ids.dart';", "import '../assets/asset_paths.dart';\nimport 'ids.dart';");
}
s = s.replace(/artUrl: 'https:\/\/cdn\.magicpatterns\.com[^']+'/g, (m) => {
  // will replace with MapId-based later - first strip urls
  return m;
});
// Parse each ArenaMap block and replace by MapId enum
const idMap = {
  'seaside-market':'seasideMarket','barangay-plaza':'barangayPlaza','bamboo-forest':'bambooForest',
  'volcanic-island':'volcanicIsland','midnight-fiesta':'midnightFiesta','pirate-harbor':'pirateHarbor',
  'crystal-cavern':'crystalCavern','rice-terrace':'riceTerrace','coconut-beach':'coconutBeach','water-park':'waterPark'
};
// Replace artUrl/arenaUrl lines by looking at preceding MapId.xxx
s = s.replace(/id: MapId\.(\w+),([\s\S]*?)obstacles:/g, (full, id, mid) => {
  mid = mid.replace(/artUrl: '[^']+',/, `artAsset: AssetPaths.mapArt(MapId.${id}),`);
  mid = mid.replace(/arenaUrl: '[^']+',/, `arenaAsset: AssetPaths.mapArena(MapId.${id}),`);
  return `id: MapId.${id},${mid}obstacles:`;
});
fs.writeFileSync(path, s);
console.log('maps updated', (s.match(/artAsset:/g)||[]).length, (s.match(/arenaAsset:/g)||[]).length, (s.match(/artUrl:/g)||[]).length);
