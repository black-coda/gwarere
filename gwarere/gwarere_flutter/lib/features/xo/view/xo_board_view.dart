import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme.dart';
import '../../../ui/game_character.dart';
import '../bloc/xo_bloc.dart';

/// The match in play: who holds which mark, whose turn it is, and the
/// nine squares. A countdown only shows itself once the clock is running
/// down — a board in motion carries no timer at all.
class XoBoardView extends StatelessWidget {
  const XoBoardView({
    super.key,
    required this.room,
    required this.view,
    required this.currentUserId,
    required this.currentCharacter,
    required this.live,
    required this.sending,
    this.secondsLeft,
  });

  final RoomView room;
  final XoView view;
  final String currentUserId;
  final String currentCharacter;
  final bool live;

  /// True while a move is on its way, so no second one can fire.
  final bool sending;

  /// The seconds the local clock has left for the player to move, passed
  /// on only while it is low enough to warn about; null hides it.
  final int? secondsLeft;

  String _nameFor(String userId) {
    for (final player in room.players) {
      if (player.userId == userId) return player.name;
    }
    return 'Your opponent';
  }

  String? _characterFor(String userId) {
    for (final player in room.players) {
      if (player.userId == userId) return player.character;
    }
    return null;
  }

  /// The player who is not X — the opponent of whoever holds the mark.
  String? get _oId {
    for (final player in room.players) {
      if (player.userId != view.xId) return player.userId;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final toMove = view.toMoveId;
    final myTurn = toMove == currentUserId;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        GSpace.md,
        GSpace.sm,
        GSpace.md,
        GSpace.lg,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _MarkChip(
                    name: view.xId == currentUserId
                        ? 'You'
                        : _nameFor(view.xId),
                    mark: 'X',
                    active: toMove == view.xId,
                    isYou: view.xId == currentUserId,
                  ),
                  const SizedBox(width: GSpace.sm),
                  _MarkChip(
                    name: _oId == null ? 'Opponent' : _nameFor(_oId!),
                    mark: 'O',
                    active: toMove != null && toMove != view.xId,
                    isYou: _oId == currentUserId,
                  ),
                ],
              ),
              const SizedBox(height: GSpace.md),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
                  child: GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: GSpace.sm,
                    crossAxisSpacing: GSpace.sm,
                    childAspectRatio: 1,
                    children: [
                      for (var cell = 0; cell < view.board.length; cell++)
                        _cell(context, cell),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: GSpace.md),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GameCharacter.forUser(
                      userId: toMove ?? currentUserId,
                      character: toMove == null
                          ? currentCharacter
                          : _characterFor(toMove) ?? currentCharacter,
                      size: 56,
                      mood: myTurn
                          ? CharacterMood.happy
                          : CharacterMood.thinking,
                      semanticLabel: myTurn
                          ? 'Your character, ready'
                          : '${_nameFor(toMove ?? '')} thinking',
                    ),
                    const SizedBox(width: GSpace.sm),
                    Flexible(
                      child: Text(
                        myTurn
                            ? 'Your move'
                            : '${_nameFor(toMove ?? '')} is thinking…',
                        textAlign: TextAlign.left,
                        style: GText.title.copyWith(color: ink),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: GSpace.sm),
              if (secondsLeft != null) ...[
                Center(child: _LowTime(seconds: secondsLeft!)),
                const SizedBox(height: GSpace.sm),
              ],
              Text(
                'Three in a row wins the match.',
                textAlign: TextAlign.center,
                style: GText.label.copyWith(color: ink.withValues(alpha: 0.6)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cell(BuildContext context, int index) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final mark = view.board[index];
    final playable =
        live &&
        !sending &&
        view.toMoveId == currentUserId &&
        view.phase == XoPhase.playing &&
        mark == 0;
    final markText = switch (mark) {
      1 => 'X',
      2 => 'O',
      _ => '',
    };

    final cell = Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(GRadius.field),
        border: Border.all(color: ink.withValues(alpha: 0.08)),
      ),
      alignment: Alignment.center,
      child: markText.isEmpty
          ? Icon(
              Icons.add_rounded,
              size: 28,
              color: ink.withValues(alpha: 0.18),
            )
          : Text(
              markText,
              style: GText.headline.copyWith(
                fontSize: 40,
                height: 1,
                color: mark == 1 ? GColors.spruce : GColors.mauve,
              ),
            ),
    );

    return Semantics(
      button: playable,
      label: 'Square ${index + 1}, ${markText.isEmpty ? 'empty' : markText}',
      child: InkWell(
        key: ValueKey('cell-$index'),
        borderRadius: BorderRadius.circular(GRadius.field),
        onTap: playable
            ? () => unawaited(context.read<XoBloc>().placeMark(index))
            : null,
        child: cell,
      ),
    );
  }
}

/// Who holds which mark, with the player to move lit up.
class _MarkChip extends StatelessWidget {
  const _MarkChip({
    required this.name,
    required this.mark,
    required this.active,
    required this.isYou,
  });

  final String name;
  final String mark;
  final bool active;
  final bool isYou;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: GSpace.sm, vertical: 6),
      decoration: BoxDecoration(
        color: active
            ? GColors.spruce.withValues(alpha: 0.12)
            : scheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(GRadius.pill),
        border: active ? Border.all(color: GColors.spruce, width: 2) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            mark,
            style: GText.title.copyWith(
              fontWeight: FontWeight.w800,
              color: mark == 'X' ? GColors.spruce : GColors.mauve,
            ),
          ),
          const SizedBox(width: GSpace.xs),
          Text(
            isYou ? 'You' : name,
            style: GText.label.copyWith(color: ink),
          ),
        ],
      ),
    );
  }
}

/// The turn clock, once it has dropped far enough to matter. Always
/// paired with a word: the pill says how long is left.
class _LowTime extends StatelessWidget {
  const _LowTime({required this.seconds});

  final int seconds;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$seconds seconds left',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: GSpace.sm + 4,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: GColors.mauve,
            borderRadius: BorderRadius.circular(GRadius.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.timer_outlined, size: 16, color: GColors.white),
              const SizedBox(width: GSpace.xs),
              Text(
                '${seconds}s left',
                style: GText.label.copyWith(
                  color: GColors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
