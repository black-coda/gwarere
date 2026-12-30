import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/theme.dart';
import '../../../ui/answer_card.dart';
import '../../../ui/g_buttons.dart';
import '../../../ui/game_character.dart';
import '../../../ui/pill_button.dart';
import '../../../ui/soft_icon_button.dart';
import '../../../ui/timer_ring.dart';
import '../bloc/npat_bloc.dart';
import '../npat_text.dart';

/// One answer card at a time. Swipe right or tap Keep to leave it in; swipe
/// left or tap Remove to vote it out. After every card is judged, Finish
/// review sends the votes. You can go back and change a vote before then.
class NpatReviewView extends StatefulWidget {
  const NpatReviewView({
    super.key,
    required this.view,
    required this.players,
    required this.currentUserId,
    required this.currentCharacter,
    required this.secondsLeft,
    required this.live,
  });

  final NpatView view;
  final List<PlayerView> players;
  final String currentUserId;
  final String currentCharacter;
  final int secondsLeft;
  final bool live;

  @override
  State<NpatReviewView> createState() => _NpatReviewViewState();
}

class _NpatReviewViewState extends State<NpatReviewView> {
  int _index = 0;
  final Map<String, bool> _votes = {};
  bool _saving = false;

  static String _key(NpatAnswerView answer) =>
      '${answer.authorId}|${answer.category.name}';

  List<NpatAnswerView> get _eligible => [
    for (final answer in widget.view.answers)
      if (answer.authorId != widget.currentUserId &&
          answer.text.trim().isNotEmpty)
        answer,
  ];

  String _authorName(String userId) {
    for (final player in widget.players) {
      if (player.userId == userId) return player.name;
    }
    return 'Player';
  }

  String? _authorCharacter(String userId) {
    for (final player in widget.players) {
      if (player.userId == userId) return player.character;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    for (final answer in widget.view.answers) {
      if (answer.yourVote) _votes[_key(answer)] = true;
    }
  }

  @override
  void didUpdateWidget(NpatReviewView oldWidget) {
    super.didUpdateWidget(oldWidget);
    for (final answer in widget.view.answers) {
      if (answer.yourVote && !_votes.containsKey(_key(answer))) {
        _votes[_key(answer)] = true;
      }
    }
    final count = _eligible.length;
    if (count > 0 && _index > count) _index = count;
  }

  Future<void> _submitVote(NpatAnswerView answer, bool reject) async {
    if (_saving || !widget.live) return;
    setState(() => _saving = true);
    final ok = await context.read<NpatBloc>().vote(answer, reject);
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (ok) {
        _votes[_key(answer)] = reject;
        if (_index < _eligible.length) _index++;
      }
    });
  }

  Future<bool> _finish() async {
    if (_saving || !widget.live) return false;
    setState(() => _saving = true);
    final ok = await context.read<NpatBloc>().finishReview();
    if (!mounted) return ok;
    setState(() => _saving = false);
    return ok;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final eligible = _eligible;
    final enabled = widget.live && !_saving;

    if (eligible.isEmpty) {
      return _ReviewEmpty(
        key: const ValueKey('review-empty'),
        live: widget.live,
        saving: _saving,
        currentCharacter: widget.currentCharacter,
        onFinish: _finish,
      );
    }

    if (_index >= eligible.length) {
      return _ReviewComplete(
        key: const ValueKey('review-complete'),
        eligible: eligible,
        votes: _votes,
        authorName: _authorName,
        live: widget.live,
        saving: _saving,
        currentCharacter: widget.currentCharacter,
        onFinish: _finish,
        onReviewAgain: _saving ? null : () => setState(() => _index = 0),
      );
    }

    final answer = eligible[_index];
    final key = _key(answer);
    final localVote = _votes[key] ?? (answer.yourVote ? true : null);
    final authorName = _authorName(answer.authorId);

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
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: GSpace.sm,
                runSpacing: GSpace.sm,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: GSpace.xs,
                    children: [
                      if (_index > 0)
                        SoftIconButton(
                          key: const ValueKey('previous-answer-button'),
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Previous answer',
                          onPressed: _saving
                              ? null
                              : () => setState(() => _index--),
                        ),
                      Text(
                        'Answer ${_index + 1} of ${eligible.length}',
                        style: GText.label.copyWith(
                          color: ink.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                  TimerRing(
                    key: const ValueKey('review-timer'),
                    seconds: widget.secondsLeft,
                    totalSeconds: npatReviewSeconds,
                    size: 64,
                    semanticLabel:
                        '${widget.secondsLeft} seconds left to review answers',
                    child: GameCharacter.named(
                      character: widget.currentCharacter,
                      size: 34,
                      mood: widget.live
                          ? CharacterMood.thinking
                          : CharacterMood.asleep,
                      still: true,
                      semanticLabel: 'Your character, judging',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GSpace.xs),
              Text(
                'Your turn to judge',
                style: GText.headline.copyWith(color: ink),
              ),
              const SizedBox(height: GSpace.xs),
              Text(
                'Swipe right to keep an answer, left to remove it.',
                style: GText.body.copyWith(
                  color: ink.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: GSpace.md),
              AnswerCard(
                key: ValueKey('answer-card-$key'),
                answer: answer,
                authorName: authorName,
                authorCharacter: _authorCharacter(answer.authorId),
                currentVote: localVote,
                votesToReject: widget.view.votesToReject,
                enabled: enabled,
                onVote: (reject) => _submitVote(answer, reject),
              ),
              const SizedBox(height: GSpace.md),
              Row(
                children: [
                  Expanded(
                    child: SoftButton(
                      key: const ValueKey('keep-answer-button'),
                      label: 'Keep',
                      icon: Icons.check_rounded,
                      onPressed: enabled
                          ? () => _submitVote(answer, false)
                          : null,
                    ),
                  ),
                  const SizedBox(width: GSpace.sm),
                  Expanded(
                    child: SoftButton(
                      key: const ValueKey('remove-answer-button'),
                      label: 'Remove',
                      icon: Icons.close_rounded,
                      onPressed: enabled
                          ? () => _submitVote(answer, true)
                          : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: GSpace.sm),
              Text(
                'Keep an answer in if it is fair. Remove it if it does not fit '
                'the letter or is doubtful.',
                textAlign: TextAlign.center,
                style: GText.label.copyWith(
                  color: ink.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewEmpty extends StatelessWidget {
  const _ReviewEmpty({
    super.key,
    required this.live,
    required this.saving,
    required this.currentCharacter,
    required this.onFinish,
  });

  final bool live;
  final bool saving;
  final String currentCharacter;
  final Future<bool> Function() onFinish;

  @override
  Widget build(BuildContext context) {
    return StickerEmpty(
      sticker: 'quiz',
      title: 'Nothing to judge',
      body: 'There are no answers to vote on this round.',
      action: GWorkButton(
        key: const ValueKey('finish-review-button'),
        label: 'Finish review',
        done: 'Review sent',
        failed: 'Try again',
        working: 'finishing review',
        sticker: currentCharacter,
        onTap: live && !saving ? onFinish : null,
      ),
    );
  }
}

class _ReviewComplete extends StatelessWidget {
  const _ReviewComplete({
    super.key,
    required this.eligible,
    required this.votes,
    required this.authorName,
    required this.live,
    required this.saving,
    required this.currentCharacter,
    required this.onFinish,
    required this.onReviewAgain,
  });

  final List<NpatAnswerView> eligible;
  final Map<String, bool> votes;
  final String Function(String) authorName;
  final bool live;
  final bool saving;
  final String currentCharacter;
  final Future<bool> Function() onFinish;
  final VoidCallback? onReviewAgain;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    return SingleChildScrollView(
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
              const Center(
                child: Sticker(
                  'quiz',
                  size: 96,
                  blinks: false,
                  moves: false,
                  semanticLabel: 'Quiz sticker',
                ),
              ),
              const SizedBox(height: GSpace.sm),
              Text(
                'Review complete',
                textAlign: TextAlign.center,
                style: GText.headline.copyWith(color: ink),
              ),
              const SizedBox(height: GSpace.xs),
              Text(
                'You judged ${eligible.length} ${eligible.length == 1 ? 'answer' : 'answers'}. You can change a vote before finishing.',
                textAlign: TextAlign.center,
                style: GText.body.copyWith(
                  color: ink.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: GSpace.md),
              Container(
                padding: const EdgeInsets.all(GSpace.sm),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(GRadius.card),
                ),
                child: Column(
                  children: [
                    for (final answer in eligible)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: GSpace.sm,
                          vertical: GSpace.xs,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              (votes['${answer.authorId}|${answer.category.name}'] ??
                                      false)
                                  ? Icons.close_rounded
                                  : Icons.check_rounded,
                              size: 18,
                              color:
                                  (votes['${answer.authorId}|${answer.category.name}'] ??
                                      false)
                                  ? GColors.mauve
                                  : GColors.spruce,
                            ),
                            const SizedBox(width: GSpace.sm),
                            Expanded(
                              child: Text(
                                '${authorName(answer.authorId)} · ${answer.category.label}: ${answer.text}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GText.body.copyWith(color: ink),
                              ),
                            ),
                            Text(
                              (votes['${answer.authorId}|${answer.category.name}'] ??
                                      false)
                                  ? 'Remove'
                                  : 'Keep',
                              style: GText.label.copyWith(
                                color:
                                    (votes['${answer.authorId}|${answer.category.name}'] ??
                                        false)
                                    ? GColors.mauve
                                    : GColors.spruce,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: GSpace.lg),
              GWorkButton(
                key: const ValueKey('finish-review-button'),
                label: 'Finish review',
                done: 'Review sent',
                failed: 'Try again',
                working: 'finishing review',
                sticker: currentCharacter,
                onTap: live && !saving ? onFinish : null,
              ),
              const SizedBox(height: GSpace.sm),
              SoftButton(
                key: const ValueKey('review-again-button'),
                label: 'Review again',
                icon: Icons.replay_rounded,
                onPressed: onReviewAgain,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
