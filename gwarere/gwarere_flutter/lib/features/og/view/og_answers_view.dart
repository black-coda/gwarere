import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme.dart';
import '../../../ui/g_buttons.dart';
import '../../../ui/g_text_field.dart';
import '../../../ui/letter_tile.dart';
import '../../npat/npat_text.dart';
import '../bloc/og_bloc.dart';

/// Four answer fields under the round's letter. The keyboard moves from Name
/// to Place to Animal to Thing, and the work button sends the lot. There is
/// no timer: the master's own submit is the clock, so the copy says so.
class OgAnswersView extends StatefulWidget {
  const OgAnswersView({
    super.key,
    required this.view,
    required this.players,
    required this.live,
    required this.currentCharacter,
  });

  final OgView view;
  final List<PlayerView> players;
  final bool live;
  final String currentCharacter;

  @override
  State<OgAnswersView> createState() => _OgAnswersViewState();
}

class _OgAnswersViewState extends State<OgAnswersView> {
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
    final state = context.read<OgBloc>().state;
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
      context.read<OgBloc>().submit(view: widget.view);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ink = scheme.onSurface;
    final view = widget.view;
    final letter = view.letter ?? '';
    final sent = view.donePlayerIds.length;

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
                      LetterTile(
                        key: const ValueKey('letter-tile'),
                        letter: letter,
                        roundNumber: view.roundNumber,
                        size: 148,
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
                              'Answers start with $letter',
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
                      hintText: '$letter…',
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
                        ? () => context.read<OgBloc>().submit(view: view)
                        : null,
                  ),
                  const SizedBox(height: GSpace.sm),
                  Text(
                    '$sent of ${widget.players.length} sent · you can change '
                    'an answer until the master sends theirs — after that '
                    'your draft goes up as typed.',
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
