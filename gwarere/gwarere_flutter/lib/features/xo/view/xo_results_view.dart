import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/theme.dart';
import '../../../ui/g_buttons.dart';
import '../../../ui/game_character.dart';
import '../../../ui/score_column.dart';
import '../../npat/npat_text.dart';
import '../bloc/xo_bloc.dart';
import '../xo_text.dart';

/// A finished match: how it went — a win for one side or a draw — the
/// score columns that grow as the points count up, and the host's next
/// match and end-the-game actions.
class XoResultsView extends StatelessWidget {
  const XoResultsView({
    super.key,
    required this.room,
    required this.view,
    required this.currentUserId,
    required this.currentCharacter,
    required this.live,
  });

  final RoomView room;
  final XoView view;
  final String currentUserId;
  final String currentCharacter;
  final bool live;

  String _nameFor(String userId) {
    for (final player in room.players) {
      if (player.userId == userId) return player.name;
    }
    return 'Player';
  }

  Color _columnColor(String userId, int index) {
    if (userId == currentUserId) return GColors.spruce;
    return index.isEven ? GColors.olive : GColors.mauve;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final ranked = rankPlayers(room.players);
    final me = ranked.firstWhere(
      (entry) => entry.player.userId == currentUserId,
      orElse: () => ranked.first,
    );
    final maxScore = room.players.fold<int>(
      0,
      (highest, player) => player.score > highest ? player.score : highest,
    );
    final hostName = _nameFor(room.hostId);
    final isHost = room.hostId == currentUserId;
    final winnerId = view.winnerId;

    final columns = <Widget>[];
    var otherIndex = 0;
    for (final player in room.players) {
      final color = _columnColor(
        player.userId,
        player.userId == currentUserId ? 0 : otherIndex++,
      );
      columns.add(
        SizedBox(
          width: (room.players.length <= 4 ? 100.0 : 88.0),
          child: ScoreColumn(
            key: ValueKey('score-column-${player.userId}'),
            userId: player.userId,
            name: player.name,
            score: player.score,
            maxScore: maxScore,
            character: player.character,
            color: color,
            roundPoints: view.roundPoints[player.userId] ?? 0,
            isYou: player.userId == currentUserId,
            mood: live ? CharacterMood.happy : CharacterMood.asleep,
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        GSpace.md,
        GSpace.sm,
        GSpace.md,
        GSpace.lg,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Match ${view.roundNumber} results',
                textAlign: TextAlign.center,
                style: GText.headline.copyWith(color: ink),
              ),
              const SizedBox(height: GSpace.xs),
              Text(
                'You are ${npatOrdinal(me.rank)} · ${me.player.score} points',
                textAlign: TextAlign.center,
                style: GText.body.copyWith(
                  color: ink.withValues(alpha: 0.75),
                ),
              ),
              const SizedBox(height: GSpace.md),
              _MatchBanner(
                winnerId: winnerId,
                winnerName: winnerId == null ? null : _nameFor(winnerId),
                youWon: winnerId == currentUserId,
                players: room.players,
                live: live,
              ),
              const SizedBox(height: GSpace.md),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final column in columns) ...[
                      column,
                      if (column != columns.last)
                        const SizedBox(width: GSpace.xs),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: GSpace.lg),
              if (isHost)
                BlocBuilder<XoBloc, XoState>(
                  builder: (context, state) {
                    final enabled = live && !state.sending;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GWorkButton(
                          key: const ValueKey('next-match-button'),
                          label: 'Next match',
                          done: 'Starting',
                          failed: 'Try again',
                          working: 'starting the next match',
                          sticker: currentCharacter,
                          onTap: enabled
                              ? () => context.read<XoBloc>().nextRound()
                              : null,
                        ),
                        const SizedBox(height: GSpace.sm),
                        // Tired of it? Call it here — the character is sad
                        // to see the game go.
                        GStickerButton(
                          key: const ValueKey('end-game-button'),
                          label: 'End the game',
                          sticker: currentCharacter,
                          mood: Mood.sad,
                          height: 64,
                          stickerSize: 56,
                          onTap: enabled
                              ? () => unawaited(
                                  context.read<XoBloc>().endGame(),
                                )
                              : null,
                        ),
                      ],
                    );
                  },
                )
              else
                Text(
                  'Waiting for $hostName to start the next match.',
                  textAlign: TextAlign.center,
                  style: GText.body.copyWith(
                    color: ink.withValues(alpha: 0.75),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How the match went: the winner grows in with the reward stickers, or
/// both characters stand together for a draw.
class _MatchBanner extends StatelessWidget {
  const _MatchBanner({
    required this.winnerId,
    required this.winnerName,
    required this.youWon,
    required this.players,
    required this.live,
  });

  final String? winnerId;
  final String? winnerName;
  final bool youWon;
  final List<PlayerView> players;
  final bool live;

  PlayerView? _playerFor(String userId) {
    for (final player in players) {
      if (player.userId == userId) return player;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final winner = winnerId == null ? null : _playerFor(winnerId!);

    return Container(
      padding: const EdgeInsets.all(GSpace.md),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(GRadius.card),
      ),
      child: Column(
        children: [
          if (winner != null) ...[
            const Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: GSpace.xs,
              runSpacing: GSpace.xs,
              children: [
                _MatchSticker(sticker: 'crown', label: 'Match winner crown'),
                _MatchSticker(sticker: 'trophy', label: 'Match winner trophy'),
                _MatchSticker(sticker: 'medal', label: 'Match winner medal'),
              ],
            ),
            const SizedBox(height: GSpace.xs),
            GameCharacter.forUser(
              userId: winner.userId,
              character: winner.character,
              size: 72,
              mood: live ? CharacterMood.happy : CharacterMood.asleep,
              still: !live,
              semanticLabel: live
                  ? '${winner.name}, match winner'
                  : '${winner.name}, offline',
            ),
            const SizedBox(height: GSpace.xs),
            Text(
              youWon ? 'You win the match!' : '$winnerName wins the match',
              textAlign: TextAlign.center,
              style: GText.title.copyWith(color: ink),
            ),
            Text(
              '$xoWinPoints points to the winner',
              textAlign: TextAlign.center,
              style: GText.label.copyWith(color: ink.withValues(alpha: 0.65)),
            ),
          ] else ...[
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: GSpace.md,
              runSpacing: GSpace.md,
              children: [
                for (final player in players)
                  GameCharacter.forUser(
                    userId: player.userId,
                    character: player.character,
                    size: 64,
                    mood: live ? CharacterMood.happy : CharacterMood.asleep,
                    still: !live,
                    semanticLabel: live
                        ? '${player.name}, drawn match'
                        : '${player.name}, offline',
                  ),
              ],
            ),
            const SizedBox(height: GSpace.xs),
            Text(
              'Draw match',
              textAlign: TextAlign.center,
              style: GText.title.copyWith(color: ink),
            ),
            Text(
              '$xoDrawPoints points to each of you',
              textAlign: TextAlign.center,
              style: GText.label.copyWith(color: ink.withValues(alpha: 0.65)),
            ),
          ],
        ],
      ),
    );
  }
}

class _MatchSticker extends StatelessWidget {
  const _MatchSticker({required this.sticker, required this.label});

  final String sticker;
  final String label;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Sticker(
      sticker,
      size: 40,
      blinks: false,
      moves: !reduceMotion,
      border: 4,
      semanticLabel: label,
    );
  }
}
