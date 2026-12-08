// Frames cut from each character HD animation sheets (ported from sheets.ts).
// FrameRect = source, x, y, w, h, anchorX, anchorY. Sources: 0 front, 1 back, 2 extra.
import 'ids.dart';

enum AnimName {
  idle,
  run,
  aim,
  spray,
  roll,
  lob,
  refill,
  hit,
  ko,
  respawn,
  victory,
  defeat,
}

class FrameRect {
  const FrameRect(
    this.source,
    this.x,
    this.y,
    this.w,
    this.h,
    this.anchorX,
    this.anchorY,
  );
  final int source;
  final int x;
  final int y;
  final int w;
  final int h;
  final int anchorX;
  final int anchorY;
}

class SheetSource {
  const SheetSource({required this.assetPath, required this.scale});
  final String assetPath;
  final double scale;
}

class BackAnims {
  const BackAnims({required this.idle, required this.run});
  final List<FrameRect> idle;
  final List<FrameRect> run;
}

class CharSheets {
  const CharSheets({
    required this.sources,
    required this.anims,
    required this.back,
  });
  final List<SheetSource> sources;
  final Map<AnimName, List<FrameRect>> anims;
  final BackAnims back;
}

const Map<CharId, CharSheets> sheets = {
  CharId.mango: CharSheets(
    sources: [
      SheetSource(assetPath: 'assets/images/sheets/mango_front.png', scale: 1),
      SheetSource(
        assetPath: 'assets/images/sheets/mango_back.jpg',
        scale: 0.686,
      ),
      SheetSource(
        assetPath: 'assets/images/sheets/mango_extra.png',
        scale: 1.347,
      ),
    ],
    anims: {
      AnimName.idle: [
        FrameRect(0, 25, 13, 130, 132, 62, 127),
        FrameRect(0, 172, 17, 120, 128, 56, 123),
        FrameRect(0, 311, 9, 118, 131, 58, 126),
        FrameRect(0, 447, 9, 117, 132, 55, 127),
        FrameRect(0, 583, 13, 118, 128, 56, 123),
        FrameRect(0, 717, 18, 117, 125, 59, 120),
        FrameRect(0, 852, 16, 116, 126, 57, 121),
        FrameRect(0, 987, 15, 118, 126, 54, 121),
      ],
      AnimName.run: [
        FrameRect(0, 26, 163, 117, 116, 55, 111),
        FrameRect(0, 166, 166, 124, 113, 53, 108),
        FrameRect(0, 308, 160, 118, 115, 41, 110),
        FrameRect(0, 447, 162, 115, 116, 52, 111),
        FrameRect(0, 580, 160, 121, 115, 57, 110),
        FrameRect(0, 725, 162, 116, 112, 58, 107),
        FrameRect(0, 868, 160, 116, 110, 54, 105),
        FrameRect(0, 1002, 161, 114, 113, 56, 108),
      ],
      AnimName.aim: [
        FrameRect(0, 40, 301, 124, 127, 56, 122),
        FrameRect(0, 206, 302, 136, 125, 61, 120),
        FrameRect(0, 385, 303, 133, 123, 60, 118),
        FrameRect(0, 567, 302, 146, 120, 60, 115),
        FrameRect(0, 750, 304, 138, 119, 58, 114),
        FrameRect(0, 942, 300, 136, 128, 61, 123),
      ],
      AnimName.spray: [
        FrameRect(0, 20, 447, 120, 118, 54, 113),
        FrameRect(0, 165, 447, 127, 118, 54, 113),
        FrameRect(0, 322, 448, 133, 118, 49, 113),
        FrameRect(0, 477, 448, 153, 117, 50, 112),
        FrameRect(0, 647, 448, 160, 117, 46, 112),
        FrameRect(0, 812, 448, 160, 118, 45, 113),
        FrameRect(0, 978, 448, 113, 118, 46, 113),
      ],
      AnimName.roll: [
        FrameRect(0, 24, 595, 116, 108, 50, 103),
        FrameRect(0, 166, 591, 113, 111, 50, 106),
        FrameRect(0, 311, 590, 112, 109, 54, 104),
        FrameRect(0, 445, 587, 112, 110, 58, 105),
        FrameRect(0, 583, 587, 105, 111, 56, 106),
        FrameRect(0, 715, 594, 116, 104, 49, 99),
        FrameRect(0, 857, 595, 107, 101, 49, 96),
        FrameRect(0, 991, 593, 109, 106, 59, 101),
      ],
      AnimName.lob: [
        FrameRect(2, 67, 428, 85, 78, 37, 73),
        FrameRect(2, 275, 431, 90, 75, 34, 70),
        FrameRect(2, 474, 433, 99, 73, 37, 68),
        FrameRect(2, 688, 430, 128, 76, 31, 71),
        FrameRect(2, 905, 432, 96, 74, 36, 69),
      ],
      AnimName.refill: [
        FrameRect(2, 66, 506, 78, 77, 38, 72),
        FrameRect(2, 273, 508, 79, 76, 39, 71),
        FrameRect(2, 482, 504, 81, 78, 42, 73),
        FrameRect(2, 688, 503, 84, 81, 44, 76),
        FrameRect(2, 895, 505, 83, 79, 37, 74),
      ],
      AnimName.hit: [
        FrameRect(0, 52, 726, 113, 117, 53, 112),
        FrameRect(0, 226, 715, 118, 126, 59, 121),
        FrameRect(0, 400, 722, 121, 123, 56, 118),
        FrameRect(0, 559, 710, 143, 114, 83, 109),
        FrameRect(0, 748, 738, 134, 103, 68, 98),
        FrameRect(0, 929, 734, 140, 109, 64, 104),
      ],
      AnimName.ko: [
        FrameRect(0, 44, 852, 115, 123, 52, 118),
        FrameRect(0, 217, 859, 117, 114, 64, 109),
        FrameRect(0, 390, 872, 135, 99, 78, 94),
        FrameRect(0, 572, 905, 139, 64, 75, 59),
        FrameRect(0, 747, 877, 142, 93, 70, 88),
        FrameRect(0, 924, 870, 152, 95, 75, 90),
      ],
      AnimName.respawn: [
        FrameRect(0, 30, 1027, 137, 57, 75, 52),
        FrameRect(0, 194, 1028, 121, 57, 63, 52),
        FrameRect(0, 338, 1028, 119, 66, 61, 61),
        FrameRect(0, 485, 1000, 113, 98, 56, 93),
        FrameRect(0, 638, 983, 118, 117, 59, 112),
        FrameRect(0, 785, 989, 127, 111, 58, 106),
        FrameRect(0, 948, 988, 129, 115, 57, 110),
      ],
      AnimName.victory: [
        FrameRect(0, 33, 1124, 117, 115, 55, 110),
        FrameRect(0, 212, 1109, 136, 136, 54, 131),
        FrameRect(0, 398, 1109, 124, 117, 49, 112),
        FrameRect(0, 577, 1101, 116, 115, 47, 110),
        FrameRect(0, 750, 1128, 142, 118, 57, 113),
        FrameRect(0, 935, 1129, 143, 117, 57, 112),
      ],
      AnimName.defeat: [
        FrameRect(0, 39, 1266, 113, 118, 54, 113),
        FrameRect(0, 208, 1269, 116, 118, 59, 113),
        FrameRect(0, 379, 1259, 119, 127, 54, 122),
        FrameRect(0, 543, 1277, 117, 108, 51, 103),
        FrameRect(0, 728, 1304, 148, 80, 78, 75),
        FrameRect(0, 909, 1302, 152, 80, 76, 75),
      ],
    },
    back: BackAnims(
      idle: [
        FrameRect(1, 215, 101, 135, 211, 72, 206),
        FrameRect(1, 508, 99, 135, 212, 75, 207),
        FrameRect(1, 763, 103, 134, 206, 77, 201),
        FrameRect(1, 1010, 103, 134, 207, 77, 202),
      ],
      run: [
        FrameRect(1, 67, 445, 139, 212, 77, 207),
        FrameRect(1, 289, 444, 141, 207, 78, 202),
        FrameRect(1, 515, 437, 137, 227, 77, 222),
        FrameRect(1, 736, 438, 122, 223, 73, 218),
        FrameRect(1, 943, 447, 158, 209, 63, 204),
        FrameRect(1, 1184, 448, 134, 215, 51, 210),
      ],
    ),
  ),
  CharId.tiki: CharSheets(
    sources: [
      SheetSource(assetPath: 'assets/images/sheets/tiki_front.png', scale: 1),
      SheetSource(
        assetPath: 'assets/images/sheets/tiki_back.jpg',
        scale: 0.643,
      ),
      SheetSource(
        assetPath: 'assets/images/sheets/tiki_extra.png',
        scale: 1.228,
      ),
    ],
    anims: {
      AnimName.idle: [
        FrameRect(0, 69, 8, 113, 131, 58, 126),
        FrameRect(0, 208, 16, 110, 121, 56, 116),
        FrameRect(0, 340, 8, 107, 130, 52, 125),
        FrameRect(0, 462, 7, 114, 120, 51, 115),
        FrameRect(0, 589, 16, 111, 120, 55, 115),
        FrameRect(0, 720, 17, 109, 119, 56, 114),
        FrameRect(0, 849, 13, 106, 123, 55, 118),
        FrameRect(0, 977, 16, 111, 120, 54, 115),
      ],
      AnimName.run: [
        FrameRect(0, 69, 150, 134, 120, 67, 115),
        FrameRect(0, 236, 152, 133, 115, 67, 110),
        FrameRect(0, 405, 150, 135, 128, 62, 123),
        FrameRect(0, 578, 151, 133, 123, 58, 118),
        FrameRect(0, 742, 150, 136, 124, 68, 119),
        FrameRect(0, 926, 150, 136, 119, 69, 114),
      ],
      AnimName.aim: [
        FrameRect(0, 61, 295, 121, 128, 62, 123),
        FrameRect(0, 230, 294, 127, 128, 62, 123),
        FrameRect(0, 400, 294, 132, 124, 65, 119),
        FrameRect(0, 573, 290, 133, 127, 59, 122),
        FrameRect(0, 741, 290, 142, 126, 57, 121),
        FrameRect(0, 919, 292, 147, 127, 59, 122),
      ],
      AnimName.spray: [
        FrameRect(0, 39, 438, 108, 114, 54, 109),
        FrameRect(0, 163, 436, 113, 115, 53, 110),
        FrameRect(0, 292, 437, 118, 113, 49, 108),
        FrameRect(0, 419, 440, 135, 110, 52, 105),
        FrameRect(0, 549, 437, 136, 111, 53, 106),
        FrameRect(0, 686, 440, 139, 107, 57, 102),
        FrameRect(0, 820, 439, 122, 108, 57, 103),
        FrameRect(0, 960, 441, 115, 112, 54, 107),
      ],
      AnimName.roll: [
        FrameRect(0, 30, 571, 122, 116, 61, 111),
        FrameRect(0, 173, 574, 121, 111, 67, 106),
        FrameRect(0, 315, 566, 110, 111, 58, 106),
        FrameRect(0, 438, 567, 129, 121, 68, 116),
        FrameRect(0, 579, 581, 125, 105, 72, 100),
        FrameRect(0, 716, 579, 119, 110, 66, 105),
        FrameRect(0, 850, 572, 116, 120, 57, 115),
        FrameRect(0, 982, 572, 112, 119, 57, 114),
      ],
      AnimName.lob: [
        FrameRect(2, 80, 459, 99, 84, 49, 79),
        FrameRect(2, 334, 458, 105, 83, 44, 78),
        FrameRect(2, 574, 459, 114, 81, 42, 76),
        FrameRect(2, 829, 464, 156, 78, 46, 73),
        FrameRect(2, 1088, 463, 152, 80, 49, 75),
        FrameRect(2, 1348, 462, 103, 80, 52, 75),
      ],
      AnimName.refill: [
        FrameRect(2, 74, 541, 110, 85, 50, 80),
        FrameRect(2, 320, 540, 109, 85, 61, 80),
        FrameRect(2, 575, 541, 112, 85, 65, 80),
        FrameRect(2, 831, 541, 115, 84, 57, 79),
        FrameRect(2, 1086, 542, 116, 83, 56, 78),
        FrameRect(2, 1341, 542, 118, 83, 54, 78),
      ],
      AnimName.hit: [
        FrameRect(0, 80, 712, 127, 120, 63, 115),
        FrameRect(0, 239, 701, 131, 129, 73, 124),
        FrameRect(0, 390, 710, 143, 122, 78, 117),
        FrameRect(0, 562, 713, 135, 108, 69, 103),
        FrameRect(0, 733, 706, 133, 126, 68, 121),
        FrameRect(0, 917, 709, 135, 123, 65, 118),
      ],
      AnimName.ko: [
        FrameRect(0, 65, 837, 140, 121, 65, 116),
        FrameRect(0, 231, 844, 133, 111, 76, 106),
        FrameRect(0, 391, 866, 142, 90, 76, 85),
        FrameRect(0, 566, 858, 136, 101, 69, 96),
        FrameRect(0, 735, 863, 149, 100, 76, 95),
        FrameRect(0, 908, 876, 143, 88, 73, 83),
      ],
      AnimName.respawn: [
        FrameRect(0, 80, 1025, 111, 70, 55, 65),
        FrameRect(0, 248, 998, 108, 98, 54, 93),
        FrameRect(0, 414, 996, 110, 101, 55, 96),
        FrameRect(0, 581, 999, 122, 99, 59, 94),
        FrameRect(0, 756, 995, 122, 107, 63, 102),
        FrameRect(0, 926, 976, 129, 124, 55, 119),
      ],
      AnimName.victory: [
        FrameRect(0, 61, 1118, 117, 120, 56, 115),
        FrameRect(0, 228, 1121, 123, 116, 57, 111),
        FrameRect(0, 390, 1119, 139, 114, 66, 109),
        FrameRect(0, 549, 1117, 154, 112, 79, 107),
        FrameRect(0, 720, 1115, 160, 121, 86, 116),
        FrameRect(0, 895, 1115, 172, 122, 91, 117),
      ],
      AnimName.defeat: [
        FrameRect(0, 67, 1259, 114, 128, 57, 123),
        FrameRect(0, 233, 1262, 112, 124, 54, 119),
        FrameRect(0, 398, 1263, 114, 123, 49, 118),
        FrameRect(0, 567, 1265, 122, 122, 48, 117),
        FrameRect(0, 739, 1266, 112, 122, 52, 117),
        FrameRect(0, 909, 1265, 147, 123, 59, 118),
      ],
    },
    back: BackAnims(
      idle: [
        FrameRect(1, 262, 131, 155, 193, 93, 188),
        FrameRect(1, 494, 131, 155, 192, 92, 187),
        FrameRect(1, 730, 131, 154, 193, 92, 188),
        FrameRect(1, 955, 131, 156, 193, 93, 188),
      ],
      run: [
        FrameRect(1, 62, 423, 125, 192, 60, 187),
        FrameRect(1, 217, 423, 131, 191, 70, 186),
        FrameRect(1, 386, 423, 124, 194, 59, 189),
        FrameRect(1, 541, 423, 131, 191, 67, 186),
        FrameRect(1, 696, 423, 136, 185, 70, 180),
        FrameRect(1, 857, 423, 136, 193, 74, 188),
        FrameRect(1, 1032, 423, 124, 188, 56, 183),
        FrameRect(1, 1194, 423, 123, 187, 54, 182),
      ],
    ),
  ),
  CharId.miso: CharSheets(
    sources: [
      SheetSource(assetPath: 'assets/images/sheets/miso_front.png', scale: 1),
      SheetSource(
        assetPath: 'assets/images/sheets/miso_back.jpg',
        scale: 0.725,
      ),
      SheetSource(
        assetPath: 'assets/images/sheets/miso_extra.png',
        scale: 1.095,
      ),
    ],
    anims: {
      AnimName.idle: [
        FrameRect(0, 29, 11, 143, 135, 70, 130),
        FrameRect(0, 188, 10, 139, 136, 68, 131),
        FrameRect(0, 341, 11, 138, 134, 66, 129),
        FrameRect(0, 493, 10, 137, 135, 62, 130),
        FrameRect(0, 644, 10, 136, 135, 61, 130),
        FrameRect(0, 798, 10, 135, 135, 60, 130),
        FrameRect(0, 948, 11, 141, 135, 67, 130),
      ],
      AnimName.run: [
        FrameRect(0, 29, 170, 136, 123, 70, 118),
        FrameRect(0, 178, 168, 125, 126, 56, 121),
        FrameRect(0, 317, 167, 125, 121, 64, 116),
        FrameRect(0, 458, 172, 124, 118, 69, 113),
        FrameRect(0, 599, 173, 121, 118, 60, 113),
        FrameRect(0, 730, 175, 119, 118, 60, 113),
        FrameRect(0, 862, 174, 115, 113, 61, 108),
        FrameRect(0, 991, 175, 113, 109, 55, 104),
      ],
      AnimName.aim: [
        FrameRect(0, 31, 315, 127, 117, 57, 112),
        FrameRect(0, 179, 314, 119, 117, 57, 112),
        FrameRect(0, 313, 316, 118, 112, 55, 107),
        FrameRect(0, 445, 315, 120, 112, 55, 107),
        FrameRect(0, 578, 315, 121, 114, 55, 109),
        FrameRect(0, 715, 315, 115, 113, 50, 108),
        FrameRect(0, 847, 315, 108, 114, 53, 109),
        FrameRect(0, 971, 315, 116, 115, 56, 110),
      ],
      AnimName.spray: [
        FrameRect(0, 24, 448, 121, 116, 55, 111),
        FrameRect(0, 164, 450, 137, 112, 56, 107),
        FrameRect(0, 306, 452, 137, 111, 50, 106),
        FrameRect(0, 445, 452, 138, 112, 45, 107),
        FrameRect(0, 580, 452, 96, 112, 48, 107),
        FrameRect(0, 678, 451, 136, 113, 89, 108),
        FrameRect(0, 812, 449, 151, 114, 87, 109),
        FrameRect(0, 981, 449, 116, 116, 51, 111),
      ],
      AnimName.roll: [
        FrameRect(0, 50, 593, 118, 104, 62, 99),
        FrameRect(0, 232, 580, 112, 105, 62, 100),
        FrameRect(0, 397, 579, 130, 112, 71, 107),
        FrameRect(0, 573, 579, 129, 109, 69, 104),
        FrameRect(0, 742, 589, 137, 102, 71, 97),
        FrameRect(0, 933, 585, 127, 112, 66, 107),
      ],
      AnimName.lob: [
        FrameRect(2, 7, 532, 114, 109, 48, 104),
        FrameRect(2, 126, 532, 109, 109, 51, 104),
        FrameRect(2, 262, 536, 111, 105, 49, 100),
        FrameRect(2, 384, 534, 147, 106, 42, 101),
        FrameRect(2, 524, 535, 156, 105, 43, 100),
      ],
      AnimName.refill: [
        FrameRect(2, 713, 531, 108, 109, 59, 104),
        FrameRect(2, 823, 533, 107, 107, 61, 102),
        FrameRect(2, 933, 532, 105, 106, 60, 101),
        FrameRect(2, 1046, 531, 106, 108, 57, 103),
        FrameRect(2, 1155, 525, 107, 114, 61, 109),
        FrameRect(2, 1274, 524, 107, 114, 58, 109),
        FrameRect(2, 1388, 526, 107, 112, 51, 107),
      ],
      AnimName.hit: [
        FrameRect(0, 32, 717, 120, 121, 55, 116),
        FrameRect(0, 199, 698, 123, 140, 55, 135),
        FrameRect(0, 372, 715, 133, 123, 66, 118),
        FrameRect(0, 560, 711, 141, 128, 65, 123),
        FrameRect(0, 748, 724, 146, 115, 66, 110),
        FrameRect(0, 950, 730, 116, 110, 60, 105),
      ],
      AnimName.ko: [
        FrameRect(0, 30, 852, 122, 120, 58, 115),
        FrameRect(0, 202, 852, 130, 120, 68, 115),
        FrameRect(0, 377, 867, 148, 105, 73, 100),
        FrameRect(0, 557, 865, 145, 107, 73, 102),
        FrameRect(0, 739, 866, 152, 106, 75, 101),
        FrameRect(0, 924, 888, 157, 83, 75, 78),
      ],
      AnimName.respawn: [
        FrameRect(0, 237, 1012, 104, 87, 52, 82),
        FrameRect(0, 420, 1003, 103, 96, 51, 91),
        FrameRect(0, 596, 992, 123, 114, 53, 109),
        FrameRect(0, 772, 992, 131, 115, 65, 110),
        FrameRect(0, 951, 988, 128, 118, 59, 113),
      ],
      AnimName.victory: [
        FrameRect(0, 36, 1113, 125, 139, 52, 134),
        FrameRect(0, 209, 1108, 149, 126, 66, 121),
        FrameRect(0, 383, 1115, 165, 120, 74, 115),
        FrameRect(0, 563, 1123, 170, 117, 70, 112),
        FrameRect(0, 759, 1112, 138, 139, 58, 134),
        FrameRect(0, 943, 1116, 130, 136, 54, 131),
      ],
      AnimName.defeat: [
        FrameRect(0, 39, 1264, 122, 124, 57, 119),
        FrameRect(0, 204, 1267, 117, 121, 59, 116),
        FrameRect(0, 376, 1268, 125, 120, 58, 115),
        FrameRect(0, 553, 1267, 131, 121, 59, 116),
        FrameRect(0, 745, 1277, 124, 111, 61, 106),
        FrameRect(0, 922, 1296, 149, 92, 74, 87),
      ],
    },
    back: BackAnims(
      idle: [
        FrameRect(1, 272, 116, 144, 192, 81, 187),
        FrameRect(1, 505, 113, 141, 199, 79, 194),
        FrameRect(1, 723, 116, 134, 193, 72, 188),
        FrameRect(1, 941, 116, 134, 197, 73, 192),
      ],
      run: [
        FrameRect(1, 45, 453, 152, 198, 69, 193),
        FrameRect(1, 229, 444, 135, 208, 78, 203),
        FrameRect(1, 409, 506, 124, 145, 64, 140),
        FrameRect(1, 525, 490, 122, 158, 57, 153),
        FrameRect(1, 676, 443, 131, 206, 76, 201),
        FrameRect(1, 841, 509, 125, 142, 60, 137),
        FrameRect(1, 1011, 445, 138, 206, 60, 201),
        FrameRect(1, 1182, 451, 141, 198, 85, 193),
      ],
    ),
  ),
  CharId.ube: CharSheets(
    sources: [
      SheetSource(assetPath: 'assets/images/sheets/ube_front.png', scale: 1),
      SheetSource(assetPath: 'assets/images/sheets/ube_back.jpg', scale: 0.518),
      SheetSource(
        assetPath: 'assets/images/sheets/ube_extra.png',
        scale: 1.312,
      ),
    ],
    anims: {
      AnimName.idle: [
        FrameRect(0, 34, 31, 126, 105, 65, 100),
        FrameRect(0, 177, 31, 123, 105, 62, 100),
        FrameRect(0, 313, 31, 128, 105, 62, 100),
        FrameRect(0, 446, 30, 124, 105, 63, 100),
        FrameRect(0, 577, 11, 125, 124, 61, 119),
        FrameRect(0, 711, 12, 124, 124, 62, 119),
        FrameRect(0, 847, 31, 121, 105, 61, 100),
        FrameRect(0, 981, 31, 115, 104, 58, 99),
      ],
      AnimName.run: [
        FrameRect(0, 45, 157, 115, 111, 62, 106),
        FrameRect(0, 186, 158, 109, 107, 58, 102),
        FrameRect(0, 315, 156, 110, 111, 66, 106),
        FrameRect(0, 452, 156, 112, 109, 53, 104),
        FrameRect(0, 583, 156, 117, 109, 54, 104),
        FrameRect(0, 723, 157, 114, 110, 48, 105),
        FrameRect(0, 854, 160, 116, 108, 61, 103),
        FrameRect(0, 989, 158, 112, 110, 59, 105),
      ],
      AnimName.aim: [
        FrameRect(0, 35, 291, 128, 111, 66, 106),
        FrameRect(0, 219, 289, 139, 114, 66, 109),
        FrameRect(0, 402, 292, 138, 112, 63, 107),
        FrameRect(0, 583, 289, 143, 115, 67, 110),
        FrameRect(0, 767, 292, 138, 111, 64, 106),
        FrameRect(0, 950, 287, 139, 116, 64, 111),
      ],
      AnimName.spray: [
        FrameRect(0, 36, 418, 138, 114, 64, 109),
        FrameRect(0, 214, 417, 141, 114, 63, 109),
        FrameRect(0, 394, 418, 166, 113, 66, 108),
        FrameRect(0, 574, 418, 185, 112, 66, 107),
        FrameRect(0, 762, 419, 182, 113, 63, 108),
        FrameRect(0, 954, 418, 138, 114, 64, 109),
      ],
      AnimName.roll: [
        FrameRect(0, 43, 556, 126, 102, 65, 97),
        FrameRect(0, 220, 551, 125, 138, 50, 133),
        FrameRect(0, 413, 558, 115, 99, 58, 94),
        FrameRect(0, 572, 557, 161, 104, 84, 99),
        FrameRect(0, 782, 557, 124, 104, 61, 99),
        FrameRect(0, 960, 557, 125, 104, 62, 99),
      ],
      AnimName.lob: [
        FrameRect(2, 150, 439, 123, 78, 52, 73),
        FrameRect(2, 331, 439, 129, 77, 46, 72),
        FrameRect(2, 509, 438, 125, 78, 43, 73),
        FrameRect(2, 684, 444, 114, 73, 47, 68),
        FrameRect(2, 816, 442, 195, 77, 135, 72),
        FrameRect(2, 1068, 444, 135, 78, 64, 73),
      ],
      AnimName.refill: [
        FrameRect(2, 145, 520, 126, 77, 66, 72),
        FrameRect(2, 310, 517, 127, 79, 65, 74),
        FrameRect(2, 472, 517, 131, 80, 68, 75),
        FrameRect(2, 637, 518, 135, 79, 70, 74),
        FrameRect(2, 813, 519, 121, 79, 67, 74),
        FrameRect(2, 981, 517, 118, 82, 62, 77),
      ],
      AnimName.hit: [
        FrameRect(0, 38, 682, 127, 110, 64, 105),
        FrameRect(0, 208, 686, 131, 107, 65, 102),
        FrameRect(0, 381, 675, 134, 105, 52, 100),
        FrameRect(0, 555, 669, 140, 121, 51, 116),
        FrameRect(0, 733, 674, 142, 121, 66, 116),
        FrameRect(0, 940, 705, 125, 92, 64, 87),
      ],
      AnimName.ko: [
        FrameRect(0, 31, 811, 129, 112, 66, 107),
        FrameRect(0, 205, 813, 124, 109, 63, 104),
        FrameRect(0, 387, 819, 137, 104, 72, 99),
        FrameRect(0, 571, 817, 138, 106, 68, 101),
        FrameRect(0, 752, 831, 142, 92, 69, 87),
        FrameRect(0, 943, 852, 144, 71, 71, 66),
      ],
      AnimName.respawn: [
        FrameRect(0, 31, 963, 121, 97, 61, 92),
        FrameRect(0, 210, 961, 126, 101, 64, 96),
        FrameRect(0, 395, 947, 127, 115, 63, 110),
        FrameRect(0, 573, 954, 132, 107, 68, 102),
        FrameRect(0, 755, 950, 138, 111, 69, 106),
        FrameRect(0, 942, 946, 141, 114, 74, 109),
      ],
      AnimName.victory: [
        FrameRect(0, 30, 1075, 149, 137, 62, 132),
        FrameRect(0, 207, 1075, 136, 125, 57, 120),
        FrameRect(0, 386, 1072, 132, 140, 60, 135),
        FrameRect(0, 573, 1076, 144, 126, 58, 121),
        FrameRect(0, 730, 1074, 158, 136, 80, 131),
        FrameRect(0, 924, 1088, 147, 115, 73, 110),
      ],
      AnimName.defeat: [
        FrameRect(0, 30, 1238, 147, 123, 71, 118),
        FrameRect(0, 211, 1240, 133, 123, 71, 118),
        FrameRect(0, 390, 1245, 132, 119, 68, 114),
        FrameRect(0, 572, 1251, 130, 116, 64, 111),
        FrameRect(0, 747, 1249, 133, 119, 65, 114),
        FrameRect(0, 925, 1252, 140, 117, 70, 112),
      ],
    },
    back: BackAnims(
      idle: [
        FrameRect(1, 151, 104, 222, 213, 108, 208),
        FrameRect(1, 441, 104, 202, 212, 101, 207),
        FrameRect(1, 714, 103, 229, 211, 115, 206),
        FrameRect(1, 998, 104, 209, 215, 113, 210),
      ],
      run: [
        FrameRect(1, 49, 453, 194, 190, 99, 185),
        FrameRect(1, 275, 450, 183, 197, 81, 192),
        FrameRect(1, 481, 451, 185, 195, 107, 190),
        FrameRect(1, 705, 452, 176, 193, 92, 188),
        FrameRect(1, 921, 451, 181, 197, 93, 192),
        FrameRect(1, 1135, 452, 189, 193, 120, 188),
      ],
    ),
  ),
};

CharSheets sheetsFor(CharId id) => sheets[id]!;
