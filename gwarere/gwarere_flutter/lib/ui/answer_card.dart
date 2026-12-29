import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../core/theme.dart';
import '../features/npat/npat_text.dart';
import 'game_character.dart';

/// A white answer card with the author's sticker. Swipe right to keep it or
/// left to remove it; the callers provide the two buttons as well, so every
/// gesture has a tappable equivalent.
class AnswerCard extends StatefulWidget {
  const AnswerCard({
    super.key,
    required this.answer,
    required this.authorName,
    required this.votesToReject,
    required this.enabled,
    required this.onVote,
    this.authorCharacter,
    this.currentVote,
  });

  final NpatAnswerView answer;
  final String authorName;

  /// The player's chosen character when it is the reader's own device; for
  /// other players the default character for their id is used.
  final String? authorCharacter;
  final int votesToReject;

  /// Null until the reader has voted on this card. True means remove.
  final bool? currentVote;
  final bool enabled;

  /// Called with true to reject the answer, false to keep it.
  final ValueChanged<bool> onVote;

  @override
  State<AnswerCard> createState() => _AnswerCardState();
}

class _AnswerCardState extends State<AnswerCard>
    with SingleTickerProviderStateMixin {
  double _drag = 0;
  double _width = 1;
  bool _triggered = false;
  late final AnimationController _reset;

  @override
  void initState() {
    super.initState();
    _reset = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    )..addListener(_tickReset);
  }

  @override
  void didUpdateWidget(AnswerCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled == false && widget.enabled) {
      // The vote did not advance the card (for example it failed): put it
      // back so the player can try again.
      _reset.stop();
      _drag = 0;
      _triggered = false;
    }
  }

  @override
  void dispose() {
    _reset.dispose();
    super.dispose();
  }

  double _resetFrom = 0;

  void _tickReset() {
    final t = Curves.easeOutCubic.transform(_reset.value);
    setState(() => _drag = _resetFrom * (1 - t));
  }

  void _springBack() {
    _resetFrom = _drag;
    _triggered = false;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      setState(() => _drag = 0);
      return;
    }
    _reset.forward(from: 0);
  }

  void _trigger(bool reject) {
    if (_triggered || !widget.enabled) return;
    _triggered = true;
    widget.onVote(reject);
  }

  void _onDragStart(DragStartDetails details) {
    if (!widget.enabled) return;
    _reset.stop();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!widget.enabled || _triggered) return;
    final limit = _width * 0.86;
    setState(() {
      _drag = (_drag + details.delta.dx).clamp(-limit, limit);
    });
  }

  void _onDragEnd(DragEndDetails details) {
    if (!widget.enabled || _triggered) return;
    final threshold = (_width * 0.28).clamp(64.0, 110.0);
    final velocity = details.primaryVelocity ?? 0;
    if (_drag > threshold || velocity > 700) {
      _trigger(false);
    } else if (_drag < -threshold || velocity < -700) {
      _trigger(true);
    } else {
      _springBack();
    }
  }

  void _onDragCancel() {
    if (!widget.enabled || _triggered) return;
    _springBack();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ink = scheme.onSurface;
    final answer = widget.answer;
    final rejectProgress = (-_drag / 110).clamp(0.0, 1.0);
    final keepProgress = (_drag / 110).clamp(0.0, 1.0);
    final cardColor = rejectProgress > 0
        ? Color.lerp(GColors.mauve, GColors.white, 0.9 - 0.08 * rejectProgress)
        : keepProgress > 0
        ? Color.lerp(GColors.spruce, GColors.white, 0.9 - 0.08 * keepProgress)
        : scheme.surface;
    final borderColor = rejectProgress > 0
        ? GColors.mauve.withValues(alpha: 0.25 + 0.65 * rejectProgress)
        : keepProgress > 0
        ? GColors.spruce.withValues(alpha: 0.25 + 0.65 * keepProgress)
        : Colors.transparent;
    final angle = _width <= 0 ? 0.0 : (_drag / _width) * 0.16;
    final statusText = switch (answer.status) {
      NpatAnswerStatus.rejected => 'voted out',
      NpatAnswerStatus.pending => 'waiting for votes',
      _ => answer.status.label.toLowerCase(),
    };
    final voteText = widget.currentVote == null
        ? 'not judged yet'
        : widget.currentVote!
        ? 'you voted to remove'
        : 'you voted to keep';
    final semanticLabel = [
      widget.authorName,
      answer.category.label,
      answer.text.trim().isEmpty ? 'left blank' : answer.text,
      statusText,
      voteText,
    ].join(', ');

    final card = Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 240),
      padding: const EdgeInsets.all(GSpace.lg),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(GRadius.card),
        border: Border.all(color: borderColor, width: 3),
        boxShadow: [
          BoxShadow(
            color: GColors.ink.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GameCharacter.forUser(
                userId: answer.authorId,
                character: widget.authorCharacter,
                size: 56,
                mood: CharacterMood.idle,
                semanticLabel: '${widget.authorName}’s sticker',
              ),
              const SizedBox(width: GSpace.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.authorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GText.title.copyWith(color: ink),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          answer.category.icon,
                          size: 16,
                          color: GColors.olive,
                        ),
                        const SizedBox(width: GSpace.xs),
                        Flexible(
                          child: Text(
                            answer.category.label.toUpperCase(),
                            style: GText.label.copyWith(
                              color: GColors.olive,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (answer.status == NpatAnswerStatus.rejected)
                _Chip(
                  label: 'Voted out',
                  color: GColors.mauve,
                  icon: Icons.close_rounded,
                ),
            ],
          ),
          const SizedBox(height: GSpace.lg),
          Text(
            answer.text.trim().isEmpty ? 'Left blank' : answer.text,
            style: GText.headline.copyWith(
              fontSize: 28,
              height: 34 / 28,
              fontStyle: answer.text.trim().isEmpty
                  ? FontStyle.italic
                  : FontStyle.normal,
              color: ink,
            ),
          ),
          const SizedBox(height: GSpace.lg),
          Wrap(
            spacing: GSpace.sm,
            runSpacing: GSpace.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Chip(
                label: answer.rejectVotes == 0
                    ? 'No removal votes'
                    : '${answer.rejectVotes} of ${widget.votesToReject} votes to remove',
                color: answer.rejectVotes > 0 ? GColors.mauve : GColors.olive,
                icon: Icons.how_to_vote_rounded,
              ),
              if (widget.currentVote != null)
                _Chip(
                  label: widget.currentVote! ? 'Remove' : 'Keep',
                  color: widget.currentVote! ? GColors.mauve : GColors.spruce,
                  icon: widget.currentVote!
                      ? Icons.close_rounded
                      : Icons.check_rounded,
                ),
            ],
          ),
        ],
      ),
    );

    return Semantics(
      container: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          _width = constraints.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: _onDragStart,
            onHorizontalDragUpdate: _onDragUpdate,
            onHorizontalDragEnd: _onDragEnd,
            onHorizontalDragCancel: _onDragCancel,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Transform.translate(
                  offset: Offset(_drag, 0),
                  child: Transform.rotate(angle: angle, child: card),
                ),
                if (keepProgress > 0.05)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Opacity(
                      opacity: keepProgress.clamp(0.0, 1.0),
                      child: const _Stamp(
                        sticker: 'right_answer',
                        label: 'Keep',
                        color: GColors.spruce,
                      ),
                    ),
                  ),
                if (rejectProgress > 0.05)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Opacity(
                      opacity: rejectProgress.clamp(0.0, 1.0),
                      child: const _Stamp(
                        sticker: 'wrong_answer',
                        label: 'Remove',
                        color: GColors.mauve,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp({
    required this.sticker,
    required this.label,
    required this.color,
  });

  final String sticker;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.14,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: GColors.white,
          borderRadius: BorderRadius.circular(GRadius.pill),
          border: Border.all(color: color, width: 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Sticker(
              sticker,
              size: 32,
              blinks: false,
              moves: false,
              border: 0,
            ),
            const SizedBox(width: 2),
            Flexible(
              child: Text(
                label,
                style: GText.label.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color, required this.icon});

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(GRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: GSpace.xs),
          Flexible(
            child: Text(label, style: GText.label.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}
