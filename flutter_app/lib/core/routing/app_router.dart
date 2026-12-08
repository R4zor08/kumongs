import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../screens/character_select_screen.dart';
import '../../screens/choose_how_to_play_screen.dart';
import '../../screens/cup_screen.dart';
import '../../screens/design_gallery_screen.dart';
import '../../screens/gameplay_screen.dart';
import '../../screens/join_room_screen.dart';
import '../../screens/lobby_screen.dart';
import '../../screens/main_menu_screen.dart';
import '../../screens/map_select_screen.dart';
import '../../screens/match_setup_screen.dart';
import '../../screens/results_screen.dart';
import '../../screens/settings_screen.dart';
import '../../screens/system_status_screen.dart';
import '../../data/ids.dart';
import '../../networking/lan_guest_bridge.dart';
import '../../services/app_services.dart';
import '../../state/splatik_session.dart';
import '../errors/user_messages.dart';
import 'page_transitions.dart';
import 'routes.dart';

GoRoute _fadeRoute({
  required String path,
  required String name,
  required Widget Function(BuildContext context, GoRouterState state) builder,
}) {
  return GoRoute(
    path: path,
    name: name,
    pageBuilder: (context, state) {
      final reduced =
          AppServices.instance.settingsStore.settings.reducedMotion ||
          MediaQuery.disableAnimationsOf(context);
      return splatikFadeScalePage(
        key: state.pageKey,
        reducedMotion: reduced,
        child: builder(context, state),
      );
    },
  );
}

void _startLanMatch(SplatikSession s) {
  final room = AppServices.instance.room;
  final m = room.startMatch();
  if (m == null) return;
  syncSessionFromMatch(s, room, m);
  s
    ..setContext(PlayContext.host)
    ..setCompetition(Competition.single)
    ..playMatch();
}

Future<void> _leaveLanRoom(SplatikSession s) async {
  await AppServices.leaveLanFully();
}

/// Centralized navigation mirroring `gw67ranxf2aJfyHwDHE44D.prototype/index.tsx`.
GoRouter createAppRouter() {
  final session = AppServices.instance.session;

  return GoRouter(
    initialLocation: SplatikRoutes.mainMenu,
    refreshListenable: session,
    redirect: (context, state) {
      final pending = session.pendingRoute;
      if (pending == null) {
        return null;
      }
      if (state.matchedLocation == pending) {
        scheduleMicrotask(session.consumePendingRoute);
        return null;
      }
      return pending;
    },
    routes: [
      _fadeRoute(
        path: SplatikRoutes.mainMenu,
        name: 'menu',
        builder: (context, state) => const MainMenuScreen(),
      ),
      _fadeRoute(
        path: SplatikRoutes.chooseHowToPlay,
        name: 'mode',
        builder: (context, state) => const ChooseHowToPlayScreen(),
      ),
      _fadeRoute(
        path: SplatikRoutes.matchSetup,
        name: 'setup',
        builder: (context, state) => const MatchSetupScreen(),
      ),
      _fadeRoute(
        path: SplatikRoutes.characterSelect,
        name: 'characters',
        builder: (context, state) => const CharacterSelectScreen(),
      ),
      _fadeRoute(
        path: SplatikRoutes.mapSelect,
        name: 'maps',
        builder: (context, state) => const MapSelectScreen(),
      ),
      _fadeRoute(
        path: SplatikRoutes.gameplay,
        name: 'game',
        builder: (context, state) {
          final s = AppServices.instance.session;
          return GameplayScreen(
            key: ValueKey('match-${s.matchKey}'),
            roundLabel: s.competition == Competition.cup
                ? 'CUP ROUND ${s.cupRounds.length + 1}'
                : s.roundLabel,
            onLeave: () => _leaveGameplay(s),
          );
        },
      ),
      _fadeRoute(
        path: SplatikRoutes.results,
        name: 'results',
        builder: (context, state) {
          final s = AppServices.instance.session;
          final lan = s.context == PlayContext.host ||
              s.context == PlayContext.guest;
          return _LanResultsHost(
            lan: lan,
            child: ResultsScreen(
              onRematch: () {
                if (s.context == PlayContext.host) {
                  _startLanMatch(s);
                } else if (s.context == PlayContext.guest) {
                  s.go(SplatikRoutes.lobby);
                } else {
                  s.playMatch();
                }
              },
              onLobby: () {
                if (s.context == PlayContext.host) {
                  AppServices.instance.room.backToLobby();
                }
                if (lan) {
                  s.go(SplatikRoutes.lobby);
                } else {
                  s.go(SplatikRoutes.matchSetup);
                }
              },
              onMenu: () {
                if (lan) {
                  _leaveLanRoom(s);
                } else {
                  s.endMatchToMenu();
                }
              },
              onCup: () {
                s.setCompetition(Competition.cup);
                s.go(SplatikRoutes.cup);
              },
            ),
          );
        },
      ),
      _fadeRoute(
        path: SplatikRoutes.lobby,
        name: 'lobby',
        builder: (context, state) {
          final s = AppServices.instance.session;
          final room = AppServices.instance.room;
          return LobbyScreen(
            onSetup: () {
              final r = room.rules;
              s
                ..setMap(r.mapId)
                ..setMode(r.mode)
                ..setDifficulty(r.difficulty)
                ..setBotsFill(r.botsFill)
                ..setContext(PlayContext.host)
                ..go(SplatikRoutes.matchSetup, back: SplatikRoutes.lobby);
            },
            onChangeCharacter: () =>
                s.go(SplatikRoutes.characterSelect, back: SplatikRoutes.lobby),
            onStart: () => _startLanMatch(s),
            onLeave: () => _leaveLanRoom(s),
          );
        },
      ),
      _fadeRoute(
        path: SplatikRoutes.join,
        name: 'join',
        builder: (context, state) {
          final s = AppServices.instance.session;
          return JoinRoomScreen(
            onBack: () => s.go(SplatikRoutes.chooseHowToPlay),
            onJoined: () {
              s.setContext(PlayContext.guest);
              s.go(SplatikRoutes.lobby);
            },
            onHost: () {
              s.setContext(PlayContext.host);
              s.setCompetition(Competition.single);
              s.go(SplatikRoutes.matchSetup);
            },
          );
        },
      ),
      _fadeRoute(
        path: SplatikRoutes.cup,
        name: 'cup',
        builder: (context, state) {
          final s = AppServices.instance.session;
          return CupScreen(
            onPlayRound: () {
              s.setCompetition(Competition.cup);
              s.setContext(PlayContext.solo);
              s.playMatch();
            },
            onSetup: () {
              s.setCompetition(Competition.cup);
              s.setContext(PlayContext.solo);
              s.go(SplatikRoutes.matchSetup);
            },
            onNewCup: s.clearCup,
            onMenu: () => s.go(SplatikRoutes.mainMenu),
          );
        },
      ),
      _fadeRoute(
        path: SplatikRoutes.settings,
        name: 'settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      // Dev / validation surfaces — omitted from release builds.
      if (!kReleaseMode) ...[
        _fadeRoute(
          path: SplatikRoutes.system,
          name: 'system',
          builder: (context, state) => const SystemStatusScreen(),
        ),
        _fadeRoute(
          path: SplatikRoutes.designGallery,
          name: 'design',
          builder: (context, state) => const DesignGalleryScreen(),
        ),
      ],
      // Legacy Phase 1 entry — redirect to main menu.
      GoRoute(
        path: SplatikRoutes.bootstrap,
        redirect: (context, state) => SplatikRoutes.mainMenu,
      ),
    ],
  );
}

void _leaveGameplay(SplatikSession s) {
  if (s.context == PlayContext.host) {
    AppServices.instance.room.backToLobby();
    s.setResult(null);
    s.go(SplatikRoutes.lobby);
    return;
  }
  if (s.context == PlayContext.guest) {
    _leaveLanRoom(s);
    return;
  }
  // Solo / cup: drop match leftovers so no duplicate timers linger in session.
  // Cup standings are preserved on [cupRounds] until New Cup / champion reset.
  s.endMatchToMenu();
}

/// Watches [RoomSession] while results are showing so guests enter rematches
/// and leave when the host ends the room.
class _LanResultsHost extends StatefulWidget {
  const _LanResultsHost({required this.lan, required this.child});

  final bool lan;
  final Widget child;

  @override
  State<_LanResultsHost> createState() => _LanResultsHostState();
}

class _LanResultsHostState extends State<_LanResultsHost> {
  int? _seenMatchId;

  @override
  void initState() {
    super.initState();
    if (widget.lan) {
      // Ignore the match that just finished; only react to a new start/rematch.
      _seenMatchId = AppServices.instance.room.match?.id;
      AppServices.instance.room.addListener(_onRoom);
    }
  }

  @override
  void dispose() {
    if (widget.lan) {
      AppServices.instance.room.removeListener(_onRoom);
    }
    super.dispose();
  }

  void _onRoom() {
    if (!mounted) return;
    final s = AppServices.instance.session;
    final room = AppServices.instance.room;
    if (s.context != PlayContext.guest) return;

    if (guestLostHost(room)) {
      unawaited(
        AppServices.leaveLanFully(
          route: SplatikRoutes.chooseHowToPlay,
          reason: UserMessages.hostLeft,
        ),
      );
      return;
    }

    final match = room.match;
    if (match == null) return;
    if (_seenMatchId == match.id) return;
    _seenMatchId = match.id;
    syncSessionFromMatch(s, room, match);
    s.playMatch();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
