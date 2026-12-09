import 'package:flutter_test/flutter_test.dart';
import 'package:splatik/data/game_content.dart';
import 'package:splatik/data/settings_store.dart';
import 'package:splatik/game/engine/engine.dart';
import 'package:splatik/game/terrain/terrain.dart';
import 'package:splatik/state/splatik_session.dart';

void main() {
  setUp(() => clearTerrainCache());

  group('win modes', () {
    test('Tag Rush: 7 tags ends match', () {
      final g = createGame(
        const CreateGameOptions(
          charId: CharId.mango,
          mapId: MapId.seasideMarket,
          mode: ModeId.tagRush,
          difficulty: Difficulty.normal,
          nickname: 'T',
          seed: 1,
        ),
      );
      g.phase = Phase.play;
      g.time = 12;
      final winner = g.fighters.first;
      winner.tags = g.target;
      step(g, 1 / 60, Input.idle);
      expect(g.phase, Phase.over);
      expect(g.winner!.ids, [winner.id]);
      expect(winner.tags, greaterThanOrEqualTo(7));
    });

    test('One Pop: tiny hit is full KO and awards tag', () {
      final g = createGame(
        const CreateGameOptions(
          charId: CharId.mango,
          mapId: MapId.seasideMarket,
          mode: ModeId.onePop,
          difficulty: Difficulty.normal,
          nickname: 'T',
          seed: 2,
        ),
      );
      g.phase = Phase.play;
      g.time = 12;
      final vic = g.fighters[1];
      final atk = g.fighters[0];
      final tagsBefore = atk.tags;
      hurtFighter(g, vic, atk, 1, 1, 0);
      expect(vic.hp, 0);
      expect(vic.alive, isFalse);
      expect(atk.tags, tagsBefore + 1);
    });

    test('Last Splash: one standing wins; others stay eliminated', () {
      final g = createGame(
        const CreateGameOptions(
          charId: CharId.mango,
          mapId: MapId.seasideMarket,
          mode: ModeId.lastSplash,
          difficulty: Difficulty.normal,
          nickname: 'T',
          seed: 3,
        ),
      );
      g.phase = Phase.play;
      g.time = 12;
      final sole = g.fighters[0];
      for (var i = 1; i < g.fighters.length; i++) {
        final f = g.fighters[i];
        f.alive = false;
        f.eliminated = true;
      }
      step(g, 1 / 60, Input.idle);
      expect(g.phase, Phase.over);
      expect(g.winner!.ids, [sole.id]);
      for (var i = 1; i < g.fighters.length; i++) {
        expect(g.fighters[i].eliminated, isTrue);
        expect(g.fighters[i].alive, isFalse);
      }
    });

    test('Duo Dash: team score 12 yields two winners', () {
      final g = createGame(
        const CreateGameOptions(
          charId: CharId.mango,
          mapId: MapId.seasideMarket,
          mode: ModeId.duoDash,
          difficulty: Difficulty.normal,
          nickname: 'T',
          seed: 4,
        ),
      );
      g.phase = Phase.play;
      g.time = 12;
      g.teamScore = const TeamScore(sun: 12, surf: 0);
      step(g, 1 / 60, Input.idle);
      expect(g.phase, Phase.over);
      expect(g.winner!.ids.length, 2);
      expect(
        g.winner!.ids.toSet(),
        g.fighters.where((f) => f.team == Team.sun).map((f) => f.id).toSet(),
      );
    });
  });

  group('bot skills', () {
    test('Easy vs Hard vs Insane aimErr, dodge, think differ', () {
      final easy = skillByDifficulty[Difficulty.easy]!;
      final hard = skillByDifficulty[Difficulty.hard]!;
      expect(easy.aimErr, greaterThan(hard.aimErr)); expect(hard.aimErr, greaterThan(skillByDifficulty[Difficulty.insane]!.aimErr));
      expect(easy.dodge, lessThan(hard.dodge));
      expect(easy.think, greaterThan(hard.think));
    });
  });

  group('bot-only sim', () {
    test('45s seaside chill: no throw, feetFit, pathBudget >= 0', () {
      final g = createGame(
        CreateGameOptions(
          charId: CharId.mango,
          mapId: MapId.seasideMarket,
          mode: ModeId.tagRush,
          difficulty: Difficulty.easy,
          nickname: 'Spectator',
          lite: true,
          seed: 99,
          roster: [
            for (final c in characters)
              RosterEntry(charId: c.id, name: c.name, ctrl: Control.bot),
          ],
        ),
      );
      final clock = FixedTimestep();
      var elapsed = 0.0;
      var minBudget = pathFindBudgetPerStep;
      while (elapsed < 45) {
        clock.advance(1 / 60, (dt) {
          step(g, dt, Input.idle);
          if (g.pathBudget < minBudget) {
            minBudget = g.pathBudget;
          }
        });
        elapsed += 1 / 60;
      }
      expect(minBudget, greaterThanOrEqualTo(0));
      for (final f in g.fighters) {
        if (f.alive) {
          expect(
            feetFit(g.terrain, f.x, f.y),
            isTrue,
            reason: '${f.id} off terrain',
          );
        }
      }
    });
  });

  group('cup', () {
    test('two mango wins → championOf mango', () {
      final session = SplatikSession(settingsStore: SettingsStore());
      session.appendCupRound(
        const CupRound(
          winners: [CharId.mango],
          label: 'R1',
          mapId: MapId.seasideMarket,
          mode: ModeId.tagRush,
        ),
      );
      session.appendCupRound(
        const CupRound(
          winners: [CharId.mango],
          label: 'R2',
          mapId: MapId.barangayPlaza,
          mode: ModeId.onePop,
        ),
      );
      expect(session.cupChampion, CharId.mango);
      expect(SplatikSession.championOf(session.cupRounds), CharId.mango);
    });

    test('advanceCupFromResult is idempotent per matchKey', () {
      final session = SplatikSession(settingsStore: SettingsStore());
      session.playMatch();
      const result = MatchResult(
        mode: ModeId.tagRush,
        mapId: MapId.seasideMarket,
        duration: 90,
        winnerIds: [CharId.tiki],
        winnerLabel: 'TIKI WINS!',
        playerWon: false,
        rows: [],
      );
      session.advanceCupFromResult(result);
      session.advanceCupFromResult(result);
      expect(session.cupRounds.length, 1);
    });
  });

  group('mode catalog', () {
    test('every ModeId has mode row with expected target', () {
      const expected = <ModeId, int>{
        ModeId.tagRush: 7,
        ModeId.lastSplash: 0,
        ModeId.duoDash: 12,
        ModeId.onePop: 7,
      };
      for (final id in ModeId.values) {
        expect(modes.map((m) => m.id), contains(id));
        expect(modeById(id).target, expected[id]);
      }
    });
  });

  group('maps boot', () {
    test('each map reaches play after countdown (tag rush)', () {
      for (final mapId in MapId.values) {
        final g = createGame(
          CreateGameOptions(
            charId: CharId.mango,
            mapId: mapId,
            mode: ModeId.tagRush,
            difficulty: Difficulty.normal,
            nickname: 'T',
            seed: mapId.index,
          ),
        );
        final clock = FixedTimestep();
        var elapsed = 0.0;
        while (g.phase == Phase.countdown && elapsed < 8) {
          clock.advance(1 / 60, (dt) => step(g, dt, Input.idle));
          elapsed += 1 / 60;
        }
        expect(g.phase, Phase.play, reason: mapId.name);
      }
    });
  });
}
