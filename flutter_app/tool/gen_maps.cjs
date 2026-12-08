const fs = require('fs');
const path = require('path');

const src = fs.readFileSync(
  path.join(__dirname, '../../src/shared/splatik/data.ts'),
  'utf8',
);

function hexToColor(h) {
  return `Color(0xFF${h.replace('#', '').toUpperCase()})`;
}

const mapIdMap = {
  'seaside-market': 'seasideMarket',
  'barangay-plaza': 'barangayPlaza',
  'bamboo-forest': 'bambooForest',
  'volcanic-island': 'volcanicIsland',
  'midnight-fiesta': 'midnightFiesta',
  'pirate-harbor': 'pirateHarbor',
  'crystal-cavern': 'crystalCavern',
  'rice-terrace': 'riceTerrace',
  'coconut-beach': 'coconutBeach',
  'water-park': 'waterPark',
};

const mapsBlock = src.slice(
  src.indexOf('export const MAPS'),
  src.indexOf('export const mapById'),
);
const mapChunks = mapsBlock.split(/\n  \{\n    id: '/).slice(1);

const out = [];
out.push("import 'package:flutter/material.dart';");
out.push('');
out.push("import 'ids.dart';");
out.push("import 'models.dart';");
out.push('');
out.push('Obstacle o(ObstacleKind kind, double x, double y, double w, double h) =>');
out.push('    Obstacle(kind: kind, x: x, y: y, w: w, h: h);');
out.push('');
out.push('/// Source of truth: `src/shared/splatik/data.ts` — MAPS');
out.push('final List<ArenaMap> maps = [');

for (const chunk of mapChunks) {
  const id = chunk.match(/^([^']+)'/)[1];
  const name = chunk.match(/name: '([^']+)'/)[1];
  const description = chunk
    .match(/description: '([^']+)'/)[1]
    .replace(/\\/g, '\\\\')
    .replace(/'/g, "\\'");
  const arena = chunk.match(/arena: '([^']+)'/)[1];
  const art = chunk.match(/\n    art: '([^']+)'/)[1];
  const lm = chunk
    .match(/landmarks: \[([^\]]+)\]/)[1]
    .split(',')
    .map((s) => s.trim().replace(/'/g, ''))
    .filter(Boolean);
  const palette = chunk
    .match(/palette: \[([^\]]+)\]/)[1]
    .split(',')
    .map((s) => s.trim().replace(/'/g, ''));
  const floor = chunk.match(/floor: '([^']+)'/)[1];
  const floorAlt = chunk.match(/floorAlt: '([^']+)'/)[1];
  const pattern = chunk.match(/pattern: '([^']+)'/)[1];
  const edge = chunk.match(/edge: '([^']+)'/)[1];
  const edgeKind = chunk.match(/edgeKind: '([^']+)'/)[1];
  const frameMain = chunk.match(/frame: \{ main: '([^']+)'/)[1];
  const frameTrim = chunk.match(/trim: '([^']+)'/)[1];
  const obs = [...chunk.matchAll(/L\('([a-z]+)',\s*(\d+),\s*(\d+),\s*(\d+),\s*(\d+)\)/g)];

  out.push('  ArenaMap(');
  out.push(`    id: MapId.${mapIdMap[id]},`);
  out.push(`    name: '${name}',`);
  out.push(`    description: '${description}',`);
  out.push(`    artUrl: '${art}',`);
  out.push(`    arenaUrl: '${arena}',`);
  out.push(`    landmarks: [${lm.map((x) => `'${x}'`).join(', ')}],`);
  out.push(`    palette: [${palette.map(hexToColor).join(', ')}],`);
  out.push(`    floor: ${hexToColor(floor)},`);
  out.push(`    floorAlt: ${hexToColor(floorAlt)},`);
  out.push(`    pattern: FloorPattern.${pattern},`);
  out.push(`    edge: ${hexToColor(edge)},`);
  out.push(`    edgeKind: EdgeKind.${edgeKind},`);
  out.push(
    `    frame: ArenaFrame(main: ${hexToColor(frameMain)}, trim: ${hexToColor(frameTrim)}),`,
  );
  out.push('    obstacles: [');
  for (const [, k, x, y, w, h] of obs) {
    out.push(`      o(ObstacleKind.${k}, ${x}, ${y}, ${w}, ${h}),`);
  }
  out.push('    ],');
  out.push('  ),');
}
out.push('];');
out.push('');
out.push('ArenaMap mapById(MapId id) =>');
out.push('    maps.firstWhere((m) => m.id == id, orElse: () => maps.first);');
out.push('');

const dest = path.join(__dirname, '../lib/data/maps.dart');
fs.writeFileSync(dest, out.join('\n'));
console.log('Wrote', mapChunks.length, 'maps to', dest);
