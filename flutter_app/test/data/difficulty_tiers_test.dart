import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/data/game_content.dart';
import 'package:splatik/game/engine/types.dart';
import 'package:splatik/networking/lan_messages.dart';

void main() {
  test('four difficulty tiers with escalating skill', () {
    expect(Difficulty.values, hasLength(4));
    expect(difficulties.map((d) => d.id), [
      Difficulty.easy,
      Difficulty.normal,
      Difficulty.hard,
      Difficulty.insane,
    ]);
    final easy = skillByDifficulty[Difficulty.easy]!;
    final normal = skillByDifficulty[Difficulty.normal]!;
    final hard = skillByDifficulty[Difficulty.hard]!;
    final insane = skillByDifficulty[Difficulty.insane]!;
    expect(easy.aimErr, greaterThan(normal.aimErr));
    expect(normal.aimErr, greaterThan(hard.aimErr));
    expect(hard.aimErr, greaterThan(insane.aimErr));
    expect(easy.dodge, lessThan(normal.dodge));
    expect(normal.dodge, lessThan(hard.dodge));
    expect(hard.dodge, lessThan(insane.dodge));
    expect(insane.speed, greaterThan(hard.speed));
  });

  test('LAN difficulty decode accepts legacy wire ids', () {
    expect(Difficulty.fromWire('chill'), Difficulty.easy);
    expect(Difficulty.fromWire('standard'), Difficulty.normal);
    expect(Difficulty.fromWire('challenge'), Difficulty.hard);
    expect(Difficulty.fromWire('insane'), Difficulty.insane);
    final rules = roomRulesFromJson({
      'mapId': 'seaside-market',
      'mode': 'tag-rush',
      'difficulty': 'challenge',
      'botsFill': true,
    });
    expect(rules.difficulty, Difficulty.hard);
    expect(roomRulesToJson(rules)['difficulty'], 'hard');
  });
}
