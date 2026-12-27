import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/player_name.dart';
import '../../../core/theme.dart';
import '../../../ui/g_buttons.dart';
import '../../../ui/g_text_field.dart';
import '../../../ui/game_character.dart';
import '../../../ui/soft_icon_button.dart';

/// Lets a signed-in player change their name.
///
/// The player's character stands above the form, still while they type, so
/// the name belongs to a face.
class NameScreen extends StatefulWidget {
  const NameScreen({
    super.key,
    required this.onSave,
    this.userId,
    this.character,
    this.initialName,
    this.showBack = false,
    this.headline = 'Pick a name',
    this.saveLabel = 'Save',
  });

  final Future<void> Function(String name) onSave;

  /// Picks the character; without one, Ada stands in.
  final String? userId;

  /// The wobbo character the player picked for themselves.
  final String? character;
  final String? initialName;
  final bool showBack;
  final String headline;
  final String saveLabel;

  @override
  State<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends State<NameScreen> {
  late final TextEditingController _controller;
  final FocusNode _nameFocus = FocusNode();
  String? _errorText;
  bool _saving = false;
  bool _typing = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName ?? '');
    _nameFocus.addListener(_focusChanged);
  }

  @override
  void dispose() {
    _nameFocus.removeListener(_focusChanged);
    _nameFocus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _focusChanged() {
    final typing = _nameFocus.hasFocus;
    if (typing != _typing && mounted) setState(() => _typing = typing);
  }

  Future<void> _save() async {
    if (_saving) return;
    final error = PlayerName.validate(_controller.text);
    if (error != null) {
      setState(() => _errorText = error);
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _errorText = null;
      _saving = true;
    });
    try {
      await widget.onSave(PlayerName.normalize(_controller.text));
      if (!mounted) return;
      if (widget.showBack) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = 'Could not save your name. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ink = scheme.onSurface;
    final userId = widget.userId;
    final character = widget.character;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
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
                  if (widget.showBack)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: SoftIconButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: 'Back',
                        onPressed: _saving
                            ? null
                            : () => Navigator.of(context).maybePop(),
                      ),
                    )
                  else
                    const SizedBox(height: GSpace.sm),
                  Text(
                    'Gwaréré',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: GSpace.lg),
                  Center(
                    child: userId == null && character == null
                        ? const GameCharacter.named(character: 'ada', size: 132)
                        : GameCharacter.forUser(
                            userId: userId ?? '',
                            character: character,
                            size: 132,
                            mood: _typing
                                ? CharacterMood.thinking
                                : CharacterMood.idle,
                            still: _typing || _saving,
                            semanticLabel: 'Your character',
                          ),
                  ),
                  const SizedBox(height: GSpace.lg),
                  Text(
                    widget.headline,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: GSpace.sm),
                  Text(
                    'Friends see this name in the room.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: ink.withValues(alpha: 0.78),
                    ),
                  ),
                  const SizedBox(height: GSpace.lg),
                  GTextField(
                    label: 'Your name',
                    controller: _controller,
                    focusNode: _nameFocus,
                    hintText: 'Ada',
                    errorText: _errorText,
                    enabled: !_saving,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) {
                      if (_errorText != null) {
                        setState(() => _errorText = null);
                      }
                    },
                    onSubmitted: (_) => _save(),
                  ),
                  const SizedBox(height: GSpace.lg),
                  Enter(
                    order: 2,
                    child: GStickerButton(
                      label: _saving ? 'Saving…' : widget.saveLabel,
                      sticker: character ?? 'ada',
                      onTap: _saving ? null : _save,
                    ),
                  ),
                  const SizedBox(height: GSpace.lg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
