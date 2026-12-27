import 'dart:async';
import 'dart:math' as math;

import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import 'game_character.dart';
import 'sticker_avatar.dart';

/// An open area with the room's characters scattered on it. Drag a sticker
/// to move it and flick it to send it sliding. An empty outline invites a
/// friend while only one player is in.
class PlayerStage extends StatefulWidget {
  const PlayerStage({
    super.key,
    required this.players,
    required this.currentUserId,
    this.currentCharacter,
    this.live = true,
  });

  final List<PlayerView> players;
  final String currentUserId;

  /// The wobbo character chosen on this phone for [currentUserId].
  final String? currentCharacter;

  /// While reconnecting everyone's character sleeps.
  final bool live;

  static const double topInset = 44;
  static const double bottomInset = 4;

  /// The stage grows as more players join: two players to a row, with room
  /// for each sticker to stand apart without touching.
  static double heightFor(int players) {
    final rows = (players / 2).ceil();
    if (rows <= 2) return 320;
    // 136 = one sticker plus a 24 dp gap between rows.
    return ((136 * (rows - 1) + 160) / 20).ceil() * 20.0;
  }

  @override
  State<PlayerStage> createState() => _PlayerStageState();
}

class _PlayerStageState extends State<PlayerStage>
    with SingleTickerProviderStateMixin {
  final Map<String, Offset> _places = {};
  final Set<String> _waving = {};
  final Map<String, Timer> _waveTimers = {};

  late final AnimationController _flickController;
  String? _flickId;
  Offset _flickFrom = Offset.zero;
  Offset _flickTo = Offset.zero;
  Size _freeSize = Size.zero;
  double _itemSize = 112;

  @override
  void initState() {
    super.initState();
    _flickController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    )..addListener(_tickFlick);
    _resetPlaces();
  }

  @override
  void didUpdateWidget(PlayerStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldIds = oldWidget.players.map((p) => p.userId).toSet();
    final newIds = widget.players.map((p) => p.userId).toSet();
    final joined = newIds.difference(oldIds);

    if (oldIds.length != newIds.length ||
        !oldIds.containsAll(newIds) ||
        _places.length != newIds.length) {
      _stopFlick();
      _resetPlaces();
    }

    if (widget.live && joined.isNotEmpty) {
      for (final id in joined) {
        _startWave(id);
      }
    }
    for (final id in oldIds.difference(newIds)) {
      _waving.remove(id);
      _waveTimers.remove(id)?.cancel();
    }
  }

  @override
  void dispose() {
    _flickController.dispose();
    for (final timer in _waveTimers.values) {
      timer.cancel();
    }
    super.dispose();
  }

  void _resetPlaces() {
    _places.clear();
    final layout = _layoutFor(widget.players.length);
    for (var i = 0; i < widget.players.length; i++) {
      _places[widget.players[i].userId] = layout[i];
    }
  }

  void _startWave(String userId) {
    _waving.add(userId);
    _waveTimers[userId]?.cancel();
    _waveTimers[userId] = Timer(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      setState(() => _waving.remove(userId));
    });
  }

  void _stopFlick() {
    if (_flickId == null) return;
    _flickController.stop();
    _flickId = null;
  }

  void _onPanStart(String userId) {
    _stopFlick();
  }

  void _onPanUpdate(String userId, Offset delta) {
    if (_freeSize.width <= 0 || _freeSize.height <= 0) return;
    if (_flickId == userId) _stopFlick();
    final place = _places[userId] ?? Offset.zero;
    setState(() {
      _places[userId] = Offset(
        (place.dx + delta.dx / _freeSize.width).clamp(0.0, 1.0),
        (place.dy + delta.dy / _freeSize.height).clamp(0.0, 1.0),
      );
    });
  }

  void _onPanEnd(String userId, Velocity velocity) {
    if (_freeSize.width <= 0 || _freeSize.height <= 0) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    if (velocity.pixelsPerSecond.distance < 180) return;

    final from = _places[userId] ?? Offset.zero;
    final to = Offset(
      (from.dx + velocity.pixelsPerSecond.dx * 0.16 / _freeSize.width).clamp(
        0.0,
        1.0,
      ),
      (from.dy + velocity.pixelsPerSecond.dy * 0.16 / _freeSize.height).clamp(
        0.0,
        1.0,
      ),
    );
    if (to == from) return;
    _flickId = userId;
    _flickFrom = from;
    _flickTo = to;
    _flickController.forward(from: 0);
  }

  void _onPanCancel(String userId) {
    if (_flickId == userId) _stopFlick();
  }

  void _tickFlick() {
    final id = _flickId;
    if (id == null) return;
    final t = Curves.easeOutCubic.transform(_flickController.value);
    setState(() {
      _places[id] = Offset.lerp(_flickFrom, _flickTo, t)!;
    });
    if (_flickController.isCompleted) _flickId = null;
  }

  @override
  Widget build(BuildContext context) {
    final players = widget.players;
    final stageHeight = PlayerStage.heightFor(players.length);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final itemSize = width < 340 ? 96.0 : 112.0;
        final freeW = math.max(0.0, width - itemSize);
        final freeH = math.max(
          0.0,
          stageHeight -
              itemSize -
              PlayerStage.topInset -
              PlayerStage.bottomInset,
        );
        _freeSize = Size(freeW, freeH);
        _itemSize = itemSize;

        return SizedBox(
          height: stageHeight,
          width: double.infinity,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (players.length == 1)
                Positioned(
                  left: freeW * 0.6 + (itemSize - itemSize * 0.82) / 2,
                  top: PlayerStage.topInset + freeH * 0.36,
                  child: _InviteSlot(size: itemSize * 0.82),
                ),
              for (var i = 0; i < players.length; i++)
                _buildPlayer(context, players[i], i, freeW, freeH),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPlayer(
    BuildContext context,
    PlayerView player,
    int index,
    double freeW,
    double freeH,
  ) {
    final place =
        _places[player.userId] ?? _layoutFor(widget.players.length)[index];
    final mood = !widget.live
        ? CharacterMood.asleep
        : _waving.contains(player.userId)
        ? CharacterMood.wave
        : CharacterMood.idle;

    return Positioned(
      key: ValueKey('place-${player.userId}'),
      left: place.dx * freeW,
      top: PlayerStage.topInset + place.dy * freeH,
      width: _itemSize,
      height: _itemSize,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onPanStart: (_) => _onPanStart(player.userId),
        onPanUpdate: (details) => _onPanUpdate(player.userId, details.delta),
        onPanEnd: (details) => _onPanEnd(player.userId, details.velocity),
        onPanCancel: () => _onPanCancel(player.userId),
        child: StickerAvatar(
          key: ValueKey('player-${player.userId}'),
          userId: player.userId,
          name: player.name,
          character: player.userId == widget.currentUserId
              ? widget.currentCharacter
              : null,
          heroTag: player.userId == widget.currentUserId
              ? 'character-${player.userId}'
              : null,
          size: _itemSize,
          mood: mood,
          isYou: player.userId == widget.currentUserId,
          isHost: player.isHost,
        ),
      ),
    );
  }

  /// Scattered slots in fractions of the free area. Rows sit one sticker
  /// apart and columns take turns drifting left or right, so a bigger room
  /// always looks composed rather than stacked.
  List<Offset> _layoutFor(int count) {
    switch (count) {
      case 0:
        return const [];
      case 1:
        return const [Offset(0.12, 0.32)];
      case 2:
        return const [Offset(0.06, 0.04), Offset(0.64, 0.84)];
      case 3:
        return const [
          Offset(0.02, 0.0),
          Offset(0.62, 0.12),
          Offset(0.26, 0.88),
        ];
      case 4:
        return const [
          Offset(0.02, 0.0),
          Offset(0.66, 0.06),
          Offset(0.08, 0.84),
          Offset(0.64, 0.92),
        ];
      default:
        final rows = (count / 2).ceil();
        return [
          for (var i = 0; i < count; i++)
            () {
              final row = i ~/ 2;
              final col = i % 2;
              final fx = col == 0
                  ? (row.isEven ? 0.02 : 0.10)
                  : (row.isEven ? 0.78 : 0.66);
              final fy = rows == 1 ? 0.5 : row / (rows - 1);
              return Offset(fx.clamp(0.0, 1.0), fy.clamp(0.0, 1.0));
            }(),
        ];
    }
  }
}

/// The empty spot in the stage while there is only one player.
class _InviteSlot extends StatelessWidget {
  const _InviteSlot({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _DashedCirclePainter(
          color: scheme.onSurface.withValues(alpha: 0.35),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: size - 28,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_rounded,
                      size: 24,
                      color: scheme.onSurface.withValues(alpha: 0.65),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Invite a friend',
                      textAlign: TextAlign.center,
                      style: GText.label.copyWith(
                        color: scheme.onSurface.withValues(alpha: 0.75),
                        height: 16 / 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const dash = 7.0;
    const gap = 6.0;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final radius = math.min(size.width, size.height) / 2 - 1;
    final path = Path()
      ..addOval(
        Rect.fromCircle(center: size.center(Offset.zero), radius: radius),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter oldDelegate) =>
      oldDelegate.color != color;
}
