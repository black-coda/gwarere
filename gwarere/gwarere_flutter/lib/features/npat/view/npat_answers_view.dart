import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme.dart';
import '../../../ui/g_buttons.dart';
import '../../../ui/g_text_field.dart';
import '../../../ui/game_character.dart';
import '../../../ui/timer_ring.dart';
import '../bloc/npat_bloc.dart';
import '../npat_text.dart';

/// Four answer fields under a timer ring. The keyboard moves from Name to
/// Place to Animal to Thing, and the work button sends the lot.
class NpatAnswersView extends StatefulWidget {
  const NpatAnswersView({
    super.key,
    required this.view,
    required this.secondsLeft,
    required this.live,
    required this.currentCharacter,
  });

  final NpatView view;
  final int secondsLeft;
  final bool live;
  final String currentCharacter;

  @override
  State<NpatAnswersView> createState() => _NpatAnswersViewState();
}

class _NpatAnswersViewState extends State<NpatAnswersView> {
  final Map<NpatCategory, TextEditingController> _controllers = {};
  final Map<NpatCategory, FocusNode> _focusNodes = {};

  static const _order = [
    NpatCategory.nameEntry,
    NpatCategory.place,
    NpatCategory.animal,
    NpatCategory.thing,
  ];

  @override
  void initState() {
    super.initState();
    final state = context.read<NpatBloc>().state;
    for (final category in _order) {
      _controllers[category] = TextEditingController(
        text: state.answerFor(category),
      );
      _focusNodes[category] = FocusNode();
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    for (final node in _focusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  void _next(NpatCategory category) {
    final index = _order.indexOf(category);
    if (index < _order.length - 1) {
      _focusNodes[_order[index + 1]]?.requestFocus();
    } else {
      FocusScope.of(context).unfocus();
      context.read<NpatBloc>().submit(view: widget.view);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ink = scheme.onSurface;
    final view = widget.view;

    return BlocBuilder<NpatBloc, NpatState>(
      builder: (context, state) {
        final bloc = context.read<NpatBloc>();
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            GSpace.md,
            GSpace.sm,
            GSpace.md,
            GSpace.lg,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: GSpace.md,
                    runSpacing: GSpace.sm,
                    children: [
                      TimerRing(
                        key: const ValueKey('answer-timer'),
                        seconds: widget.secondsLeft,
                        totalSeconds: npatAnswerSeconds,
                        semanticLabel:
                            '${widget.secondsLeft} seconds left to write answers',
                        child: GameCharacter.named(
                          character: widget.currentCharacter,
                          size: 58,
                          mood: widget.live
                              ? CharacterMood.thinking
                              : CharacterMood.asleep,
                          // Keep the sticker still while the player types.
                          still: true,
                          semanticLabel: 'Your character, thinking',
                        ),
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 250),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Round ${view.roundNumber} of ${view.totalRounds}',
                              style: GText.label.copyWith(
                                color: ink.withValues(alpha: 0.6),
                                letterSpacing: 1.1,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Answers start with ${view.letter}',
                              style: GText.headline.copyWith(
                                fontSize: 24,
                                height: 30 / 24,
                                color: ink,
                              ),
                            ),
                            const SizedBox(height: GSpace.xs),
                            Text(
                              'Fill in as many as you can. Blanks score zero.',
                              style: GText.body.copyWith(
                                color: ink.withValues(alpha: 0.72),
                                fontSize: 14,
                                height: 20 / 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: GSpace.md),
                  for (final category in _order) ...[
                    GTextField(
                      key: ValueKey('answer-${category.name}'),
                      label: category.label,
                      controller: _controllers[category]!,
                      focusNode: _focusNodes[category],
                      hintText: '${view.letter}…',
                      errorText: state.fieldErrors[category],
                      enabled: widget.live,
                      autofocus: widget.live && category == _order.first,
                      fontSize: 30,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: category == _order.last
                          ? TextInputAction.done
                          : TextInputAction.next,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(npatMaxAnswerLength),
                      ],
                      onChanged: (value) => bloc.setAnswer(category, value),
                      onSubmitted: (_) => _next(category),
                    ),
                    const SizedBox(height: GSpace.md),
                  ],
                  const SizedBox(height: GSpace.xs),
                  GWorkButton(
                    key: const ValueKey('submit-answers-button'),
                    label: 'Submit answers',
                    done: 'Answers sent',
                    failed: 'Try again',
                    working: 'sending answers',
                    sticker: widget.currentCharacter,
                    onTap: widget.live
                        ? () => context.read<NpatBloc>().submit(view: view)
                        : null,
                  ),
                  const SizedBox(height: GSpace.sm),
                  Text(
                    'You can change an answer until everyone sends theirs.',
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
      },
    );
  }
}
