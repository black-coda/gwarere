import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/entry_intent.dart';
import '../../../core/theme.dart';
import '../../../ui/floating_bits.dart';
import '../../../ui/g_buttons.dart';
import '../../../ui/game_character.dart';
import '../../home/view/signed_in_flow.dart';
import '../../lobby/data/lobby_tour_store.dart';
import '../../lobby/data/room_repository.dart';
import '../../onboarding/onboarding_store.dart';
import '../../onboarding/view/onboarding_flow.dart';
import '../session_cubit.dart';

/// Shows a calm loading screen until the player has a session. New players go
/// through the five-step first run; returning players go straight to the app.
///
/// The loading screen also waits for [NameReveal] to play through, so the app
/// never cuts its entrance animation short.
class SessionGate extends StatefulWidget {
  const SessionGate({
    super.key,
    required this.roomRepository,
    required this.lobbyTourStore,
  });

  final RoomRepository roomRepository;
  final LobbyTourStore lobbyTourStore;

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  /// Set when onboarding ends so the signed-in flow opens the chosen place.
  EntryIntent? _entry;

  /// Set once [NameReveal] has played through, so the splash is only left
  /// after its entrance animation has finished.
  bool _revealFinished = false;

  void _onRevealFinished() {
    if (_revealFinished || !mounted) return;
    setState(() => _revealFinished = true);
  }

  /// Reduced motion shows the finished frame straight away, so it never waits.
  bool _revealIsDone(BuildContext context) =>
      _revealFinished || MediaQuery.disableAnimationsOf(context);

  Widget get _startingView =>
      _StartingView(onRevealFinished: _onRevealFinished);

  Future<void> _finishOnboarding(
    OnboardingProgress progress,
    EntryIntent entry,
  ) async {
    final cubit = context.read<SessionCubit>();
    setState(() => _entry = entry);
    try {
      await cubit.completeOnboarding(progress);
    } catch (_) {
      if (mounted) setState(() => _entry = null);
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SessionCubit, SessionState>(
      builder: (context, state) {
        final Widget next = switch (state) {
          // A broken session is worth showing at once; everything else waits
          // for the splash animation to play through.
          SessionFailed(:final message) => _FailedView(message: message),
          SessionStarting() => _startingView,
          _ when !_revealIsDone(context) => _startingView,
          SessionSignedIn(
            userId: final String userId,
            name: final String? name,
            onboarded: false,
            onboarding: final OnboardingProgress onboarding,
          ) =>
            OnboardingFlow(
              key: ValueKey('onboarding-$userId'),
              userId: userId,
              progress: onboarding,
              initialName: name,
              onFinished: _finishOnboarding,
            ),
          SessionSignedIn(
            userId: final String userId,
            name: final String name,
            character: final String character,
            onboarded: true,
          ) =>
            RepositoryProvider<RoomRepository>.value(
              value: widget.roomRepository,
              child: SignedInFlow(
                userId: userId,
                playerName: name,
                character: character,
                lobbyTourStore: widget.lobbyTourStore,
                initialIntent: _entry,
                onEntryHandled: () => _entry = null,
              ),
            ),
          SessionSignedIn(
            userId: final String userId,
            name: final String? name,
            onboarding: final OnboardingProgress onboarding,
          ) =>
            OnboardingFlow(
              key: ValueKey('onboarding-$userId'),
              userId: userId,
              progress: onboarding,
              initialName: name,
              onFinished: _finishOnboarding,
            ),
        };
        if (MediaQuery.disableAnimationsOf(context)) return next;
        // Hand the player over with a soft crossfade rather than a hard cut.
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: next,
        );
      },
    );
  }
}

class _StartingView extends StatelessWidget {
  const _StartingView({required this.onRevealFinished});

  /// Fires when [NameReveal] has played through.
  final VoidCallback onRevealFinished;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Stack(
        children: [
          // The drifting dice and stars Home sits on, so the very first
          // screen already belongs to the app.
          const Positioned.fill(child: FloatingBits()),
          Positioned.fill(
            child: SafeArea(
              // The scene takes whatever is left over after the copy
              // underneath, so it always fits the screen it lands on.
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(child: NameReveal(onFinished: onRevealFinished)),
                  const SizedBox(height: GSpace.md),
                  CircularProgressIndicator(
                    color: scheme.onSurface,
                    semanticsLabel: 'Starting Gwaréré',
                  ),
                  const SizedBox(height: GSpace.md),
                  Text(
                    'Getting things ready…',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FailedView extends StatelessWidget {
  const _FailedView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: StickerEmpty(
          sticker: 'offline',
          title: 'Could not connect',
          body: message,
          action: GStickerButton(
            label: 'Try again',
            sticker: 'ada',
            onTap: () => context.read<SessionCubit>().start(),
            height: 72,
          ),
        ),
      ),
    );
  }
}

class NameReveal extends StatefulWidget {
  const NameReveal({super.key, this.onFinished});

  /// Called once the reveal has played through, so a caller can hold its flow
  /// until the entrance animation is over. Reduced motion reports on the first
  /// frame; skipping or replaying the scene reports again.
  final VoidCallback? onFinished;

  @override
  State<NameReveal> createState() => _NameRevealState();
}

class _NameRevealState extends State<NameReveal>
    with SingleTickerProviderStateMixin {
  // The three that swing in, with their language for the screen reader.
  // Start angle and landing place are dealt fresh in [initState], so no two
  // mascots ever share a spot on the circle or in the row.
  static const _cast = [
    ('baba', 'Hausa'),
    ('tomiwa', 'Yoruba'),
    ('ada', 'Igbo'),
  ];

  /// Three evenly spaced starting points on the upper half of the circle.
  static const _starts = [150.0, 90.0, 30.0];

  /// character, language, start angle, final place (0 = left)
  late final List<(String, String, double, int)> _mascots;

  /// Breathing room under the mascots for the word to sit in.
  static const _sceneSlack = 24.0;

  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _mascots = _shuffleCast();
    _controller.addStatusListener(_handleStatus);
  }

  /// Deals the cast a start angle and a landing place, each used once.
  static List<(String, String, double, int)> _shuffleCast() {
    final random = math.Random();
    final starts = [..._starts]..shuffle(random);
    final places = [0, 1, 2]..shuffle(random);
    return [
      for (var i = 0; i < _cast.length; i++)
        (_cast[i].$1, _cast[i].$2, starts[i], places[i]),
    ];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || widget.onFinished == null) {
      return;
    }
    // Report on the next frame: reduced motion jumps the controller to its end
    // from inside the build phase, and callers may want to setState.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onFinished?.call();
    });
  }

  void _handleTap() {
    // Reduced motion already shows the finished frame, so there is nothing to
    // skip and nothing worth replaying.
    if (MediaQuery.disableAnimationsOf(context)) return;
    if (_controller.isAnimating) {
      _controller.value = 1; // Skip.
    } else {
      _controller.forward(from: 0); // Replay.
    }
  }

  double _part(double from, double to, Curve curve) =>
      Interval(from, to, curve: curve).transform(_controller.value);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // Tap to skip. Tap again to replay.
      onTap: _handleTap,
      child: LayoutBuilder(
        builder: (context, box) => AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => _scene(box.maxWidth, box.maxHeight),
        ),
      ),
    );
  }

  /// The mascots swing around a circle and settle into a row above the word,
  /// so the scene is as tall as it is wide. It scales down to the space it is
  /// given, and the radius keeps every mascot box inside the circle at any
  /// angle, so nothing spills off the screen.
  Widget _scene(double width, double height) {
    final double room = height.isFinite ? height - _sceneSlack : width;
    final double w = math.max(0.0, math.min(width, room));
    final double size = w * 0.28;
    final double radius = (w - size) / 2;
    final double turn = _part(0, 0.55, Curves.easeInOutCubic);
    final double line = _part(0.55, 0.78, Curves.easeOutBack);
    final double show = _part(0.70, 0.80, Curves.easeIn);
    final double join = _part(0.82, 1, Curves.easeInOutCubic);
    final double rowTop = radius / 2;
    final double sceneHeight = radius * 2 + size + _sceneSlack;

    return SizedBox(
      width: w,
      height: sceneHeight,
      child: Stack(
        children: [
          for (final (name, language, start, place) in _mascots)
            _mascot(
              name,
              language,
              start,
              place,
              width: w,
              height: sceneHeight,
              size: size,
              radius: radius,
              turn: turn,
              line: line,
            ),
          Positioned(
            left: 0,
            right: 0,
            top: rowTop + size + 12,
            child: Opacity(
              opacity: show,
              child: Semantics(
                label: 'Gwaréré',
                excludeSemantics: true,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final part in const ['Gw', 'a', 'réré'])
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: w * 0.07 * (1 - join),
                          ),
                          child: Text(
                            part,
                            style: const TextStyle(
                              fontSize: 48,
                              fontFamily: GFonts.rogue,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mascot(
    String name,
    String language,
    double start,
    int place, {
    required double width,
    required double height,
    required double size,
    required double radius,
    required double turn,
    required double line,
  }) {
    final angle = (start - 360 * turn) * math.pi / 180;
    final onCircle = Offset(
      width / 2 + radius * math.cos(angle) - size / 2,
      radius * (1 - math.sin(angle)),
    );
    final inRow = Offset(width * (2 * place + 1) / 6 - size / 2, radius / 2);
    final position = Offset.lerp(onCircle, inRow, line)!;
    // The row snaps with a back curve, which overshoots: hold the box inside
    // the scene so the outermost mascot never leaves the screen.
    final x = position.dx.clamp(0.0, width - size).toDouble();
    final y = position.dy.clamp(0.0, height - size).toDouble();

    return Positioned(
      left: x,
      top: y,
      width: size,
      child: GameCharacter.named(
        character: name,
        size: size,
        semanticLabel: '$language mascot',
      ),
    );
  }
}
