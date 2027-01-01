import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../core/theme.dart';
import 'game_character.dart';
import 'sticker_avatar.dart';

/// Who has finished and who is still thinking. Tap a friend to poke them.
class WaitingView extends StatelessWidget {
  const WaitingView({
    super.key,
    required this.donePlayerIds,
    required this.players,
    required this.currentUserId,
    required this.judging,
    required this.live,
    this.youDone = false,
    this.title,
    this.body,
  });

  /// Players who have already sent their move for this round.
  final List<String> donePlayerIds;
  final List<PlayerView> players;
  final String currentUserId;

  /// True while waiting after judging, false while waiting after answers.
  final bool judging;
  final bool live;

  /// True when the local player has just sent an action and the next view
  /// has not arrived yet, so they already count as finished.
  final bool youDone;

  /// Overrides for games whose wait is not the standard answers/judging one.
  final String? title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final heading = title ?? (judging ? 'Review sent' : 'Answers sent');
    final message =
        body ??
        (judging
            ? 'Waiting for the others to finish judging.'
            : 'Waiting for the others to finish writing.');
    final done = {...donePlayerIds};
    if (youDone) done.add(currentUserId);

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            GSpace.md,
            GSpace.md,
            GSpace.md,
            GSpace.lg,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - GSpace.xl).clamp(0, 9999),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      heading,
                      textAlign: TextAlign.center,
                      style: GText.headline.copyWith(color: ink),
                    ),
                    const SizedBox(height: GSpace.sm),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: GText.body.copyWith(
                        color: ink.withValues(alpha: 0.75),
                      ),
                    ),
                    const SizedBox(height: GSpace.md),
                    TypingDots(
                      color: ink,
                      semanticLabel: judging
                          ? 'Waiting for other players to judge'
                          : 'Waiting for other players to answer',
                    ),
                    const SizedBox(height: GSpace.md),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: GSpace.md,
                      runSpacing: GSpace.md,
                      children: [
                        for (final player in players)
                          _WaitingPlayer(
                            key: ValueKey('waiting-${player.userId}'),
                            player: player,
                            done: done.contains(player.userId),
                            judging: judging,
                            live: live,
                            isYou: player.userId == currentUserId,
                            character: player.character,
                          ),
                      ],
                    ),
                    const SizedBox(height: GSpace.md),
                    Text(
                      'Tap a friend to poke them.',
                      textAlign: TextAlign.center,
                      style: GText.label.copyWith(
                        color: ink.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WaitingPlayer extends StatelessWidget {
  const _WaitingPlayer({
    super.key,
    required this.player,
    required this.done,
    required this.judging,
    required this.live,
    required this.isYou,
    required this.character,
  });

  final PlayerView player;
  final bool done;
  final bool judging;
  final bool live;
  final bool isYou;
  final String? character;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final mood = !live
        ? CharacterMood.asleep
        : done
        ? CharacterMood.ready
        : CharacterMood.thinking;
    final status = done
        ? 'Finished'
        : judging
        ? 'Judging…'
        : 'Writing…';
    final statusLabel = done
        ? 'finished'
        : judging
        ? 'still judging'
        : 'still writing';

    return SizedBox(
      width: 104,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          StickerAvatar(
            userId: player.userId,
            name: player.name,
            character: character,
            size: 84,
            mood: mood,
            isYou: isYou,
            isHost: player.isHost,
            statusLabel: statusLabel,
          ),
          const SizedBox(height: GSpace.xs),
          Text(
            player.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: GText.label.copyWith(color: ink),
          ),
          Text(
            status,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: GText.label.copyWith(
              color: ink.withValues(alpha: 0.6),
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
