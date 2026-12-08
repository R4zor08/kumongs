const fs = require('fs');
const srcPath = 'c:/Users/Admin/System Apps/kumongs/src/shared/splatik/sheets.ts';
const outPath = 'c:/Users/Admin/System Apps/kumongs/flutter_app/lib/data/sheets.dart';
const src = fs.readFileSync(srcPath, 'utf8');

const start = src.indexOf('export const SHEETS');
const eq = src.indexOf('=', start);
let body = src.slice(eq + 1).trim();
// Drop trailing exports/comments after SHEETS object
const lastBrace = body.lastIndexOf('}');
body = body.slice(0, lastBrace + 1);
const SHEETS = Function(`"use strict"; return (${body});`)();

const paths = {
  mango: [
    ['assets/images/sheets/mango_front.png', 1],
    ['assets/images/sheets/mango_back.jpg', 0.686],
    ['assets/images/sheets/mango_extra.png', 1.347],
  ],
  tiki: [
    ['assets/images/sheets/tiki_front.png', 1],
    ['assets/images/sheets/tiki_back.jpg', 0.643],
    ['assets/images/sheets/tiki_extra.png', 1.228],
  ],
  miso: [
    ['assets/images/sheets/miso_front.png', 1],
    ['assets/images/sheets/miso_back.jpg', 0.725],
    ['assets/images/sheets/miso_extra.png', 1.095],
  ],
  ube: [
    ['assets/images/sheets/ube_front.png', 1],
    ['assets/images/sheets/ube_back.jpg', 0.518],
    ['assets/images/sheets/ube_extra.png', 1.312],
  ],
};

const anims = [
  'idle',
  'run',
  'aim',
  'spray',
  'roll',
  'lob',
  'refill',
  'hit',
  'ko',
  'respawn',
  'victory',
  'defeat',
];

function fr(a) {
  return `FrameRect(${a.join(', ')})`;
}

const out = [];
out.push("import 'ids.dart';");
out.push('');
out.push(
  '/// Frames cut from each character HD animation sheets (ported from sheets.ts).',
);
out.push(
  '/// FrameRect = source, x, y, w, h, anchorX, anchorY. Sources: 0 front, 1 back, 2 extra.',
);
out.push('library;');
out.push('');
out.push(
  'enum AnimName { idle, run, aim, spray, roll, lob, refill, hit, ko, respawn, victory, defeat }',
);
out.push('');
out.push('class FrameRect {');
out.push(
  '  const FrameRect(this.source, this.x, this.y, this.w, this.h, this.anchorX, this.anchorY);',
);
out.push(
  '  final int source; final int x; final int y; final int w; final int h; final int anchorX; final int anchorY;',
);
out.push('}');
out.push('');
out.push('class SheetSource {');
out.push(
  '  const SheetSource({required this.assetPath, required this.scale});',
);
out.push('  final String assetPath; final double scale;');
out.push('}');
out.push('');
out.push('class BackAnims {');
out.push('  const BackAnims({required this.idle, required this.run});');
out.push('  final List<FrameRect> idle; final List<FrameRect> run;');
out.push('}');
out.push('');
out.push('class CharSheets {');
out.push(
  '  const CharSheets({required this.sources, required this.anims, required this.back});',
);
out.push('  final List<SheetSource> sources;');
out.push('  final Map<AnimName, List<FrameRect>> anims;');
out.push('  final BackAnims back;');
out.push('}');
out.push('');
out.push('const Map<CharId, CharSheets> sheets = {');

for (const [id, data] of Object.entries(SHEETS)) {
  out.push(`  CharId.${id}: CharSheets(`);
  out.push('    sources: [');
  for (const [p, s] of paths[id]) {
    out.push(`      SheetSource(assetPath: '${p}', scale: ${s}),`);
  }
  out.push('    ],');
  out.push('    anims: {');
  for (const a of anims) {
    out.push(`      AnimName.${a}: [${data.anims[a].map(fr).join(', ')}],`);
  }
  out.push('    },');
  out.push('    back: BackAnims(');
  out.push(`      idle: [${data.back.idle.map(fr).join(', ')}],`);
  out.push(`      run: [${data.back.run.map(fr).join(', ')}],`);
  out.push('    ),');
  out.push('  ),');
}
out.push('};');
out.push('');
out.push('CharSheets sheetsFor(CharId id) => sheets[id]!;');
out.push('');

fs.writeFileSync(outPath, out.join('\n'));
console.log(
  'Wrote',
  outPath,
  'chars=',
  Object.keys(SHEETS).join(','),
  'lines=',
  out.length,
);
