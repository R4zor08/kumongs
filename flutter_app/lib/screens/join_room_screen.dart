import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/design/design_scale.dart';
import '../core/design/splat_tones.dart';
import '../core/theme.dart';
import '../data/game_content.dart';
import '../networking/lan_constants.dart';
import '../networking/room_types.dart';
import '../services/app_services.dart';
import '../services/screen_music.dart';
import '../ui/ui.dart';

class JoinRoomScreen extends StatefulWidget {
  const JoinRoomScreen({
    super.key,
    this.initialCode = '',
    this.onBack,
    this.onJoined,
    this.onHost,
  });

  final String initialCode;
  final VoidCallback? onBack;
  final VoidCallback? onJoined;
  final VoidCallback? onHost;

  @override
  State<JoinRoomScreen> createState() => _JoinRoomScreenState();
}

class _JoinRoomScreenState extends State<JoinRoomScreen> with ScreenMusic {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialCode.toUpperCase(),
  );
  final TextEditingController _addressController = TextEditingController();
  final FocusNode _focus = FocusNode();
  String? _statusMessage;
  bool _joining = false;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    AppServices.instance.room.addListener(_onRoom);
  }

  @override
  void dispose() {
    final room = AppServices.instance.room;
    room.removeListener(_onRoom);
    // Abort discovery/connect if the user navigates away mid-join.
    if (room.status == NetStatus.connecting ||
        room.status == NetStatus.opening) {
      room.cancelJoin();
    }
    _controller.dispose();
    _addressController.dispose();
    _focus.dispose();
    super.dispose();
  }

  String get _code => _controller.text.toUpperCase();

  void _onRoom() {
    final room = AppServices.instance.room;
    if (room.status == NetStatus.connected) {
      if (_navigated) return;
      _navigated = true;
      _joining = false;
      widget.onJoined?.call();
      return;
    }
    if (room.status == NetStatus.error && room.error.isNotEmpty) {
      setState(() {
        _joining = false;
        _statusMessage = room.error;
      });
    }
  }

  void _onCodeChanged(String raw) {
    var filtered = raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (filtered.length > 5) {
      filtered = filtered.substring(0, 5);
    }
    setState(() {
      _statusMessage = null;
      _controller.value = TextEditingValue(
        text: filtered,
        selection: TextSelection.collapsed(offset: filtered.length),
      );
    });
  }

  void _onAddressChanged(String raw) {
    final parsed = parseSplatikJoinLink(raw);
    if (parsed != null && parsed.code != null && parsed.code!.length == 5) {
      _controller.text = parsed.code!.toUpperCase();
    }
    setState(() => _statusMessage = null);
  }

  Future<void> _join() async {
    if (_joining) return;
    final services = AppServices.instance;
    final settings = services.settingsStore.settings;
    final name = settings.nickname;
    final charId = settings.favoriteChar;

    final addressRaw = _addressController.text.trim();
    final parsed = addressRaw.isNotEmpty ? parseJoinTarget(addressRaw) : null;

    if (parsed != null && parsed.ip.isNotEmpty) {
      setState(() {
        _joining = true;
        _statusMessage = 'Connecting to ${parsed.ip}:${parsed.port}…';
      });
      await services.room.joinByAddress(
        parsed.ip,
        parsed.port,
        joinCode: parsed.code ?? _code,
        name: name,
        charId: charId,
      );
      _onRoom();
      return;
    }

    if (_code.length < 5) {
      _focus.requestFocus();
      return;
    }

    setState(() {
      _joining = true;
      _statusMessage = 'Looking for room $_code on your network…';
    });
    await services.room.joinRoom(joinCode: _code, name: name, charId: charId);
    _onRoom();
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppServices.instance.settingsStore.settings;
    final me = charById(settings.favoriteChar);
    final tiki = charById(CharId.tiki);
    final scale = DesignScale.of(context);
    final remaining = 5 - _code.length;

    return TropicalBackground(
      image: tiki.artAsset,
      // Web: linear-gradient(rgba(10,40,80,.72), rgba(20,24,52,.86)) + blur-sm
      gradientColors: const [Color(0xB80A2850), Color(0xDB141834)],
      imageBlur: 4,
      particles: false,
      child: SafeArea(
        child: Column(
          children: [
            ScreenHeader(
              title: 'JOIN A ROOM',
              subtitle: 'Get the code from the host\'s screen, scan their QR, or enter host IP.',
              onBack: widget.onBack,
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 720;
                  final entry = _CodeEntryPanel(
                    code: _code,
                    controller: _controller,
                    addressController: _addressController,
                    focus: _focus,
                    onChanged: _onCodeChanged,
                    onAddressChanged: _onAddressChanged,
                    onJoin: _join,
                    remaining: remaining,
                    joining: _joining,
                    statusMessage: _statusMessage,
                    me: me,
                    nickname: settings.nickname,
                  );
                  final aside = _HowToPanel(onHost: widget.onHost);

                  final padding = scale.insets(left: 12, right: 12, bottom: 12);

                  if (wide) {
                    return Padding(
                      padding: padding,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(flex: 7, child: entry),
                          SizedBox(width: scale.s(24)),
                          Expanded(flex: 4, child: aside),
                        ],
                      ),
                    );
                  }

                  return ListView(
                    padding: padding,
                    children: [
                      entry,
                      SizedBox(height: scale.s(16)),
                      aside,
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Parsed join target from QR deep link, `ip:port`, or bare IP.
({String ip, int port, String? code})? parseJoinTarget(String raw) {
  final link = parseSplatikJoinLink(raw);
  if (link != null && link.ip.isNotEmpty) {
    return link;
  }
  final t = raw.trim();
  if (t.isEmpty) return null;
  final hostPort = RegExp(r'^([\d.]+):(\d+)$').firstMatch(t);
  if (hostPort != null) {
    return (
      ip: hostPort.group(1)!,
      port: int.parse(hostPort.group(2)!),
      code: null,
    );
  }
  if (RegExp(r'^\d+\.\d+\.\d+\.\d+$').hasMatch(t)) {
    return (ip: t, port: lanTcpBase, code: null);
  }
  return null;
}

({String ip, int port, String? code})? parseSplatikJoinLink(String raw) {
  final t = raw.trim();
  if (!t.toLowerCase().startsWith('splatik://')) return null;
  final uri = Uri.parse(t);
  final code = (uri.queryParameters['code'] ?? '').toUpperCase();
  final ip = uri.queryParameters['ip'] ?? '';
  final portStr = uri.queryParameters['port'];
  final port = portStr != null ? int.tryParse(portStr) : null;
  if (ip.isNotEmpty && port != null) {
    return (ip: ip, port: port, code: code.isEmpty ? null : code);
  }
  // Code-only links rely on UDP discovery (port unused). Do not assume lanTcpBase
  // — host may fall back to an ephemeral port when 28766 is busy.
  if (code.length == 5) {
    return (ip: '', port: 0, code: code);
  }
  final segments = uri.pathSegments;
  if (segments.isNotEmpty) {
    final seg = segments.last.toUpperCase();
    if (seg.length == 5) {
      return (ip: '', port: 0, code: seg);
    }
  }
  return null;
}

class _CodeEntryPanel extends StatelessWidget {
  const _CodeEntryPanel({
    required this.code,
    required this.controller,
    required this.addressController,
    required this.focus,
    required this.onChanged,
    required this.onAddressChanged,
    required this.onJoin,
    required this.remaining,
    required this.joining,
    required this.statusMessage,
    required this.me,
    required this.nickname,
  });

  final String code;
  final TextEditingController controller;
  final TextEditingController addressController;
  final FocusNode focus;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onAddressChanged;
  final VoidCallback onJoin;
  final int remaining;
  final bool joining;
  final String? statusMessage;
  final Character me;
  final String nickname;

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    final canJoin =
        joining || code.length >= 5 || addressController.text.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: SplatikColors.ocean,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: SplatikColors.ink, width: 4),
        boxShadow: const [
          BoxShadow(color: Color(0xFF005391), offset: Offset(0, -7)),
          BoxShadow(color: SplatikColors.ink, offset: Offset(0, 7)),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: SplatikColors.ink2,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: SplatikColors.ink, width: 3),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: SplatikColors.cream,
                        shape: BoxShape.circle,
                        border: Border.all(color: SplatikColors.ink, width: 3),
                        boxShadow: const [
                          BoxShadow(
                            color: SplatikColors.ink,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const IconMultiplayer(size: 28),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Transform(
                            alignment: Alignment.centerLeft,
                            transform: Matrix4.skewX(-0.1),
                            child: StrokeInkText(
                              'ROOM CODE',
                              style: splatikDisplay(
                                fontSize: scale.isShort ? 20 : 28,
                                color: Colors.white,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                          if (!scale.isShort)
                            Text(
                              '5 letters or numbers · or paste QR / host IP below',
                              style: splatikBody(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: SplatikColors.cream.withValues(
                                  alpha: 0.75,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () => focus.requestFocus(),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Opacity(
                          opacity: 0,
                          child: TextField(
                            controller: controller,
                            focusNode: focus,
                            onChanged: onChanged,
                            inputFormatters: [
                              LengthLimitingTextInputFormatter(5),
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[A-Za-z0-9]'),
                              ),
                            ],
                            textCapitalization: TextCapitalization.characters,
                            autocorrect: false,
                            enableSuggestions: false,
                            onSubmitted: (_) => onJoin(),
                          ),
                        ),
                      ),
                      Row(
                        children: List.generate(5, (i) {
                          final ch = i < code.length ? code[i] : null;
                          final cursor = i == code.length;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                left: i == 0 ? 0 : 4,
                                right: i == 4 ? 0 : 4,
                              ),
                              child: AspectRatio(
                                aspectRatio: scale.isShort ? 5 / 4 : 4 / 5,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: ch != null
                                        ? SplatikColors.cream
                                        : SplatikColors.ink3,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: cursor
                                          ? SplatikColors.ocean
                                          : SplatikColors.ink,
                                      width: cursor ? 3 : 3,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: SplatikColors.ink,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: Text(
                                      ch ?? '',
                                      style: splatikDisplay(
                                        fontSize: scale.isShort ? 28 : 40,
                                        color: SplatikColors.ink,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: addressController,
                  onChanged: onAddressChanged,
                  decoration: InputDecoration(
                    hintText: 'Host IP · ip:port · paste splatik:// QR link',
                    hintStyle: splatikBody(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: SplatikColors.cream.withValues(alpha: 0.5),
                    ),
                    filled: true,
                    fillColor: SplatikColors.ink3,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: SplatikColors.ink,
                        width: 3,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: SplatikColors.ink,
                        width: 3,
                      ),
                    ),
                  ),
                  style: splatikBody(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: SplatikColors.cream,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: scale.isShort ? 28 : 40,
                  child: _StatusLine(
                    code: code,
                    remaining: remaining,
                    joining: joining,
                    statusMessage: statusMessage,
                  ),
                ),
                const SizedBox(height: 12),
                ArcadeButton(
                  tone: ArcadeTone.blue,
                  size: ArcadeButtonSize.lg,
                  fullWidth: true,
                  disabled: !canJoin,
                  onPressed: onJoin,
                  child: Text(joining ? 'JOINING…' : 'JOIN ROOM'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
            child: Row(
              children: [
                CharacterFrame(char: me, size: 32),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Joining as $nickname · ${me.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: splatikBody(
                      fontSize: scale.isShort ? 11 : 13,
                      fontWeight: FontWeight.w900,
                      color: SplatikColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({
    required this.code,
    required this.remaining,
    required this.joining,
    required this.statusMessage,
  });

  final String code;
  final int remaining;
  final bool joining;
  final String? statusMessage;

  @override
  Widget build(BuildContext context) {
    if (statusMessage != null && statusMessage!.isNotEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: joining
              ? SplatikColors.ocean.withValues(alpha: 0.9)
              : SplatikColors.danger.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: SplatikColors.ink, width: 3),
        ),
        child: Text(
          statusMessage!,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: splatikBody(
            fontSize: 13,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
      );
    }
    if (code.length < 5) {
      return Text(
        '$remaining to go',
        style: splatikBody(
          fontSize: 14,
          fontWeight: FontWeight.w800,
          color: SplatikColors.cream.withValues(alpha: 0.6),
        ),
      );
    }
    return Text(
      'Ready. Press Join or Enter.',
      style: splatikBody(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        color: SplatikColors.mint,
      ),
    );
  }
}

class _HowToPanel extends StatelessWidget {
  const _HowToPanel({this.onHost});

  final VoidCallback? onHost;

  static const _steps = [
    'Put every device on the same Wi-Fi, or join one phone’s hotspot.',
    'On one device, choose Host a Room and press Create Room.',
    'Scan its QR with your camera, or type its 5-letter code here.',
  ];

  @override
  Widget build(BuildContext context) {
    final scale = DesignScale.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SplatikColors.ink.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Transform(
            alignment: Alignment.centerLeft,
            transform: Matrix4.skewX(-0.1),
            child: StrokeInkText(
              'HOW TO CONNECT',
              style: splatikDisplay(
                fontSize: scale.isShort ? 16 : 20,
                color: SplatikColors.gold,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _steps.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: scale.isShort ? 20 : 28,
                  height: scale.isShort ? 20 : 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: SplatikColors.gold,
                    shape: BoxShape.circle,
                    border: Border.all(color: SplatikColors.ink, width: 3),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: splatikDisplay(
                      fontSize: scale.isShort ? 10 : 12,
                      color: SplatikColors.ink,
                      fontStyle: FontStyle.normal,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      _steps[i],
                      style: splatikBody(
                        fontSize: scale.isShort ? 11 : 13,
                        fontWeight: FontWeight.w800,
                        color: SplatikColors.cream.withValues(alpha: 0.9),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          if (!scale.isShort) ...[
            const Divider(color: Color(0x26FFF1D6)),
            Text(
              'Game traffic stays between your devices. They only need internet for a second to find each other, so a phone hotspot with data works.',
              style: splatikBody(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: SplatikColors.cream.withValues(alpha: 0.65),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ArcadeButton(
                tone: ArcadeTone.mint,
                size: ArcadeButtonSize.sm,
                onPressed: onHost,
                child: const Text('HOST INSTEAD'),
              ),
              if (!scale.isShort)
                Text(
                  'No code? Start a room yourself.',
                  style: splatikBody(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: SplatikColors.cream.withValues(alpha: 0.6),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
