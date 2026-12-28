import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/entry_intent.dart';
import '../../../core/player_character.dart';
import '../../../core/player_name.dart';
import '../../../core/theme.dart';
import '../../../ui/display_field.dart';
import '../../../ui/g_buttons.dart';
import '../../../ui/g_text_field.dart';
import '../../../ui/game_character.dart';
import '../../../ui/pill_button.dart';
import '../../../ui/soft_icon_button.dart';
import '../../session/session_cubit.dart';
import '../onboarding_store.dart';

enum _TryResult { none, accepted, rejected }

/// The first run: five short steps with one guide character on the same stage.
///
/// 1. Hello, 2. Try it, 3. Pick your character, 4. Type your name, 5. Your
/// player card with Create room and Join room. Progress and answers are saved
/// after each step, Back keeps what was typed, and the main button stays in
/// the same place and explains what is missing until it can go on.
class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({
    super.key,
    required this.userId,
    required this.progress,
    required this.onFinished,
    this.initialName,
  });

  final String userId;

  /// Saved progress, so a player who left mid-flow resumes at the same step.
  final OnboardingProgress progress;

  /// Saves the finished progress and opens the signed-in flow with [entry].
  final Future<void> Function(OnboardingProgress progress, EntryIntent entry)
  onFinished;

  /// The stored name, if the player got as far as typing one before.
  final String? initialName;

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  static const _roundLetter = 'T';

  late int _step;
  String _answer = '';
  String? _picked;

  late final TextEditingController _answerController;
  late final TextEditingController _nameController;
  final FocusNode _answerFocus = FocusNode();
  final FocusNode _nameFocus = FocusNode();

  bool _typing = false;
  _TryResult _tryResult = _TryResult.none;
  String? _tryMessage;
  String? _nameError;
  String? _stepError;
  bool _saving = false;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    _answer = widget.progress.answer;
    _answerController = TextEditingController(text: _answer);
    _nameController = TextEditingController(text: widget.initialName ?? '');
    // Coming back to a checked answer shows it was accepted, with Next ready.
    final saved = _answer.trim();
    if (saved.length >= 2 && saved[0].toUpperCase() == _roundLetter) {
      _tryResult = _TryResult.accepted;
      _tryMessage = '$saved! That works for T.';
    }

    final savedCharacter = widget.progress.character;
    _picked = savedCharacter != null && isPlayerCharacter(savedCharacter)
        ? savedCharacter
        : null;

    var step = widget.progress.step.clamp(0, 4);
    if (step >= 4 && (widget.initialName ?? '').trim().isEmpty) step = 3;
    if (step >= 3 && _picked == null) step = 2;
    _step = step;

    _answerFocus.addListener(_focusChanged);
    _nameFocus.addListener(_focusChanged);
  }

  @override
  void dispose() {
    _answerFocus.removeListener(_focusChanged);
    _nameFocus.removeListener(_focusChanged);
    _answerFocus.dispose();
    _nameFocus.dispose();
    _answerController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _focusChanged() {
    final typing = _answerFocus.hasFocus || _nameFocus.hasFocus;
    if (typing != _typing && mounted) setState(() => _typing = typing);
  }

  bool get _busy => _saving || _finishing;

  String get _guide => (_step >= 2 && _picked != null) ? _picked! : 'ada';

  String get _guideLabel =>
      _step >= 2 && _picked != null ? 'Your character' : 'Ada, your guide';

  CharacterMood get _mood => switch (_step) {
    0 => CharacterMood.wave,
    1 => switch (_tryResult) {
      _TryResult.accepted => CharacterMood.happy,
      _TryResult.rejected => CharacterMood.surprised,
      _TryResult.none => CharacterMood.idle,
    },
    2 => _picked != null ? CharacterMood.happy : CharacterMood.idle,
    3 => _typing ? CharacterMood.thinking : CharacterMood.idle,
    _ => CharacterMood.happy,
  };

  String get _answerTrimmed => _answerController.text.trim();

  OnboardingProgress _progressFor(int step) => OnboardingProgress(
    step: step,
    answer: _answer.trim(),
    character: _picked,
    done: false,
  );

  Future<bool> _persist(OnboardingProgress progress) async {
    try {
      await context.read<SessionCubit>().saveOnboarding(progress);
      return true;
    } catch (_) {
      if (mounted) {
        setState(() {
          _stepError = 'Could not save your progress. Try again.';
        });
      }
      return false;
    }
  }

  Future<void> _goTo(int step) async {
    if (_busy) return;
    setState(() => _stepError = null);
    final ok = await _persist(_progressFor(step));
    if (!ok || !mounted) return;
    setState(() => _step = step);
  }

  Future<void> _back() async {
    if (_step == 0 || _busy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    await _goTo(_step - 1);
  }

  void _checkAnswer() {
    final answer = _answerTrimmed;
    if (answer.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final startsRight = answer[0].toUpperCase() == _roundLetter;
    final accepted = startsRight && answer.length >= 2;
    final String message;
    if (accepted) {
      message = '$answer! That works for T.';
    } else if (startsRight) {
      message = 'Add a whole word that starts with T.';
    } else {
      message = 'Close! Try a word that starts with T.';
    }
    setState(() {
      _answer = answer;
      _tryResult = accepted ? _TryResult.accepted : _TryResult.rejected;
      _tryMessage = message;
    });
    if (accepted) {
      _persist(_progressFor(1));
    }
  }

  Future<void> _pickCharacter(String character) async {
    if (_busy) return;
    setState(() {
      _picked = character;
      _stepError = null;
    });
  }

  Future<void> _nextFromCharacter() async {
    final picked = _picked;
    if (picked == null || _saving) return;
    setState(() {
      _saving = true;
      _stepError = null;
    });
    try {
      await context.read<SessionCubit>().setCharacter(picked);
      final ok = await _persist(_progressFor(3));
      if (ok && mounted) setState(() => _step = 3);
    } catch (_) {
      if (mounted) {
        setState(() {
          _stepError = 'Could not save your character. Try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _submitName() async {
    if (_saving) return;
    final raw = _nameController.text;
    final validation = PlayerName.validate(raw);
    if (validation != null) {
      setState(() => _nameError = validation);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _saving = true;
      _nameError = null;
      _stepError = null;
    });
    try {
      await context.read<SessionCubit>().setName(PlayerName.normalize(raw));
      final ok = await _persist(_progressFor(4));
      if (ok && mounted) setState(() => _step = 4);
    } catch (_) {
      if (mounted) {
        setState(() => _nameError = 'Could not save your name. Try again.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _finish(EntryIntent entry) async {
    if (_finishing) return;
    setState(() {
      _finishing = true;
      _stepError = null;
    });
    final progress = _progressFor(4).copyWith(done: true);
    try {
      await widget.onFinished(progress, entry);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _finishing = false;
        _stepError = 'Could not save your progress. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final (
      String label,
      VoidCallback? onTap,
      String? note,
      String sticker,
    ) = switch (_step) {
      0 => (
        "Let's go",
        _busy ? null : () => _goTo(1),
        null,
        _guide,
      ),
      1 =>
        _tryResult == _TryResult.accepted
            ? ('Next', _busy ? null : () => _goTo(2), null, _guide)
            : (
                _tryResult == _TryResult.rejected ? 'Try again' : 'Try it',
                _answerTrimmed.isEmpty || _busy ? null : _checkAnswer,
                _answerTrimmed.isEmpty ? 'Type an answer to go on.' : null,
                _guide,
              ),
      2 => (
        _saving ? 'Saving…' : 'Next',
        _picked == null || _busy ? null : _nextFromCharacter,
        _picked == null ? 'Pick a character to go on.' : null,
        _guide,
      ),
      3 => (
        _saving ? 'Saving…' : 'Next',
        PlayerName.validate(_nameController.text) != null || _busy
            ? null
            : _submitName,
        _nameController.text.trim().isEmpty ? 'Type your name to go on.' : null,
        _guide,
      ),
      _ => (
        _finishing ? 'One moment…' : 'Create room',
        _finishing ? null : () => _finish(EntryIntent.createRoom),
        null,
        _picked ?? _guide,
      ),
    };

    final Widget? secondary = switch (_step) {
      1 => SoftButton(label: 'Skip', onPressed: _busy ? null : () => _goTo(2)),
      4 => SoftButton(
        label: 'Join room',
        icon: Icons.login_rounded,
        onPressed: _finishing ? null : () => _finish(EntryIntent.joinRoom),
      ),
      _ => null,
    };

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    GSpace.md,
                    GSpace.sm,
                    GSpace.md,
                    0,
                  ),
                  child: _ProgressHeader(
                    step: _step,
                    busy: _busy,
                    onBack: _back,
                  ),
                ),
                const SizedBox(height: GSpace.sm),
                SizedBox(
                  height: 148,
                  child: Center(
                    child: GameCharacter.named(
                      character: _guide,
                      size: 132,
                      mood: _mood,
                      still: _typing || _busy,
                      semanticLabel: _guideLabel,
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      GSpace.md,
                      GSpace.sm,
                      GSpace.md,
                      GSpace.md,
                    ),
                    child: Enter(
                      key: ValueKey(_step),
                      from: From.below,
                      distance: 24,
                      child: _buildStepContent(context, scheme),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    GSpace.md,
                    GSpace.xs,
                    GSpace.md,
                    GSpace.md,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_stepError != null) ...[
                        Text(
                          _stepError!,
                          textAlign: TextAlign.center,
                          style: GText.label.copyWith(color: scheme.error),
                        ),
                        const SizedBox(height: GSpace.xs),
                      ],
                      GStickerButton(
                        label: label,
                        note: note,
                        sticker: sticker,
                        onTap: onTap,
                        height: 76,
                      ),
                      const SizedBox(height: GSpace.sm),
                      SizedBox(
                        height: 60,
                        child: Center(
                          child: secondary ?? const SizedBox.shrink(),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepContent(BuildContext context, ColorScheme scheme) {
    final titleStyle = Theme.of(context).textTheme.headlineMedium;
    final bodyStyle = GText.body.copyWith(
      color: scheme.onSurface.withValues(alpha: 0.78),
    );

    return switch (_step) {
      0 => _StepWords(
        title: 'Welcome to Gwaréré',
        titleStyle: titleStyle,
        body:
            'Play party games with friends in the same room. '
            'No account, no password.',
        bodyStyle: bodyStyle,
      ),
      1 => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StepWords(
            title: 'Try one',
            titleStyle: titleStyle,
            body: 'Name an animal that starts with T.',
            bodyStyle: bodyStyle,
          ),
          const SizedBox(height: GSpace.lg),
          GTextField(
            label: 'Your answer',
            controller: _answerController,
            focusNode: _answerFocus,
            hintText: 'Tiger',
            enabled: !_busy,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (value) {
              setState(() {
                _answer = value;
                if (_tryResult != _TryResult.none) {
                  _tryResult = _TryResult.none;
                  _tryMessage = null;
                }
              });
            },
            onSubmitted: (_) {
              if (_tryResult == _TryResult.accepted) {
                _goTo(2);
              } else {
                _checkAnswer();
              }
            },
          ),
          if (_tryMessage != null) ...[
            const SizedBox(height: GSpace.md),
            Semantics(
              liveRegion: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _tryResult == _TryResult.accepted
                        ? Icons.check_circle_rounded
                        : Icons.lightbulb_rounded,
                    size: 20,
                    color: _tryResult == _TryResult.accepted
                        ? scheme.secondary
                        : scheme.error,
                  ),
                  const SizedBox(width: GSpace.sm),
                  Flexible(
                    child: Text(
                      _tryMessage!,
                      textAlign: TextAlign.center,
                      style: GText.title.copyWith(
                        fontSize: 18,
                        height: 24 / 18,
                        color: _tryResult == _TryResult.accepted
                            ? scheme.secondary
                            : scheme.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      2 => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StepWords(
            title: 'Pick your character',
            titleStyle: titleStyle,
            body: 'This is you in every room.',
            bodyStyle: bodyStyle,
          ),
          const SizedBox(height: GSpace.md),
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = GSpace.sm;
              const columns = 3;
              final tileWidth =
                  (constraints.maxWidth - spacing * (columns - 1)) / columns;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final character in playerCharacters)
                    SizedBox(
                      width: tileWidth,
                      child: _CharacterChoice(
                        character: character,
                        selected: _picked == character,
                        onTap: () => _pickCharacter(character),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      3 => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StepWords(
            title: 'What should we call you?',
            titleStyle: titleStyle,
            body: 'Friends see this name in the room.',
            bodyStyle: bodyStyle,
          ),
          const SizedBox(height: GSpace.lg),
          GDisplayField(
            label: 'Your name',
            controller: _nameController,
            focusNode: _nameFocus,
            hintText: 'Ada',
            errorText:
                _nameError ??
                (_nameController.text.trim().isEmpty
                    ? null
                    : PlayerName.validate(_nameController.text)),
            enabled: !_saving,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) {
              setState(() {
                if (_nameError != null) _nameError = null;
              });
            },
            onSubmitted: (_) {
              if (!_saving &&
                  PlayerName.validate(_nameController.text) == null) {
                _submitName();
              }
            },
          ),
        ],
      ),
      _ => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            "You're ready",
            style: titleStyle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: GSpace.md),
          Container(
            padding: const EdgeInsets.all(GSpace.lg),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(GRadius.card),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GameCharacter.named(
                  character: _picked ?? 'ada',
                  size: 144,
                  mood: CharacterMood.happy,
                  semanticLabel:
                      '${PlayerName.normalize(_nameController.text)}, your character',
                ),
                const SizedBox(height: GSpace.md),
                Text(
                  PlayerName.normalize(_nameController.text),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GText.title.copyWith(color: scheme.onSurface),
                ),
                const SizedBox(height: GSpace.xs),
                Text(
                  'This is your player card.',
                  textAlign: TextAlign.center,
                  style: GText.label.copyWith(
                    fontWeight: FontWeight.w400,
                    color: scheme.onSurface.withValues(alpha: 0.68),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: GSpace.md),
          Text(
            'Create a room for your friends, or join one with a code.',
            textAlign: TextAlign.center,
            style: bodyStyle,
          ),
        ],
      ),
    };
  }
}

class _StepWords extends StatelessWidget {
  const _StepWords({
    required this.title,
    required this.titleStyle,
    required this.body,
    required this.bodyStyle,
    this.appTitleStyle,
  });

  final String title;
  final TextStyle? titleStyle;
  final String body;
  final TextStyle bodyStyle;
  final TextStyle? appTitleStyle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        buildTitle(title),
        const SizedBox(height: GSpace.sm),
        Text(body, style: bodyStyle.copyWith(height: 1)),
      ],
    );
  }

  Widget buildTitle(String title) {
    final match = RegExp(r'gwaréré', caseSensitive: false).firstMatch(title);

    if (match == null) {
      return Text(title, style: titleStyle);
    }

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: title.substring(0, match.start), style: titleStyle),
          TextSpan(
            text: title.substring(match.start, match.end),
            style: titleStyle!.copyWith(fontFamily: GFonts.rogue),
          ),
          TextSpan(text: title.substring(match.end), style: titleStyle),
        ],
      ),
    );
  }
}

class _ProgressHeader extends StatelessWidget {
  const _ProgressHeader({
    required this.step,
    required this.busy,
    required this.onBack,
  });

  final int step;
  final bool busy;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const total = 5;
    final number = step + 1;
    return Row(
      children: [
        SizedBox(
          width: 48,
          height: 48,
          child: step > 0
              ? SoftIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Back',
                  onPressed: busy ? null : onBack,
                )
              : null,
        ),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Step $number of $total',
                style: GText.label.copyWith(color: scheme.onSurface),
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(GRadius.pill),
                child: LinearProgressIndicator(
                  value: number / total,
                  minHeight: 8,
                  color: scheme.secondary,
                  backgroundColor: scheme.onSurface.withValues(alpha: 0.12),
                  semanticsLabel: 'Step $number of $total',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 48),
      ],
    );
  }
}

class _CharacterChoice extends StatelessWidget {
  const _CharacterChoice({
    required this.character,
    required this.selected,
    required this.onTap,
  });

  final String character;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? GColors.darkSpruce : GColors.spruce;
    final onAccent = isDark ? GColors.darkPage : GColors.white;
    final label = playerCharacterLabel(character);

    return Bouncy(
      onTap: onTap,
      selected: selected,
      semanticLabel: selected ? '$label, selected' : label,
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.18) : scheme.surface,
          borderRadius: BorderRadius.circular(GRadius.card),
          border: Border.all(
            color: selected ? accent : Colors.transparent,
            width: 2.5,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GameCharacter.named(
                  character: character,
                  size: 56,
                  still: true,
                  border: 0,
                  showShadow: false,
                ),
                const SizedBox(height: GSpace.xs),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GText.label.copyWith(
                    color: scheme.onSurface,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ],
            ),
            if (selected)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.surface, width: 2),
                  ),
                  child: Icon(Icons.check_rounded, size: 16, color: onAccent),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
