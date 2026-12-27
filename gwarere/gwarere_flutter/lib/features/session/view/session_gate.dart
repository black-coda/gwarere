import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/entry_intent.dart';
import '../../../core/theme.dart';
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
        return switch (state) {
          SessionStarting() => const _StartingView(),
          SessionFailed(:final message) => _FailedView(message: message),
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
      },
    );
  }
}

class _StartingView extends StatelessWidget {
  const _StartingView();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // const GameCharacter.named(
              //   character: 'ada',
              //   size: 120,
              //   semanticLabel: 'Ada, your guide',
              // ),
              NameReveal(),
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
  const NameReveal({super.key});

  @override
  State<NameReveal> createState() => _NameRevealState();
}

class _NameRevealState extends State<NameReveal>
    with SingleTickerProviderStateMixin {
  // character, language, start angle, final place (0 = left)
  static const _mascots = [
    ('baba', 'Hausa', 150.0, 1),
    ('tomiwa', 'Yoruba', 90.0, 2),
    ('ada', 'Igbo', 30.0, 0),
  ];

  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );
  bool _started = false;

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

  double _part(double from, double to, Curve curve) =>
      Interval(from, to, curve: curve).transform(_controller.value);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // Tap to skip. Tap again to replay.
      onTap: () => _controller.isAnimating
          ? _controller.value = 1
          : _controller.forward(from: 0),
      child: LayoutBuilder(
        builder: (context, box) => AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => _scene(box.maxWidth),
        ),
      ),
    );
  }

  Widget _scene(double width) {
    final size = width * 0.28;
    final radius = (width - size) / (2 * math.cos(math.pi / 6));
    final turn = _part(0, 0.55, Curves.easeInOutCubic);
    final line = _part(0.55, 0.78, Curves.easeOutBack);
    final show = _part(0.70, 0.80, Curves.easeIn);
    final join = _part(0.82, 1, Curves.easeInOutCubic);
    final rowTop = radius / 2;

    return SizedBox(
      width: width,
      height: radius * 2 + size + 24,
      child: Stack(
        children: [
          for (final (name, language, start, place) in _mascots)
            _mascot(
              name,
              language,
              start,
              place,
              width: width,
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
                            horizontal: width * 0.07 * (1 - join),
                          ),
                          child: Text(
                            part,
                            style: const TextStyle(
                              fontSize: 48,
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

    return Positioned(
      left: position.dx,
      top: position.dy,
      width: size,
      child: GameCharacter.named(
        character: name,
        size: size,
        semanticLabel: '$language mascot',
      ),
    );
  }
}


