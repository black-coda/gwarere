import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/theme.dart';
import '../../../ui/g_buttons.dart';
import '../../../ui/game_character.dart';
import '../../../ui/sticker_avatar.dart';
import '../../npat/npat_text.dart';
import '../bloc/og_bloc.dart';

/// The open grading board: every answer on the table for the whole room to
/// watch, with the master's keep/reject decision landing live on each card.
/// The master's own submit ended answering, so this is where the round is
/// argued out before it scores.
class OgGradingView extends StatelessWidget {
  const OgGradingView({
    super.key,
    required this.view,
    required this.players,
    required this.currentUserId,
    required this.currentCharacter,
    required this.live,
  });

  final OgView view;
  final List<PlayerView> players;
  final String currentUserId;
  final String currentCharacter;
  final bool live;

  String _nameFor(String userId) {
    for (final player in players) {
      if (player.userId == userId) return player.name;
    }
    return 'Player';
  }

  /// Cards the master still has to decide on: blanks never need one.
  int get _left {
    var left = 0;
    for (final answer in view.answers) {
      if (answer.text.trim().isEmpty) continue;
      if (answer.grade == OgGrade.ungraded) left++;
    }
    return left;
  }

  int get _decided =>
      view.answers.where((a) => a.text.trim().isNotEmpty).length - _left;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final isMaster = view.masterId == currentUserId;
    final total = _decided + _left;

    return BlocBuilder<OgBloc, OgState>(
      builder: (context, state) {
        final bloc = context.read<OgBloc>();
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
                  Container(
                    padding: const EdgeInsets.all(GSpace.md),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(GRadius.card),
                    ),
                    child: Column(
                      children: [
                        Text(
                          isMaster
                              ? 'You are grading'
                              : '${_nameFor(view.masterId)} is grading',
                          textAlign: TextAlign.center,
                          style: GText.headline.copyWith(color: ink),
                        ),
                        const SizedBox(height: GSpace.xs),
                        Text(
                          'Every answer starts with ${view.letter}. Keep what '
                          'stands, reject what does not.',
                          textAlign: TextAlign.center,
                          style: GText.body.copyWith(
                            color: ink.withValues(alpha: 0.75),
                          ),
                        ),
                        const SizedBox(height: GSpace.sm),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: GSpace.sm,
                          runSpacing: GSpace.xs,
                          children: [
                            Text(
                              '$_decided of $total decided',
                              style: GText.label.copyWith(
                                color: ink.withValues(alpha: 0.65),
                              ),
                            ),
                            if (_left > 0)
                              Text(
                                '$_left left',
                                style: GText.label.copyWith(
                                  color: GColors.mauve,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: GSpace.md),
                  for (final player in players) ...[
                    _PlayerRow(
                      key: ValueKey('board-${player.userId}'),
                      player: player,
                      answers: [
                        for (final answer in view.answers)
                          if (answer.authorId == player.userId) answer,
                      ],
                      currentUserId: currentUserId,
                      masterId: view.masterId,
                      isMaster: isMaster,
                      sending: state.sending,
                      live: live,
                      onGrade: (category, reject) => bloc.grade(
                        authorId: player.userId,
                        category: category,
                        reject: reject,
                      ),
                    ),
                    const SizedBox(height: GSpace.sm),
                  ],
                  const SizedBox(height: GSpace.xs),
                  if (isMaster)
                    Column(
                      children: [
                        GWorkButton(
                          key: const ValueKey('finish-grading-button'),
                          label: 'Finish grading',
                          done: 'Scoring the round',
                          failed: 'Try again',
                          working: 'scoring the round',
                          sticker: currentCharacter,
                          onTap: live && !state.sending && _left == 0
                              ? () => bloc.finishGrading()
                              : null,
                        ),
                        const SizedBox(height: GSpace.sm),
                        Text(
                          _left > 0
                              ? 'Grade every answer first — $_left still '
                                    'ungraded.'
                              : 'The room sees every decision as you make it.',
                          textAlign: TextAlign.center,
                          style: GText.label.copyWith(
                            color: ink.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    )
                  else
                    Column(
                      children: [
                        TypingDots(
                          color: ink,
                          semanticLabel: 'Waiting for the master to grade',
                        ),
                        const SizedBox(height: GSpace.sm),
                        Text(
                          'Waiting for ${_nameFor(view.masterId)} to grade '
                          'every answer.',
                          textAlign: TextAlign.center,
                          style: GText.body.copyWith(
                            color: ink.withValues(alpha: 0.75),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({
    super.key,
    required this.player,
    required this.answers,
    required this.currentUserId,
    required this.masterId,
    required this.isMaster,
    required this.sending,
    required this.live,
    required this.onGrade,
  });

  final PlayerView player;
  final List<OgAnswerView> answers;
  final String currentUserId;
  final String masterId;
  final bool isMaster;
  final bool sending;
  final bool live;
  final void Function(NpatCategory category, bool reject) onGrade;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final isYou = player.userId == currentUserId;
    final isMasterPlayer = player.userId == masterId;
    return Container(
      padding: const EdgeInsets.all(GSpace.sm),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(GRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              StickerAvatar(
                userId: player.userId,
                name: player.name,
                character: player.character,
                size: 44,
                mood: live ? CharacterMood.idle : CharacterMood.asleep,
                isYou: isYou,
                isHost: player.isHost,
              ),
              const SizedBox(width: GSpace.sm),
              Expanded(
                child: Text(
                  isYou ? '${player.name} (you)' : player.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GText.title.copyWith(color: ink),
                ),
              ),
              if (isMasterPlayer)
                Text(
                  'master',
                  style: GText.label.copyWith(color: GColors.spruce),
                ),
            ],
          ),
          const SizedBox(height: GSpace.sm),
          for (final answer in answers) ...[
            _AnswerLine(
              key: ValueKey('grade-${answer.authorId}-${answer.category.name}'),
              answer: answer,
              canGrade: isMaster && live && !sending,
              onGrade: onGrade,
            ),
            if (answer != answers.last) const SizedBox(height: GSpace.sm),
          ],
        ],
      ),
    );
  }
}

class _AnswerLine extends StatelessWidget {
  const _AnswerLine({
    super.key,
    required this.answer,
    required this.canGrade,
    required this.onGrade,
  });

  final OgAnswerView answer;
  final bool canGrade;
  final void Function(NpatCategory category, bool reject) onGrade;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final blank = answer.text.trim().isEmpty;
    final decision = switch (answer.grade) {
      OgGrade.ungraded => null,
      OgGrade.kept => false,
      OgGrade.rejected => true,
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(
        GSpace.sm,
        GSpace.xs,
        GSpace.sm,
        GSpace.xs,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(GRadius.field),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(answer.category.icon, size: 16, color: GColors.olive),
              const SizedBox(width: GSpace.xs),
              Expanded(
                child: Text(
                  answer.category.label.toUpperCase(),
                  style: GText.label.copyWith(
                    color: ink.withValues(alpha: 0.6),
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              if (decision == true)
                _Stamp(label: 'Rejected', color: GColors.mauve)
              else if (decision == false)
                _Stamp(label: 'Kept', color: GColors.spruce)
              else if (!blank)
                _Stamp(label: 'Ungraded', color: GColors.olive),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            blank ? 'Left blank' : answer.text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GText.title.copyWith(
              color: blank ? ink.withValues(alpha: 0.5) : ink,
              fontStyle: blank ? FontStyle.italic : FontStyle.normal,
            ),
          ),
          if (canGrade && !blank) ...[
            const SizedBox(height: GSpace.xs),
            Row(
              children: [
                _Decision(
                  key: ValueKey(
                    'keep-${answer.authorId}-${answer.category.name}',
                  ),
                  label: 'Keep',
                  icon: Icons.check_rounded,
                  color: GColors.spruce,
                  selected: decision == false,
                  onTap: () => onGrade(answer.category, false),
                ),
                const SizedBox(width: GSpace.sm),
                _Decision(
                  key: ValueKey(
                    'reject-${answer.authorId}-${answer.category.name}',
                  ),
                  label: 'Reject',
                  icon: Icons.close_rounded,
                  color: GColors.mauve,
                  selected: decision == true,
                  onTap: () => onGrade(answer.category, true),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: GSpace.xs, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(GRadius.pill),
      ),
      child: Text(
        label,
        style: GText.label.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _Decision extends StatelessWidget {
  const _Decision({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    return Expanded(
      child: Bouncy(
        onTap: onTap,
        semanticLabel: label,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: GSpace.xs),
          decoration: BoxDecoration(
            color: selected ? color : scheme.surface,
            borderRadius: BorderRadius.circular(GRadius.pill),
            border: Border.all(
              color: selected ? color : color.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? GColors.white : color,
              ),
              const SizedBox(width: GSpace.xs),
              Text(
                label,
                style: GText.label.copyWith(
                  color: selected ? GColors.white : ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
