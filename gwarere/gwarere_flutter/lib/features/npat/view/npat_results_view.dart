import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/theme.dart';
import '../../../ui/g_buttons.dart';
import '../../../ui/game_character.dart';
import '../../../ui/pill_button.dart';
import '../../../ui/score_column.dart';
import '../bloc/npat_bloc.dart';
import '../npat_recap.dart';
import '../npat_text.dart';

/// A finished round: score columns that grow as the points count up, the
/// round's winner with crown/trophy/medal stickers, and the host's next-round
/// and end-the-game actions. Tapping a column opens that player's answers.
class NpatResultsView extends StatelessWidget {
  const NpatResultsView({
    super.key,
    required this.room,
    required this.view,
    required this.currentUserId,
    required this.currentCharacter,
    required this.live,
  });

  final RoomView room;
  final NpatView view;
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
    final winners = ranked.where((entry) => entry.rank == 1).toList();
    final me = ranked.firstWhere(
      (entry) => entry.player.userId == currentUserId,
      orElse: () => ranked.first,
    );
    final maxScore = room.players.fold<int>(
      0,
      (highest, player) => math.max(highest, player.score),
    );
    final hostName = _nameFor(room.hostId);
    final isHost = room.hostId == currentUserId;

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
            onTap: () => _showAnswers(context, player),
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
                'Round ${view.roundNumber} results',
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
              _RoundWinnerBanner(
                winners: winners,
                currentUserId: currentUserId,
                currentCharacter: currentCharacter,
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
              const SizedBox(height: GSpace.sm),
              Text(
                'Tap a column to see that player’s answers.',
                textAlign: TextAlign.center,
                style: GText.label.copyWith(
                  color: ink.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: GSpace.lg),
              if (isHost)
                BlocBuilder<NpatBloc, NpatState>(
                  builder: (context, state) {
                    final enabled = live && !state.sending;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GWorkButton(
                          key: const ValueKey('next-round-button'),
                          label: 'Next round',
                          done: 'Starting',
                          failed: 'Try again',
                          working: 'starting the next round',
                          sticker: currentCharacter,
                          onTap: enabled
                              ? () => context.read<NpatBloc>().nextRound()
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
                                  context.read<NpatBloc>().endGame(),
                                )
                              : null,
                        ),
                      ],
                    );
                  },
                )
              else
                Text(
                  'Waiting for $hostName to start the next round.',
                  textAlign: TextAlign.center,
                  style: GText.body.copyWith(
                    color: ink.withValues(alpha: 0.75),
                  ),
                ),
              const SizedBox(height: GSpace.sm),
              SoftButton(
                key: const ValueKey('recap-button'),
                label: 'Show recap',
                icon: Icons.auto_awesome_rounded,
                onPressed: live
                    ? () => showNpatRecap(
                        context,
                        pages: npatRecapPages(
                          room: room,
                          view: view,
                          currentUserId: currentUserId,
                          currentCharacter: currentCharacter,
                        ),
                        done: 'Back to results',
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAnswers(BuildContext context, PlayerView player) {
    final answers = <NpatCategory, NpatAnswerView>{
      for (final answer in view.answers)
        if (answer.authorId == player.userId) answer.category: answer,
    };
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(GRadius.sheet),
        ),
      ),
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;
        final ink = scheme.onSurface;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.82,
            ),
            child: SingleChildScrollView(
              key: ValueKey('answers-sheet-${player.userId}'),
              padding: const EdgeInsets.fromLTRB(
                GSpace.md,
                0,
                GSpace.md,
                GSpace.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    player.userId == currentUserId
                        ? '${player.name} (you)'
                        : player.name,
                    style: GText.headline.copyWith(color: ink),
                  ),
                  const SizedBox(height: GSpace.xs),
                  Text(
                    'Round ${view.roundNumber} answers',
                    style: GText.label.copyWith(
                      color: ink.withValues(alpha: 0.65),
                    ),
                  ),
                  const SizedBox(height: GSpace.md),
                  for (final category in NpatCategory.values) ...[
                    _SheetAnswerRow(
                      category: category,
                      answer: answers[category],
                    ),
                    const SizedBox(height: GSpace.sm),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RoundWinnerBanner extends StatelessWidget {
  const _RoundWinnerBanner({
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
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final winnerNames = winners.map((entry) => entry.player.name).toList();
    final title = winnerNames.isEmpty
        ? 'Round complete'
        : winnerNames.length > 1
        ? '${winnerNames.take(winnerNames.length - 1).join(', ')} and ${winnerNames.last} share the round'
        : '${winnerNames.first} wins the round';
    return Container(
      padding: const EdgeInsets.all(GSpace.md),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(GRadius.card),
      ),
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: GSpace.xs,
            runSpacing: GSpace.xs,
            children: const [
              _RoundSticker(sticker: 'crown', label: 'Round winner crown'),
              _RoundSticker(sticker: 'trophy', label: 'Round winner trophy'),
              _RoundSticker(sticker: 'medal', label: 'Round winner medal'),
            ],
          ),
          const SizedBox(height: GSpace.xs),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: GSpace.sm,
            runSpacing: GSpace.sm,
            children: [
              for (final entry in winners)
                GameCharacter.forUser(
                  userId: entry.player.userId,
                  character: entry.player.character,
                  size: 72,
                  mood: live ? CharacterMood.happy : CharacterMood.asleep,
                  still: !live,
                  semanticLabel: live
                      ? '${entry.player.name}, round winner'
                      : '${entry.player.name}, offline',
                ),
            ],
          ),
          const SizedBox(height: GSpace.xs),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GText.title.copyWith(color: ink),
          ),
          Text(
            winners.length > 1 ? 'Tied for first' : 'First place',
            textAlign: TextAlign.center,
            style: GText.label.copyWith(color: ink.withValues(alpha: 0.65)),
          ),
        ],
      ),
    );
  }
}

class _RoundSticker extends StatelessWidget {
  const _RoundSticker({required this.sticker, required this.label});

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

class _SheetAnswerRow extends StatelessWidget {
  const _SheetAnswerRow({required this.category, required this.answer});

  final NpatCategory category;
  final NpatAnswerView? answer;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final answer = this.answer;
    final status = answer?.status ?? NpatAnswerStatus.blank;
    final text = answer?.text ?? '';
    final points = answer?.points;
    return Container(
      key: ValueKey('answer-sheet-${category.name}'),
      padding: const EdgeInsets.all(GSpace.sm),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(GRadius.field),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(category.icon, size: 18, color: GColors.olive),
              const SizedBox(width: GSpace.xs),
              Expanded(
                child: Text(
                  category.label.toUpperCase(),
                  style: GText.label.copyWith(
                    color: ink.withValues(alpha: 0.65),
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              if (points != null)
                Text(
                  signedPoints(points),
                  style: GText.title.copyWith(
                    color: status.color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
          const SizedBox(height: GSpace.xs),
          Text(
            text.trim().isEmpty ? 'Left blank' : text,
            style: GText.title.copyWith(
              color: ink,
              fontStyle: text.trim().isEmpty
                  ? FontStyle.italic
                  : FontStyle.normal,
            ),
          ),
          const SizedBox(height: GSpace.xs),
          Row(
            children: [
              Icon(status.icon, size: 15, color: status.color),
              const SizedBox(width: GSpace.xs),
              Expanded(
                child: Text(
                  status.label,
                  style: GText.label.copyWith(color: status.color),
                ),
              ),
              if (answer != null && answer.rejectVotes > 0)
                Text(
                  '${answer.rejectVotes} ${answer.rejectVotes == 1 ? 'vote' : 'votes'} to remove',
                  style: GText.label.copyWith(
                    color: GColors.mauve,
                    fontWeight: FontWeight.w400,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
