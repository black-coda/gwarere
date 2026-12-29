import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/theme.dart';
import '../../../ui/g_buttons.dart';
import '../../../ui/game_character.dart';
import '../../../ui/pill_button.dart';
import '../npat_recap.dart';
import '../npat_text.dart';

/// The end of the game: the winner (or tied winners) grows in the middle with
/// crown, trophy and medal stickers, followed by the final table.
class NpatWinnersView extends StatelessWidget {
  const NpatWinnersView({
    super.key,
    required this.room,
    required this.view,
    required this.currentUserId,
    required this.currentCharacter,
    required this.live,
    required this.onShowRecap,
    required this.onLeave,
  });

  final RoomView room;
  final NpatView view;
  final String currentUserId;
  final String currentCharacter;
  final bool live;
  final VoidCallback onShowRecap;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final ranked = rankPlayers(room.players);
    final winners = ranked.where((entry) => entry.rank == 1).toList();
    final winnerNames = npatWinnerNames(
      ranked,
      currentUserId: currentUserId,
    );
    final youWon =
        winners.length == 1 && winners.first.player.userId == currentUserId;
    final title = winners.length > 1
        ? '$winnerNames tie for first!'
        : youWon
        ? 'You win!'
        : '$winnerNames wins!';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        GSpace.md,
        GSpace.sm,
        GSpace.md,
        GSpace.lg,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Game over · ${view.totalRounds} rounds',
                textAlign: TextAlign.center,
                style: GText.label.copyWith(
                  color: ink.withValues(alpha: 0.6),
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: GSpace.xs),
              Text(
                title,
                textAlign: TextAlign.center,
                style: GText.headline.copyWith(color: ink),
              ),
              const SizedBox(height: GSpace.md),
              _WinnerSpotlight(
                winners: winners,
                currentUserId: currentUserId,
                currentCharacter: currentCharacter,
                live: live,
              ),
              const SizedBox(height: GSpace.lg),
              Container(
                padding: const EdgeInsets.all(GSpace.sm),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(GRadius.card),
                ),
                child: Column(
                  children: [
                    for (final entry in ranked)
                      Padding(
                        padding: const EdgeInsets.only(bottom: GSpace.xs),
                        child: _WinnerRow(
                          entry: entry,
                          isYou: entry.player.userId == currentUserId,
                          character: entry.player.userId == currentUserId
                              ? currentCharacter
                              : null,
                          live: live,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: GSpace.lg),
              GStickerButton(
                key: const ValueKey('show-recap-button'),
                label: 'Show recap',
                sticker: currentCharacter,
                onTap: live ? onShowRecap : null,
              ),
              const SizedBox(height: GSpace.sm),
              SoftButton(
                key: const ValueKey('winners-leave-button'),
                label: 'Leave room',
                icon: Icons.logout_rounded,
                onPressed: live ? onLeave : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WinnerSpotlight extends StatelessWidget {
  const _WinnerSpotlight({
    required this.winners,
    required this.currentUserId,
    required this.currentCharacter,
    required this.live,
  });

  final List<({PlayerView player, int rank})> winners;
  final String currentUserId;
  final String currentCharacter;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final names = winners.map((entry) => entry.player.name).join(', ');
    return Semantics(
      container: true,
      label: '$names, winner',
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: GSpace.xs,
            children: const [
              _RewardSticker(
                sticker: 'crown',
                label: 'Winner crown',
                size: 64,
              ),
              _RewardSticker(
                sticker: 'trophy',
                label: 'Winner trophy',
                size: 52,
              ),
              _RewardSticker(
                sticker: 'medal',
                label: 'Winner medal',
                size: 44,
              ),
            ],
          ),
          const SizedBox(height: GSpace.xs),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: GSpace.md,
            runSpacing: GSpace.md,
            children: [
              for (final entry in winners)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _WinnerSpotlightCharacter(
                      key: ValueKey('winner-${entry.player.userId}'),
                      userId: entry.player.userId,
                      character: entry.player.userId == currentUserId
                          ? currentCharacter
                          : null,
                      size: winners.length > 1 ? 112 : 156,
                      live: live,
                    ),
                    const SizedBox(height: GSpace.xs),
                    Text(
                      entry.player.userId == currentUserId
                          ? '${entry.player.name} (you)'
                          : entry.player.name,
                      textAlign: TextAlign.center,
                      style: GText.title.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WinnerSpotlightCharacter extends StatelessWidget {
  const _WinnerSpotlightCharacter({
    super.key,
    required this.userId,
    required this.character,
    required this.size,
    required this.live,
  });

  final String userId;
  final String? character;
  final double size;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final child = GameCharacter.forUser(
      userId: userId,
      character: character,
      size: size,
      mood: live ? CharacterMood.celebrate : CharacterMood.asleep,
      still: !live,
      semanticLabel: live ? 'Winner, celebrating' : 'Winner, offline',
    );
    if (reduceMotion || !live) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) => Transform.scale(
        scale: scale,
        child: child,
      ),
      child: child,
    );
  }
}

class _RewardSticker extends StatelessWidget {
  const _RewardSticker({
    required this.sticker,
    required this.label,
    required this.size,
  });

  final String sticker;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Sticker(
      sticker,
      size: size,
      blinks: false,
      moves: !reduceMotion,
      border: 4,
      semanticLabel: label,
    );
  }
}

class _WinnerRow extends StatelessWidget {
  const _WinnerRow({
    required this.entry,
    required this.isYou,
    required this.character,
    required this.live,
  });

  final ({PlayerView player, int rank}) entry;
  final bool isYou;
  final String? character;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final player = entry.player;
    final medal = entry.rank <= 3;
    return Container(
      padding: const EdgeInsets.all(GSpace.sm),
      decoration: BoxDecoration(
        color: isYou
            ? GColors.spruce.withValues(alpha: 0.1)
            : scheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(GRadius.field),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 36,
            child: medal
                ? Sticker(
                    'medal',
                    size: 34,
                    blinks: false,
                    moves: false,
                    border: 0,
                    semanticLabel: '${npatOrdinal(entry.rank)} place medal',
                  )
                : Text(
                    '${entry.rank}',
                    textAlign: TextAlign.center,
                    style: GText.title.copyWith(color: ink),
                  ),
          ),
          const SizedBox(width: GSpace.xs),
          GameCharacter.forUser(
            userId: player.userId,
            character: character,
            size: 48,
            mood: live ? CharacterMood.happy : CharacterMood.asleep,
            still: !live,
            semanticLabel: live
                ? '${player.name}, happy'
                : '${player.name}, offline',
          ),
          const SizedBox(width: GSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isYou ? '${player.name} (you)' : player.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GText.title.copyWith(color: ink),
                ),
                Text(
                  '${npatOrdinal(entry.rank)} place',
                  style: GText.label.copyWith(
                    color: ink.withValues(alpha: 0.65),
                  ),
                ),
                Text(
                  '${player.score} points',
                  style: GText.body.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w700,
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
