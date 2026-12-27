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
              const GameCharacter.named(
                character: 'ada',
                size: 120,
                semanticLabel: 'Ada, your guide',
              ),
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
