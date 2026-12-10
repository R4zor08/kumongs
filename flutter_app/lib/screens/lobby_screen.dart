import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/design/design_scale.dart';
import '../core/design/splat_tones.dart';
import '../core/theme.dart';
import '../data/game_content.dart';
import '../networking/lan_guest_bridge.dart';
import '../networking/room_session.dart';
import '../networking/room_types.dart';
import '../services/app_services.dart';
import '../services/screen_music.dart';
import '../state/splatik_session.dart'
    show PlayContext, SplatikSession, difficultyById, maxRoomPlayers;
import '../ui/ui.dart';

/// Multiplayer lobby — live LAN room from [RoomSession].
class LobbyScreen extends StatefulWidget {
  const LobbyScreen({
    super.key,
    this.onSetup,
    this.onChangeCharacter,
    this.onStart,
    this.onLeave,
    this.role,
  });

  final VoidCallback? onSetup;
  final VoidCallback? onChangeCharacter;
  final VoidCallback? onStart;
  final VoidCallback? onLeave;
  final PlayContext? role;

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> with ScreenMusic {
  bool _copied = false;
  int? _guestMatchStartedId;

  SplatikSession get _session => AppServices.instance.session;
  RoomSession get _room => AppServices.instance.room;

  bool get _isHost => (widget.role ?? _session.context) != PlayContext.guest;

  @override
  void initState() {
    super.initState();
    _room.addListener(_onRoom);
  }

  @override
  void dispose() {
    _room.removeListener(_onRoom);
    super.dispose();
  }

  void _onRoom() {
    final match = _room.match;
    if (_isHost || match == null) {
      if (match == null) _guestMatchStartedId = null;
      return;
    }
    if (_guestMatchStartedId == match.id) return;
    _guestMatchStartedId = match.id;
    syncSessionFromMatch(_session, _room, match);
    _session.playMatch();
  }

  String _qrData(RoomSession room) {
    final ep = room.hostEndpoint;
    final code = room.code.isNotEmpty ? room.code : '-----';
    if (ep != null && room.code.isNotEmpty) {
      return joinPayload(code: room.code, ip: ep.ip, port: ep.port);
    }
    return 'splatik://join?code=$code';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _room,
      builder: (context, _) {
        final room = _room;
        final session = _session;
        final rules = room.rules;
        final map = mapById(rules.mapId);
        final mode = modeById(rules.mode);
        final diff = difficultyById(rules.difficulty);
        final code = room.code.isNotEmpty ? room.code : '-----';
        final fill = rules.botsFill || rules.mode == ModeId.duoDash;
        final scale = DesignScale.of(context);

        final players = room.players;
        final hostPlayer = players.isNotEmpty
            ? players.first
            : RoomPlayer(
                peer: 'host',
                name: AppServices.instance.settingsStore.settings.nickname,
                charId: session.charId,
              );
        final taken = players.map((p) => p.charId).toSet();
        final bots = fill
            ? characters
                  .where((c) => !taken.contains(c.id))
                  .take(maxRoomPlayers - players.length)
                  .toList()
            : <Character>[];
        final waiting = maxRoomPlayers - players.length - bots.length;
        // Web: can start with bots even while status is still opening.
        final canStart =
            _isHost &&
            players.length + bots.length >= 2 &&
            (room.status != NetStatus.opening || bots.isNotEmpty);
        final mePeer = _isHost ? 'host' : room.me;

        return TropicalBackground(
          image: map.artAsset,
          tint: const Color(0xD121182E),
          particles: false,
          child: SafeArea(
            child: Column(
              children: [
                ScreenHeader(
                  title: _isHost ? 'YOUR ROOM' : 'ROOM $code',
                  subtitle: _isHost
                      ? 'Friends on the same Wi-Fi or hotspot join with the code.'
                      : 'Connected. The host starts the match.',
                  onBack: widget.onLeave,
                  right: !_isHost && room.ping > 0
                      ? _PingChip(pingMs: room.ping)
                      : null,
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 720;
                      final slots = _rosterGrid(
                        players: players,
                        bots: bots,
                        waiting: waiting,
                        diff: diff,
                        mePeer: mePeer,
                        onSwap: widget.onChangeCharacter,
                        scale: scale,
                      );

                      if (wide) {
                        return Padding(
                          padding: scale.insets(left: 12, right: 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 5,
                                child: _isHost
                                    ? _JoinCard(
                                        code: code,
                                        qrData: _qrData(room),
                                        copied: _copied,
                                        onCopy: () => _copyCode(code),
                                        status: room.status,
                                        error: room.error,
                                      )
                                    : _GuestCard(
                                        code: code,
                                        hostName: hostPlayer.name,
                                      ),
                              ),
                              SizedBox(width: scale.s(16)),
                              Expanded(flex: 8, child: slots),
                            ],
                          ),
                        );
                      }

                      return ListView(
                        padding: scale.insets(left: 12, right: 12),
                        children: [
                          _isHost
                              ? _JoinCard(
                                  code: code,
                                  qrData: _qrData(room),
                                  copied: _copied,
                                  onCopy: () => _copyCode(code),
                                  status: room.status,
                                  error: room.error,
                                )
                              : _GuestCard(
                                  code: code,
                                  hostName: hostPlayer.name,
                                ),
                          SizedBox(height: scale.s(12)),
                          slots,
                        ],
                      );
                    },
                  ),
                ),
                Padding(
                  padding: scale.insets(left: 12, right: 12, bottom: 12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: SplatikColors.ink2.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: SplatikColors.ink, width: 3),
                      boxShadow: const [
                        BoxShadow(
                          color: SplatikColors.ink,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        if (!scale.isShort)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              map.artAsset,
                              width: 80,
                              height: 56,
                              fit: BoxFit.cover,
                            ),
                          ),
                        if (!scale.isShort) const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: mode.name,
                                      style: splatikDisplay(
                                        fontSize: 18,
                                        color: mode.color,
                                        fontStyle: FontStyle.normal,
                                      ),
                                    ),
                                    TextSpan(
                                      text: ' · ${map.name}',
                                      style: splatikDisplay(
                                        fontSize: 18,
                                        color: SplatikColors.cream,
                                        fontStyle: FontStyle.normal,
                                      ),
                                    ),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                mode.rule,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: splatikBody(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: SplatikColors.cream.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_isHost) ...[
                          const SizedBox(width: 8),
                          _BotsToggle(
                            value: fill,
                            disabled: rules.mode == ModeId.duoDash,
                            onChanged: (v) {
                              room.updateHost(
                                rules: rules.copyWith(botsFill: v),
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                          ArcadeButton(
                            tone: ArcadeTone.purple,
                            onPressed: widget.onSetup,
                            child: const Text('RULES'),
                          ),
                          const SizedBox(width: 8),
                          ArcadeButton(
                            tone: ArcadeTone.gold,
                            size: ArcadeButtonSize.lg,
                            disabled: !canStart,
                            onPressed: widget.onStart,
                            child: const Text('START'),
                          ),
                        ] else
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: SplatikColors.ink3,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: SplatikColors.ink,
                                width: 3,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: const BoxDecoration(
                                    color: SplatikColors.mint,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'WAITING FOR ${hostPlayer.name.toUpperCase()}',
                                  style: splatikDisplay(
                                    fontSize: 13,
                                    color: SplatikColors.cream,
                                    fontStyle: FontStyle.normal,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _copyCode(String code) async {
    if (code == '-----') return;
    await Clipboard.setData(ClipboardData(text: code));
    setState(() => _copied = true);
    Future<void>.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  Widget _rosterGrid({
    required List<RoomPlayer> players,
    required List<Character> bots,
    required int waiting,
    required DifficultyInfo diff,
    required String mePeer,
    required VoidCallback? onSwap,
    required DesignScale scale,
  }) {
    return GridView.count(
      crossAxisCount: 2,
      mainAxisSpacing: scale.s(12),
      crossAxisSpacing: scale.s(12),
      childAspectRatio: scale.isShort ? 2.8 : 2.4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (var i = 0; i < players.length; i++)
          _SlotCard(
            empty: false,
            child: _PlayerSlot(
              player: players[i],
              isMe: players[i].peer == mePeer,
              isHost: players[i].peer == 'host',
              onSwap: players[i].peer == mePeer ? onSwap : null,
            ),
          ),
        for (final c in bots)
          _SlotCard(
            empty: false,
            child: Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    CharacterFrame(char: c, size: scale.isShort ? 48 : 64),
                    Positioned(
                      right: -8,
                      top: -8,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: SplatikColors.ink3,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: SplatikColors.ink,
                            width: 3,
                          ),
                        ),
                        child: const IconBot(size: 18),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      StrokeInkText(
                        c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: splatikDisplay(
                          fontSize: 18,
                          color: SplatikColors.cream,
                          fontStyle: FontStyle.normal,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: SplatikColors.cream,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: SplatikColors.ink,
                            width: 2,
                          ),
                        ),
                        child: Text(
                          'BOT · ${diff.name.toUpperCase()}',
                          style: splatikDisplay(
                            fontSize: 10,
                            color: SplatikColors.ink,
                            fontStyle: FontStyle.normal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        for (var i = 0; i < waiting; i++)
          _SlotCard(
            empty: true,
            child: Row(
              children: [
                IconSignal(size: 34, strength: (i % 3) + 1),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'OPEN SLOT',
                        style: splatikDisplay(
                          fontSize: 16,
                          color: SplatikColors.cream.withValues(alpha: 0.85),
                          fontStyle: FontStyle.normal,
                          letterSpacing: 1.2,
                        ),
                      ),
                      Text(
                        'WAITING FOR A PLAYER…',
                        style: splatikBody(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: SplatikColors.cream.withValues(alpha: 0.6),
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PingChip extends StatelessWidget {
  const _PingChip({required this.pingMs});

  final int pingMs;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: SplatikColors.ink3,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SplatikColors.ink, width: 3),
      ),
      child: Text(
        '${pingMs}ms',
        style: splatikDisplay(
          fontSize: 14,
          color: SplatikColors.mint,
          fontStyle: FontStyle.normal,
        ),
      ),
    );
  }
}

class _JoinCard extends StatelessWidget {
  const _JoinCard({
    required this.code,
    required this.qrData,
    required this.copied,
    required this.onCopy,
    required this.status,
    required this.error,
  });

  final String code;
  final String qrData;
  final bool copied;
  final VoidCallback onCopy;
  final NetStatus status;
  final String error;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    final ready = status == NetStatus.open;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SplatikColors.ink2.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SplatikColors.ink, width: 3),
        boxShadow: const [
          BoxShadow(color: SplatikColors.ink, offset: Offset(0, 6)),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: scale.s(160),
            height: scale.s(160),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: SplatikColors.cream,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: SplatikColors.ink, width: 3),
            ),
            child: ready
                ? QrImageView(
                    data: qrData,
                    backgroundColor: SplatikColors.cream,
                    eyeStyle: const QrEyeStyle(
                      color: SplatikColors.ink,
                      eyeShape: QrEyeShape.square,
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      color: SplatikColors.ink,
                      dataModuleShape: QrDataModuleShape.square,
                    ),
                  )
                : Center(
                    child: Text(
                      status == NetStatus.error ? 'OFFLINE' : 'OPENING…',
                      style: splatikDisplay(
                        fontSize: 14,
                        color: SplatikColors.ink.withValues(alpha: 0.7),
                        fontStyle: FontStyle.normal,
                      ),
                    ),
                  ),
          ),
          SizedBox(height: scale.s(12)),
          GestureDetector(
            onTap: onCopy,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
              decoration: BoxDecoration(
                color: SplatikColors.cream,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: SplatikColors.ink, width: 3),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0xFFE8C48A),
                    offset: Offset(0, -4),
                  ),
                  BoxShadow(color: SplatikColors.ink, offset: Offset(0, 4)),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    code.isEmpty ? '·····' : code,
                    style: splatikDisplay(
                      fontSize: scale.isShort ? 28 : 36,
                      color: SplatikColors.ink,
                      letterSpacing: 6,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: SplatikColors.ink3,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: SplatikColors.ink, width: 2),
                    ),
                    child: copied
                        ? const IconCheck(size: 20)
                        : const IconCopy(size: 20),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (status == NetStatus.error)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE23D4A).withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: SplatikColors.ink, width: 3),
              ),
              child: Text(
                error.isEmpty ? 'Room offline' : error,
                textAlign: TextAlign.center,
                style: splatikBody(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            )
          else
            Text(
              ready
                  ? 'Scan with a phone camera, or tap JOIN LAN on another device and type the code.'
                  : 'Opening your room on this network…',
              textAlign: TextAlign.center,
              style: splatikBody(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: SplatikColors.cream.withValues(alpha: 0.75),
              ),
            ),
        ],
      ),
    );
  }
}

class _GuestCard extends StatelessWidget {
  const _GuestCard({
    required this.code,
    required this.hostName,
  });

  final String code;
  final String hostName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SplatikColors.ink2.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SplatikColors.ink, width: 3),
        boxShadow: const [
          BoxShadow(color: SplatikColors.ink, offset: Offset(0, 6)),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: SplatikColors.mint,
              shape: BoxShape.circle,
              border: Border.all(color: SplatikColors.ink, width: 3),
            ),
            child: const IconCheck(size: 30),
          ),
          const SizedBox(height: 8),
          StrokeInkText(
            "YOU'RE IN!",
            style: splatikDisplay(
              fontSize: 24,
              color: SplatikColors.cream,
              fontStyle: FontStyle.normal,
            ),
          ),
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(
              style: splatikBody(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: SplatikColors.cream.withValues(alpha: 0.75),
              ),
              children: [
                TextSpan(text: "Joined $hostName's room "),
                TextSpan(
                  text: code,
                  style: splatikDisplay(
                    fontSize: 14,
                    color: SplatikColors.gold,
                    letterSpacing: 3,
                    fontStyle: FontStyle.normal,
                  ),
                ),
                const TextSpan(text: '. Pick your splatter while you wait.'),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _PlayerSlot extends StatelessWidget {
  const _PlayerSlot({
    required this.player,
    required this.isMe,
    required this.isHost,
    this.onSwap,
  });

  final RoomPlayer player;
  final bool isMe;
  final bool isHost;
  final VoidCallback? onSwap;

  @override
  Widget build(BuildContext context) {
    final c = charById(player.charId);
    final body = Row(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            CharacterFrame(char: c, size: 64),
            if (isHost)
              const Positioned(
                right: -10,
                top: -12,
                child: IconCrown(size: 24),
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              StrokeInkText(
                player.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: splatikDisplay(
                  fontSize: 18,
                  color: isMe ? SplatikColors.gold : SplatikColors.cream,
                  fontStyle: FontStyle.normal,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isMe ? SplatikColors.gold : SplatikColors.mint,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: SplatikColors.ink, width: 2),
                ),
                child: Text(
                  '${isMe
                      ? 'YOU'
                      : isHost
                      ? 'HOST'
                      : 'PLAYER'} · ${c.name}',
                  style: splatikDisplay(
                    fontSize: 10,
                    color: SplatikColors.ink,
                    fontStyle: FontStyle.normal,
                  ),
                ),
              ),
              if (onSwap != null)
                Text(
                  'Tap to swap',
                  style: splatikBody(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: SplatikColors.cream.withValues(alpha: 0.6),
                  ),
                ),
            ],
          ),
        ),
      ],
    );

    if (onSwap == null) return body;
    return GestureDetector(onTap: onSwap, child: body);
  }
}

class _SlotCard extends StatelessWidget {
  const _SlotCard({required this.empty, required this.child});

  final bool empty;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    return CustomPaint(
      painter: empty ? const _DashedRRectPainter() : null,
      child: Container(
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(minHeight: scale.s(empty ? 64 : 92)),
        decoration: BoxDecoration(
          color: empty
              ? SplatikColors.ink.withValues(alpha: 0.35)
              : SplatikColors.ink2.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(24),
          border: empty
              ? null
              : Border.all(color: SplatikColors.ink, width: 3),
          boxShadow: empty
              ? null
              : const [
                  BoxShadow(color: SplatikColors.ink, offset: Offset(0, 5)),
                ],
        ),
        child: child,
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(24),
    );
    final paint = Paint()
      ..color = SplatikColors.ink.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var dist = 0.0;
      const dash = 8.0;
      const gap = 6.0;
      while (dist < metric.length) {
        final next = (dist + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist = next + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BotsToggle extends StatelessWidget {
  const _BotsToggle({
    required this.value,
    required this.disabled,
    required this.onChanged,
  });

  final bool value;
  final bool disabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: disabled ? 0.6 : 1,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: SplatikColors.ink3,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: SplatikColors.ink, width: 3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 24,
              width: 24,
              child: Checkbox(
                value: value,
                onChanged: disabled ? null : (v) => onChanged(v ?? false),
                activeColor: SplatikColors.mint,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              'FILL WITH BOTS',
              style: splatikDisplay(
                fontSize: 13,
                color: SplatikColors.cream,
                fontStyle: FontStyle.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
