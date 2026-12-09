// SPLATIK content: characters, arenas, modes. Every value here is used by the game.

export type CharId = 'mango' | 'tiki' | 'miso' | 'ube'
export type MapId =
  | 'seaside-market' | 'barangay-plaza' | 'bamboo-forest' | 'volcanic-island' | 'midnight-fiesta'
  | 'pirate-harbor' | 'crystal-cavern' | 'rice-terrace' | 'coconut-beach' | 'water-park'
export type ModeId = 'tag-rush' | 'last-splash' | 'duo-dash' | 'one-pop'
export type Difficulty = 'easy' | 'normal' | 'hard' | 'insane'

/** Accept current ids and legacy chill/standard/challenge from older clients. */
export function parseDifficulty(value: unknown): Difficulty {
  switch (value) {
    case 'easy':
    case 'chill':
      return 'easy'
    case 'normal':
    case 'standard':
      return 'normal'
    case 'hard':
    case 'challenge':
      return 'hard'
    case 'insane':
      return 'insane'
    default:
      return 'normal'
  }
}
export type Competition = 'single' | 'cup'

export interface Character {
  id: CharId
  name: string
  species: string
  color: string
  dark: string
  light: string
  accent: string
  art: string
  stage: string
  trait: string
  /** Real gameplay tuning used by the engine. */
  stats: { speed: number; range: number; fireRate: number; health: number }
  bars: { label: string; value: number }[]
}

export const CHARACTERS: Character[] = [
  {
    id: 'mango', name: 'MANGO', species: 'Golden Gecko',
    color: '#FFB800', dark: '#C86A00', light: '#FFE27A', accent: '#1FB5A5',
    art: 'https://cdn.magicpatterns.com/patterns/generated-images/c5102850-e81c-470e-933c-14afe718c6fd.jpg',
    stage: 'Golden Grove', trait: 'Fastest on his feet. Darts in, splats, darts out.',
    stats: { speed: 310, range: 470, fireRate: 0.26, health: 100 },
    bars: [{ label: 'Speed', value: 5 }, { label: 'Range', value: 3 }, { label: 'Fire rate', value: 3 }, { label: 'Toughness', value: 3 }],
  },
  {
    id: 'tiki', name: 'TIKI', species: 'Tropical Bird',
    color: '#00BFFF', dark: '#0067B8', light: '#8FE6FF', accent: '#FF7900',
    art: 'https://cdn.magicpatterns.com/patterns/generated-images/a1f99d2d-6aab-45e7-bbde-d291837c8684.jpg',
    stage: 'Surf Deck', trait: 'Longest paint range. Picks off rivals from afar.',
    stats: { speed: 280, range: 600, fireRate: 0.3, health: 100 },
    bars: [{ label: 'Speed', value: 4 }, { label: 'Range', value: 5 }, { label: 'Fire rate', value: 2 }, { label: 'Toughness', value: 3 }],
  },
  {
    id: 'miso', name: 'MISO', species: 'Floral Cat',
    color: '#FF529C', dark: '#B5165F', light: '#FFB3D3', accent: '#FFB800',
    art: 'https://cdn.magicpatterns.com/patterns/generated-images/42de8924-4c60-46a7-90f9-90060d4f3244.jpg',
    stage: 'Hibiscus Garden', trait: 'Rapid sprayer. Floods close range with petals of paint.',
    stats: { speed: 290, range: 420, fireRate: 0.18, health: 100 },
    bars: [{ label: 'Speed', value: 4 }, { label: 'Range', value: 2 }, { label: 'Fire rate', value: 5 }, { label: 'Toughness', value: 3 }],
  },
  {
    id: 'ube', name: 'UBE', species: 'Hermit Crab',
    color: '#A855F7', dark: '#5B21B6', light: '#D8B4FE', accent: '#FFB800',
    art: 'https://cdn.magicpatterns.com/patterns/generated-images/8fd81cba-e7bc-4822-aea4-d660be5f707c.jpg',
    stage: 'Crystal Grotto', trait: 'Tough shell. Takes one more hit than anyone else.',
    stats: { speed: 255, range: 480, fireRate: 0.28, health: 125 },
    bars: [{ label: 'Speed', value: 2 }, { label: 'Range', value: 3 }, { label: 'Fire rate', value: 3 }, { label: 'Toughness', value: 5 }],
  },
]

export const charById = (id: string) => CHARACTERS.find((c) => c.id === id) ?? CHARACTERS[0]

export type ObstacleKind = 'stall' | 'crate' | 'barrel' | 'palm' | 'planter' | 'bamboo' | 'rock' | 'lantern' | 'crystal' | 'hut' | 'slide' | 'umbrella' | 'pool' | 'fence' | 'fountain' | 'stage'

export interface ArenaMap {
  id: MapId
  name: string
  description: string
  art: string
  /** Top-down floor painted from the preview art: the source of truth for gameplay. */
  arena: string
  /** Landmarks the preview and the arena share, shown on the map card. */
  landmarks: string[]
  palette: string[]
  floor: string
  floorAlt: string
  pattern: 'tiles' | 'planks' | 'grass' | 'stone' | 'sand' | 'pooltile' | 'dirt'
  edge: string
  edgeKind: 'ocean' | 'lava' | 'foliage' | 'cave' | 'night' | 'terrace' | 'water'
  frame: { main: string; trim: string }
  /** Solid cover in a 1600 × 1000 arena: blocks feet and paint. Rects are x, y, w, h. Terrain lives in terrain.ts. */
  obstacles: { kind: ObstacleKind; x: number; y: number; w: number; h: number }[]
}

const L = (kind: ObstacleKind, x: number, y: number, w: number, h: number) => ({ kind, x, y, w, h })

export const MAPS: ArenaMap[] = [
  {
    id: 'seaside-market', name: 'Seaside Market', description: 'Fruit stalls and striped umbrellas line a sun-baked plaza by the surf. Duck behind crates, then pop out swinging.',
    arena: 'https://cdn.magicpatterns.com/patterns/generated-images/e007ee0b-1951-48c5-80fd-66a6f3e06c28.jpg',
    landmarks: ['Fruit stalls', 'Striped umbrellas', 'Surf edge'], palette: ['#F4B48E', '#16C6D8', '#FFB800', '#3FA34D'],
    art: 'https://cdn.magicpatterns.com/patterns/generated-images/e400398e-1259-493f-9893-e955344f0eb1.jpg',
    floor: '#F4B48E', floorAlt: '#EDA27C', pattern: 'tiles', edge: '#16C6D8', edgeKind: 'ocean',
    frame: { main: '#00BFFF', trim: '#42E0B1' },
    obstacles: [L('stall', 250, 170, 200, 90), L('stall', 1150, 170, 200, 90), L('stall', 290, 580, 190, 90), L('stall', 1120, 580, 190, 90), L('crate', 740, 390, 120, 90), L('planter', 540, 320, 140, 60), L('planter', 920, 620, 140, 60), L('fence', 620, 150, 360, 22), L('barrel', 520, 730, 60, 60), L('barrel', 1020, 730, 60, 60), L('palm', 110, 400, 70, 70), L('palm', 1420, 400, 70, 70)],
  },
  {
    id: 'barangay-plaza', name: 'Barangay Plaza', description: 'Fiesta day in the town square. Bunting overhead, planters everywhere, and a gazebo at the heart of the brawl.',
    arena: 'https://cdn.magicpatterns.com/patterns/generated-images/3bde81f9-66e0-4364-8f0c-8d59b5891c1b.jpg',
    landmarks: ['Fiesta bunting', 'Sun mosaic', 'Gazebo'], palette: ['#E9C9A0', '#D9603B', '#FFB800', '#7FB34A'],
    art: 'https://cdn.magicpatterns.com/patterns/generated-images/6715d3c2-dd29-40c0-9e10-72de3459d4c6.jpg',
    floor: '#E9C9A0', floorAlt: '#D9603B', pattern: 'tiles', edge: '#7FB34A', edgeKind: 'foliage',
    frame: { main: '#FFB800', trim: '#FF529C' },
    obstacles: [L('fountain', 720, 400, 160, 160), L('planter', 470, 250, 140, 60), L('planter', 990, 250, 140, 60), L('planter', 470, 700, 140, 60), L('planter', 990, 700, 140, 60), L('stage', 70, 400, 150, 190), L('fence', 1390, 560, 22, 220), L('crate', 1180, 430, 70, 70)],
  },
  {
    id: 'bamboo-forest', name: 'Bamboo Forest', description: 'Grassy clearings and winding stone paths through bamboo thickets. Perfect for ambushes.',
    arena: 'https://cdn.magicpatterns.com/patterns/generated-images/1952b129-fc7e-4528-851d-88f42940b1fd.jpg',
    landmarks: ['Bamboo thickets', 'Stone path', 'Mossy rocks'], palette: ['#7CC254', '#2F7A3A', '#9A9AA6', '#FFB800'],
    art: 'https://cdn.magicpatterns.com/patterns/generated-images/ec3618aa-4d5e-4502-bf34-8f0a2da502d1.jpg',
    floor: '#7CC254', floorAlt: '#6BB246', pattern: 'grass', edge: '#2F7A3A', edgeKind: 'foliage',
    frame: { main: '#42E0B1', trim: '#2F7A3A' },
    obstacles: [L('rock', 800, 430, 80, 80), L('rock', 1180, 360, 90, 80), L('rock', 120, 580, 80, 70), L('bamboo', 1440, 300, 60, 180), L('bamboo', 1000, 640, 60, 170), L('bamboo', 520, 790, 150, 50)],
  },
  {
    id: 'volcanic-island', name: 'Volcanic Island', description: 'Cracked basalt ringed by bubbling cartoon lava. Hot rocks make great shields.',
    arena: 'https://cdn.magicpatterns.com/patterns/generated-images/cf729ec4-3ce7-454f-9956-3c5ae6f56b53.jpg',
    landmarks: ['Basalt plates', 'Lava ring', 'Hot rocks'], palette: ['#4A3B3F', '#FF7900', '#FFB800', '#2A2226'],
    art: 'https://cdn.magicpatterns.com/patterns/generated-images/f1dafefa-901e-40f3-940a-952ea7989549.jpg',
    floor: '#4A3B3F', floorAlt: '#3D3034', pattern: 'stone', edge: '#FF7900', edgeKind: 'lava',
    frame: { main: '#FF7900', trim: '#FFB800' },
    obstacles: [L('rock', 430, 190, 120, 100), L('rock', 1060, 200, 120, 100), L('rock', 430, 700, 120, 100), L('rock', 1060, 710, 120, 100), L('rock', 560, 470, 80, 70), L('rock', 1020, 400, 80, 70)],
  },
  {
    id: 'midnight-fiesta', name: 'Midnight Fiesta', description: 'A lantern-lit night market buzzing with music. Glowing parols light up every splat.',
    arena: 'https://cdn.magicpatterns.com/patterns/generated-images/9bda0aea-dd04-4192-8c8f-f487cbabacff.jpg',
    landmarks: ['Parol lanterns', 'Night stalls', 'Light pools'], palette: ['#5B4A7A', '#1B1430', '#FFB800', '#FF529C'],
    art: 'https://cdn.magicpatterns.com/patterns/generated-images/9e0cd721-c7e9-4911-894e-3b345d3c8298.jpg',
    floor: '#5B4A7A', floorAlt: '#4E3F6B', pattern: 'stone', edge: '#1B1430', edgeKind: 'night',
    frame: { main: '#A855F7', trim: '#FFB800' },
    obstacles: [L('stage', 680, 300, 240, 130), L('stall', 140, 640, 170, 90), L('stall', 1290, 640, 170, 90), L('lantern', 470, 560, 50, 50), L('lantern', 1080, 560, 50, 50), L('lantern', 470, 260, 50, 50), L('lantern', 1080, 260, 50, 50), L('fence', 240, 450, 220, 22), L('fence', 1140, 450, 220, 22), L('crate', 1160, 800, 60, 60)],
  },
  {
    id: 'pirate-harbor', name: 'Pirate Harbor', description: 'Creaky docks stacked with crates and barrels. Mind the ropes, matey.',
    arena: 'https://cdn.magicpatterns.com/patterns/generated-images/ba116ec3-895c-4137-9ac4-86a9ba7c22d8.jpg',
    landmarks: ['Dock planks', 'Crates & barrels', 'Harbor water'], palette: ['#B07A4A', '#16C6D8', '#8B5A2B', '#E8C48A'],
    art: 'https://cdn.magicpatterns.com/patterns/generated-images/fbe2c61f-2891-46f2-939c-7a6f555ca74d.jpg',
    floor: '#B07A4A', floorAlt: '#9C6A3E', pattern: 'planks', edge: '#16C6D8', edgeKind: 'water',
    frame: { main: '#8B5A2B', trim: '#E8C48A' },
    obstacles: [L('crate', 110, 220, 100, 100), L('barrel', 250, 700, 60, 60), L('crate', 1390, 690, 100, 100), L('barrel', 1290, 240, 60, 60), L('crate', 740, 450, 120, 100), L('barrel', 520, 170, 50, 50), L('barrel', 1030, 790, 50, 50), L('fence', 200, 430, 22, 140), L('fence', 1380, 430, 22, 140)],
  },
  {
    id: 'crystal-cavern', name: 'Crystal Cavern', description: 'Deep under the island, glowing amethyst clusters split the cave into tight lanes.',
    arena: 'https://cdn.magicpatterns.com/patterns/generated-images/31d37936-80bf-4d75-b28e-04636a177f33.jpg',
    landmarks: ['Amethyst clusters', 'Glow pools', 'Cave walls'], palette: ['#3A3148', '#A855F7', '#00BFFF', '#140F1E'],
    art: 'https://cdn.magicpatterns.com/patterns/generated-images/aeab4fc6-a799-4ca4-8808-358ca2442440.jpg',
    floor: '#3A3148', floorAlt: '#332A40', pattern: 'stone', edge: '#140F1E', edgeKind: 'cave',
    frame: { main: '#A855F7', trim: '#00BFFF' },
    obstacles: [L('crystal', 380, 190, 110, 110), L('crystal', 1120, 200, 100, 100), L('crystal', 380, 650, 100, 100), L('crystal', 1110, 660, 110, 110), L('crystal', 730, 420, 140, 160), L('rock', 600, 720, 100, 60), L('rock', 900, 250, 100, 60)],
  },
  {
    id: 'rice-terrace', name: 'Rice Terrace Village', description: 'A dusty village square tucked between emerald terraces. Bamboo huts block the sightlines.',
    arena: 'https://cdn.magicpatterns.com/patterns/generated-images/ba071f94-3e90-4086-b0c5-8f6d1b8fce13.jpg',
    landmarks: ['Bamboo huts', 'Dirt square', 'Terrace steps'], palette: ['#B98654', '#5DAA3C', '#FFB800', '#2F6A8A'],
    art: 'https://cdn.magicpatterns.com/patterns/generated-images/5492c078-dd38-4d69-82f6-a98057688d7d.jpg',
    floor: '#B98654', floorAlt: '#A97848', pattern: 'dirt', edge: '#5DAA3C', edgeKind: 'terrace',
    frame: { main: '#5DAA3C', trim: '#FFB800' },
    obstacles: [L('hut', 300, 170, 170, 150), L('hut', 1130, 690, 170, 150), L('planter', 1060, 230, 150, 70), L('planter', 380, 720, 150, 70), L('barrel', 640, 290, 60, 60), L('barrel', 900, 680, 60, 60), L('fence', 700, 180, 200, 22), L('fence', 700, 800, 200, 22)],
  },
  {
    id: 'coconut-beach', name: 'Coconut Beach Resort', description: 'Warm sand, thatched huts and beach umbrellas. Splat between the coconut palms.',
    arena: 'https://cdn.magicpatterns.com/patterns/generated-images/29091c9e-f6b0-41f2-b09f-c08a418ca265.jpg',
    landmarks: ['Thatched hut', 'Beach umbrellas', 'Coconut palms'], palette: ['#F2D49A', '#16C6D8', '#3FA34D', '#FFB800'],
    art: 'https://cdn.magicpatterns.com/patterns/generated-images/497359bf-8dfb-4576-8352-4196d584df18.jpg',
    floor: '#F2D49A', floorAlt: '#EAC786', pattern: 'sand', edge: '#16C6D8', edgeKind: 'ocean',
    frame: { main: '#FFB800', trim: '#00BFFF' },
    obstacles: [L('hut', 620, 140, 160, 130), L('palm', 440, 620, 80, 80), L('palm', 950, 330, 80, 80), L('umbrella', 250, 750, 110, 110), L('umbrella', 780, 520, 100, 100), L('rock', 640, 790, 90, 70), L('crate', 500, 380, 70, 70), L('palm', 1470, 440, 60, 60)],
  },
  {
    id: 'water-park', name: 'Tropical Water Park', description: 'Slides, pools and slippery blue tiles. Lanes around the pools keep the action moving.',
    arena: 'https://cdn.magicpatterns.com/patterns/generated-images/3b479fe5-2ace-44f9-8f4a-43ca6b888687.jpg',
    landmarks: ['Splash pools', 'Water slides', 'Pool deck'], palette: ['#9AD4F5', '#16A6E8', '#FF529C', '#2F9E44'],
    art: 'https://cdn.magicpatterns.com/patterns/generated-images/3039a30a-d5b7-4583-9881-f15c606e16a1.jpg',
    floor: '#9AD4F5', floorAlt: '#86C7EE', pattern: 'pooltile', edge: '#2F9E44', edgeKind: 'foliage',
    frame: { main: '#00BFFF', trim: '#FF529C' },
    obstacles: [L('slide', 1060, 230, 180, 90), L('slide', 360, 720, 180, 90), L('planter', 560, 580, 110, 70), L('planter', 1000, 340, 110, 70), L('fence', 110, 420, 22, 180), L('fence', 1470, 400, 22, 180), L('umbrella', 1300, 810, 90, 90)],
  },
]

export const mapById = (id: string) => MAPS.find((m) => m.id === id) ?? MAPS[0]

export interface ModeInfo {
  id: ModeId
  name: string
  short: string
  rule: string
  target: number
  color: string
}

export const MODES: ModeInfo[] = [
  { id: 'tag-rush', name: 'Tag Rush', short: 'Free-for-all', rule: 'First to 7 tags. Respawns on.', target: 7, color: '#FFB800' },
  { id: 'last-splash', name: 'Last Splash', short: 'One life each', rule: 'Last one standing wins.', target: 0, color: '#FF529C' },
  { id: 'duo-dash', name: 'Duo Dash', short: 'Sun vs Surf', rule: 'Teams of two. First team to 12 tags.', target: 12, color: '#00BFFF' },
  { id: 'one-pop', name: 'One Pop', short: 'One hit tags', rule: 'Every hit is a tag. First to 7.', target: 7, color: '#42E0B1' },
]
export const modeById = (id: string) => MODES.find((m) => m.id === id) ?? MODES[0]

export const DIFFICULTIES: { id: Difficulty; name: string; blurb: string; color: string }[] = [
  { id: 'easy', name: 'Easy', blurb: 'Slow reactions, simpler bots', color: '#42E0B1' },
  { id: 'normal', name: 'Normal', blurb: 'A fair and balanced fight', color: '#FFB800' },
  { id: 'hard', name: 'Hard', blurb: 'Sharp aim and smarter moves', color: '#FF8A3D' },
  { id: 'insane', name: 'Insane', blurb: 'Fast reactions, ruthless bots', color: '#FF529C' },
]

export const TIPS = [
  'Rolling makes you untouchable for a split second. Roll through a lob!',
  'Out of paint? Refill behind cover. You move slowly while refilling.',
  'Lobs arc over obstacles and splash everyone in the zone.',
  'In Duo Dash, paint never hurts your teammate.',
  'Ube can take five splats. Everyone else goes down in four.',
  'In One Pop, a single splat is a tag. Keep moving!',
]

export interface MatchResult {
  mode: ModeId
  mapId: MapId
  duration: number
  winnerIds: CharId[]
  winnerLabel: string
  playerWon: boolean
  teams?: { sun: number; surf: number }
  rows: { id: CharId; isPlayer: boolean; tags: number; splats: number; shots: number; hits: number; kos: number; team?: 'sun' | 'surf'; place: number }[]
}
