import 'package:flutter/foundation.dart';

import '../core/logging/diagnostic_journal.dart';
import '../core/routing/routes.dart';
import '../data/game_content.dart';
import '../data/settings_store.dart';

enum PlayContext { solo, host, guest }

class CupRound {
  const CupRound({
    required this.winners,
    required this.label,
    required this.mapId,
    required this.mode,
  });

  final List<CharId> winners;
  final String label;
  final MapId mapId;
  final ModeId mode;
}

/// Menu / match flow state mirroring `src/gw67ranxf2aJfyHwDHE44D.prototype/index.tsx`.
class SplatikSession extends ChangeNotifier {
  SplatikSession({required SettingsStore settingsStore})
    : _settingsStore = settingsStore,
      charId = settingsStore.settings.favoriteChar;

  final SettingsStore _settingsStore;

  CharId charId;
  MapId mapId = MapId.seasideMarket;
  ModeId mode = ModeId.tagRush;
  Difficulty difficulty = Difficulty.standard;
  Competition competition = Competition.single;
  PlayContext context = PlayContext.solo;
  String returnTo = SplatikRoutes.mainMenu;
  int matchKey = 0;
  MatchResult? result;
  List<CupRound> cupRounds = <CupRound>[];

  /// Lobby / setup preview: fill open slots with bots (synced via room rules).
  bool botsFill = true;

  /// Optional HUD label (cup round name, etc.).
  String roundLabel = '';

  /// Set by [go]; router or shell consumes and clears.
  String? pendingRoute;

  /// Guards [advanceCupFromResult] so the same match cannot append twice.
  int _cupAdvancedMatchKey = -1;

  SettingsStore get settingsStore => _settingsStore;

  void go(String to, {String? back}) {
    if (back != null) {
      returnTo = back;
    }
    pendingRoute = to;
    DiagnosticJournal.instance.route(to);
    notifyListeners();
  }

  void consumePendingRoute() {
    pendingRoute = null;
  }

  void selectChar(CharId id) {
    charId = id;
    _settingsStore.update((s) => s.copyWith(favoriteChar: id));
    notifyListeners();
  }

  void setMap(MapId id) {
    mapId = id;
    notifyListeners();
  }

  void setMode(ModeId id) {
    mode = id;
    notifyListeners();
  }

  void setDifficulty(Difficulty id) {
    difficulty = id;
    notifyListeners();
  }

  void setCompetition(Competition value) {
    competition = value;
    notifyListeners();
  }

  void setContext(PlayContext value) {
    context = value;
    notifyListeners();
  }

  void setResult(MatchResult? value) {
    result = value;
    notifyListeners();
  }

  void playMatch() {
    matchKey += 1;
    result = null;
    DiagnosticJournal.instance.matchContext(
      mode: mode.name,
      map: mapId.name,
      difficulty: difficulty.name,
      playContext: context.name,
    );
    go(SplatikRoutes.gameplay);
  }

  /// Leave the match flow: drop stale result/route state and return to menu.
  void endMatchToMenu() {
    result = null;
    pendingRoute = null;
    roundLabel = '';
    // Terrain cache is cleared when SplatikGame disposes; route change remounts.
    go(SplatikRoutes.mainMenu);
  }

  /// Record a cup round from a finished match ([appendCupRound], idempotent per [matchKey]).
  void advanceCupFromResult(MatchResult r) {
    if (_cupAdvancedMatchKey == matchKey) {
      return;
    }
    appendCupRound(
      CupRound(
        winners: r.winnerIds,
        label: roundLabel.isNotEmpty
            ? roundLabel
            : 'Round ${cupRounds.length + 1}',
        mapId: r.mapId,
        mode: r.mode,
      ),
    );
    _cupAdvancedMatchKey = matchKey;
  }

  void leaveLan({String? route}) {
    context = PlayContext.solo;
    go(route ?? SplatikRoutes.mainMenu);
  }

  void clearCup() {
    cupRounds = <CupRound>[];
    notifyListeners();
  }

  void setBotsFill(bool value) {
    botsFill = value;
    notifyListeners();
  }

  void appendCupRound(CupRound round) {
    cupRounds = [...cupRounds, round];
    notifyListeners();
  }

  CharId? get cupChampion => championOf(cupRounds);

  static CharId? championOf(List<CupRound> rounds) {
    final wins = <CharId, int>{};
    for (final round in rounds) {
      for (final w in round.winners) {
        final next = (wins[w] ?? 0) + 1;
        wins[w] = next;
        if (next >= 2) {
          return w;
        }
      }
    }
    return null;
  }
}

DifficultyInfo difficultyById(Difficulty id) =>
    difficulties.firstWhere((d) => d.id == id, orElse: () => difficulties[1]);

/// `MAX_PLAYERS` from `src/shared/splatik/net.ts`.
const int maxRoomPlayers = 4;
