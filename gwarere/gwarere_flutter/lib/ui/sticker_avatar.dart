import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import 'game_character.dart';

const _reactions = ['Hey!', 'Nice!', 'Ha!', 'Wow!', '👋', '🎉'];

/// A player's character with a white sticker border. Tap to react, hold to
/// see the player's name. The name is also in the screen reader label.
class StickerAvatar extends StatefulWidget {
  const StickerAvatar({
    super.key,
    required this.userId,
    required this.name,
    this.character,
    this.heroTag,
    this.size = 112,
    this.mood = CharacterMood.idle,
    this.isYou = false,
    this.isHost = false,
    this.statusLabel,
  });

  final String userId;
  final String name;

  /// The player's chosen wobbo character, or null to pick it from [userId].
  final String? character;

  /// Shares the character with Home and other screens through a [Hero].
  final Object? heroTag;
  final double size;
  final CharacterMood mood;
  final bool isYou;
  final bool isHost;

  /// What this player is doing right now, such as "finished" or "still
  /// writing", read by screen readers after the name.
  final String? statusLabel;

  @override
  State<StickerAvatar> createState() => _StickerAvatarState();
}

class _StickerAvatarState extends State<StickerAvatar> {
  String? _reaction;
  bool _showName = false;
  bool _coolingDown = false;
  int _nextReaction = 0;
  Timer? _reactionTimer;
  Timer? _cooldownTimer;

  @override
  void dispose() {
    _reactionTimer?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _react() {
    // One reaction per second for each player.
    if (_coolingDown) return;
    _coolingDown = true;
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer(const Duration(seconds: 1), () {
      _coolingDown = false;
    });

    setState(() {
      _reaction = _reactions[_nextReaction % _reactions.length];
      _nextReaction++;
    });
    _reactionTimer?.cancel();
    _reactionTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _reaction = null);
    });
  }

  String get _semanticsLabel => [
    widget.name,
    if (widget.isYou) 'you',
    if (widget.isHost) 'host',
    if (widget.statusLabel != null) widget.statusLabel!,
    if (widget.mood == CharacterMood.asleep) 'offline',
    if (_reaction != null) 'reacted ${_reaction!}',
  ].join(', ');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final bubbleText = _showName ? widget.name : _reaction;
    // A reaction cheers the character up for a moment, unless it is asleep.
    final shownMood = widget.mood == CharacterMood.asleep
        ? widget.mood
        : _reaction != null
        ? CharacterMood.happy
        : widget.mood;

    final asleep = shownMood == CharacterMood.asleep;
    final face = GameCharacter.forUser(
      userId: widget.userId,
      character: widget.character,
      size: widget.size,
      mood: shownMood,
      still: asleep,
    );
    final heroTag = widget.heroTag;

    return Semantics(
      container: true,
      label: _semanticsLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: asleep ? null : _react,
        onLongPressStart: (_) => setState(() => _showName = true),
        onLongPressEnd: (_) => setState(() => _showName = false),
        onLongPressCancel: () {
          if (_showName) setState(() => _showName = false);
        },
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              AbsorbPointer(
                child: heroTag == null ? face : Hero(tag: heroTag, child: face),
              ),
              if (widget.isYou || widget.isHost)
                Positioned(
                  bottom: 0,
                  left: -16,
                  right: -16,
                  child: IgnorePointer(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: _RolePill(
                          label: widget.isYou && widget.isHost
                              ? 'You, host'
                              : widget.isYou
                              ? 'You'
                              : 'Host',
                          icon: widget.isHost ? Icons.star_rounded : null,
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 0,
                left: -48,
                right: -48,
                child: IgnorePointer(
                  child: AnimatedSwitcher(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    switchInCurve: Curves.easeOutBack,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.85, end: 1).animate(
                          CurvedAnimation(
                            parent: animation,
                            curve: Curves.easeOutBack,
                          ),
                        ),
                        child: child,
                      ),
                    ),
                    child: bubbleText == null
                        ? const SizedBox.shrink()
                        : FractionalTranslation(
                            key: ValueKey(
                              '$bubbleText-${_showName ? 'n' : 'r'}',
                            ),
                            translation: const Offset(0, -0.85),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 220,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.surface,
                                    borderRadius: BorderRadius.circular(
                                      GRadius.pill,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha:
                                              theme.brightness ==
                                                  Brightness.dark
                                              ? 0.4
                                              : 0.1,
                                        ),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Text(
                                    bubbleText,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: GText.title.copyWith(
                                      fontSize: 18,
                                      height: 22 / 18,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small white pill naming a role under a character: "You", "Host".
class _RolePill extends StatelessWidget {
  const _RolePill({required this.label, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(GRadius.pill),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: theme.brightness == Brightness.dark ? 0.35 : 0.1,
            ),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: scheme.onSurface),
            const SizedBox(width: 2),
          ],
          Text(
            label,
            style: GText.label.copyWith(
              color: scheme.onSurface,
              height: 16 / 13,
            ),
          ),
        ],
      ),
    );
  }
}
