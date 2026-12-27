import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/theme.dart';
import '../../../ui/banner.dart';
import '../../../ui/g_buttons.dart';
import '../../../ui/game_character.dart';
import '../../../ui/pill_button.dart';
import '../../lobby/bloc/room_bloc.dart';

/// Home: your character, the game on offer, and the two ways into a room.
///
/// Your character sits on a calm white card and travels to the lobby with a
/// [Hero]. One main action: Create room (a wobbo WorkButton because it waits
/// for the server). Join and Change name stay soft.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.userId,
    required this.playerName,
    required this.character,
    required this.onChangeName,
    required this.onJoinRoom,
  });

  final String userId;
  final String playerName;

  /// The wobbo character the player picked for themselves.
  final String character;
  final VoidCallback onChangeName;
  final VoidCallback onJoinRoom;

  static const String gameId = 'npat';
  static const int duplicatePoints = 5;

  Future<bool> _create(BuildContext context) async {
    final bloc = context.read<RoomBloc>();
    if (bloc.state is RoomSubmitting) return false;
    final outcome = bloc.stream.firstWhere((state) => state is! RoomSubmitting);
    bloc.add(
      RoomCreateRequested(
        name: playerName,
        gameId: gameId,
        duplicatePoints: duplicatePoints,
      ),
    );
    try {
      final next = await outcome;
      return next is RoomConnecting || next is RoomLive;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ink = scheme.onSurface;
    final roomState = context.select<RoomBloc, RoomState>((bloc) => bloc.state);
    final submitting = roomState is RoomSubmitting;
    final message = roomState is RoomActionFailed ? roomState.message : null;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            GSpace.md,
            GSpace.md,
            GSpace.md,
            GSpace.lg,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Enter(
                    order: 0,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: GSpace.sm,
                      runSpacing: GSpace.xs,
                      children: [
                        Text(
                          'Gwaréré',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontFamily: GFonts.rogue,
                          ),
                        ),
                        Bouncy(
                          onTap: submitting ? null : onChangeName,
                          semanticLabel: 'Change name',
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: 48,
                              minWidth: 48,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.edit_rounded,
                                    size: 18,
                                    color: ink.withValues(
                                      alpha: submitting ? 0.42 : 1,
                                    ),
                                  ),
                                  const SizedBox(width: GSpace.xs),
                                  Flexible(
                                    child: Text(
                                      'Change name',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GText.label.copyWith(
                                        color: ink.withValues(
                                          alpha: submitting ? 0.42 : 1,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: GSpace.sm),
                  Enter(
                    order: 1,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(
                        GSpace.md,
                        GSpace.lg,
                        GSpace.md,
                        GSpace.lg,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(GRadius.card),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Hero(
                            tag: 'character-$userId',
                            child: GameCharacter.forUser(
                              userId: userId,
                              character: character,
                              size: 168,
                              semanticLabel: '$playerName, your character',
                            ),
                          ),
                          const SizedBox(height: GSpace.md),
                          Text(
                            'Playing as $playerName',
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GText.title.copyWith(
                              fontSize: 18,
                              height: 24 / 18,
                              color: ink,
                              fontFamily: GFonts.heading,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: GSpace.lg),
                  if (message != null) ...[
                    Enter(
                      order: 3,
                      child: GBanner(
                        message: message,
                        tone: GBannerTone.error,
                      ),
                    ),
                    const SizedBox(height: GSpace.md),
                  ],
                  Enter(
                    order: 4,
                    child: GWorkButton(
                      key: const ValueKey('create-room-button'),
                      label: 'Create room',
                      done: 'Create room',
                      failed: 'Try again',
                      working: 'creating',
                      sticker: character,
                      onTap: () => _create(context),
                    ),
                  ),
                  const SizedBox(height: GSpace.sm),
                  Enter(
                    order: 5,
                    child: SoftButton(
                      label: 'Join room',
                      icon: Icons.login_rounded,
                      onPressed: submitting ? null : onJoinRoom,
                    ),
                  ),
                  const SizedBox(height: GSpace.lg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
