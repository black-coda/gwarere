import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/theme.dart';
import '../../../ui/game_character.dart';
import '../../../ui/sticker_avatar.dart';
import '../bloc/og_bloc.dart';
import '../og_text.dart';

/// The first beat of a round: the master picks a letter from the ones the
/// game has not used, everyone else waits for the pick.
class OgPickView extends StatelessWidget {
  const OgPickView({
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
    return 'The master';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final isMaster = view.masterId == currentUserId;
    final masterName = _nameFor(view.masterId);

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
                child: isMaster
                    ? _masterBoard(context, scheme, ink)
                    : _waitingForMaster(
                        context,
                        scheme,
                        ink,
                        masterName: masterName,
                      ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _masterBoard(
    BuildContext context,
    ColorScheme scheme,
    Color ink,
  ) {
    return BlocBuilder<OgBloc, OgState>(
      builder: (context, state) {
        final bloc = context.read<OgBloc>();
        final sending = state.sending;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'You are the master this round',
              textAlign: TextAlign.center,
              style: GText.headline.copyWith(color: ink),
            ),
            const SizedBox(height: GSpace.sm),
            Text(
              'Pick the letter this round answers with. The letters already '
              'used are out for good.',
              textAlign: TextAlign.center,
              style: GText.body.copyWith(color: ink.withValues(alpha: 0.75)),
            ),
            const SizedBox(height: GSpace.md),
            Container(
              padding: const EdgeInsets.all(GSpace.md),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(GRadius.card),
              ),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: GSpace.sm,
                runSpacing: GSpace.sm,
                children: [
                  for (final letter in ogLetters.split(''))
                    _LetterKey(
                      key: ValueKey('letter-$letter'),
                      letter: letter,
                      used: view.usedLetters.contains(letter),
                      enabled: live && !sending,
                      onPick: () => bloc.pickLetter(letter),
                    ),
                ],
              ),
            ),
            const SizedBox(height: GSpace.sm),
            Text(
              '${ogLetters.length - view.usedLetters.length} letters left',
              textAlign: TextAlign.center,
              style: GText.label.copyWith(color: ink.withValues(alpha: 0.6)),
            ),
            const SizedBox(height: GSpace.md),
            Text(
              'Sending your own answers is the clock: it locks every draft '
              'still on the table.',
              textAlign: TextAlign.center,
              style: GText.label.copyWith(color: ink.withValues(alpha: 0.6)),
            ),
          ],
        );
      },
    );
  }

  Widget _waitingForMaster(
    BuildContext context,
    ColorScheme scheme,
    Color ink, {
    required String masterName,
  }) {
    final master = players.where((player) => player.userId == view.masterId);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'Waiting for $masterName',
          textAlign: TextAlign.center,
          style: GText.headline.copyWith(color: ink),
        ),
        const SizedBox(height: GSpace.sm),
        Text(
          'They master this round: they pick the letter, then everyone '
          'writes with it.',
          textAlign: TextAlign.center,
          style: GText.body.copyWith(color: ink.withValues(alpha: 0.75)),
        ),
        const SizedBox(height: GSpace.md),
        TypingDots(color: ink, semanticLabel: 'Waiting for the letter'),
        const SizedBox(height: GSpace.md),
        for (final player in master)
          StickerAvatar(
            key: ValueKey('master-${player.userId}'),
            userId: player.userId,
            name: player.name,
            character: player.character,
            size: 96,
            mood: live ? CharacterMood.thinking : CharacterMood.asleep,
            isYou: player.userId == currentUserId,
            isHost: player.isHost,
            statusLabel: live ? 'picking a letter' : 'offline',
          ),
        const SizedBox(height: GSpace.md),
        if (view.usedLetters.isNotEmpty) ...[
          Text(
            'Used so far',
            textAlign: TextAlign.center,
            style: GText.label.copyWith(color: ink.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: GSpace.xs),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: GSpace.xs,
            runSpacing: GSpace.xs,
            children: [
              for (final letter in view.usedLetters)
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(
                      alpha: 0.5,
                    ),
                    borderRadius: BorderRadius.circular(GRadius.field),
                  ),
                  child: Text(
                    letter,
                    style: GText.label.copyWith(
                      color: ink.withValues(alpha: 0.45),
                    ),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: GSpace.md),
        GameCharacter.named(
          character: currentCharacter,
          size: 72,
          mood: live ? CharacterMood.idle : CharacterMood.asleep,
          still: true,
          semanticLabel: 'Your character, waiting',
        ),
      ],
    );
  }
}

/// One key on the master's letter board.
class _LetterKey extends StatelessWidget {
  const _LetterKey({
    super.key,
    required this.letter,
    required this.used,
    required this.enabled,
    required this.onPick,
  });

  final String letter;
  final bool used;
  final bool enabled;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final tappable = enabled && !used;
    return Bouncy(
      onTap: tappable ? onPick : null,
      semanticLabel: used ? '$letter, already used' : 'Pick letter $letter',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: used
              ? scheme.surfaceContainerHighest.withValues(alpha: 0.5)
              : scheme.surface,
          borderRadius: BorderRadius.circular(GRadius.field),
          border: Border.all(
            color: used
                ? Colors.transparent
                : tappable
                ? GColors.spruce.withValues(alpha: 0.35)
                : Colors.transparent,
          ),
        ),
        child: Text(
          letter,
          style: GText.title.copyWith(
            color: used
                ? ink.withValues(alpha: 0.3)
                : tappable
                ? ink
                : ink.withValues(alpha: 0.45),
            fontWeight: used ? FontWeight.w400 : FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
