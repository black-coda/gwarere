import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/theme.dart';
import '../../../ui/banner.dart';
import '../../../ui/g_text_field.dart';
import '../../../ui/g_buttons.dart';
import '../../../ui/game_character.dart';
import '../../../ui/soft_icon_button.dart';
import '../../lobby/bloc/room_bloc.dart';

/// Join: one field for the 4-letter code from the host.
class JoinRoomScreen extends StatefulWidget {
  const JoinRoomScreen({
    super.key,
    required this.userId,
    required this.playerName,
    required this.character,
    required this.onBack,
  });

  final String userId;
  final String playerName;

  /// The wobbo character the player picked for themselves.
  final String character;
  final VoidCallback onBack;

  @override
  State<JoinRoomScreen> createState() => _JoinRoomScreenState();
}

class _JoinRoomScreenState extends State<JoinRoomScreen> {
  final TextEditingController _codeController = TextEditingController();
  final FocusNode _codeFocus = FocusNode();
  String? _codeError;
  bool _typing = false;

  @override
  void initState() {
    super.initState();
    _codeFocus.addListener(_focusChanged);
  }

  @override
  void dispose() {
    _codeFocus.removeListener(_focusChanged);
    _codeFocus.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _focusChanged() {
    final typing = _codeFocus.hasFocus;
    if (typing != _typing && mounted) setState(() => _typing = typing);
  }

  void _back() {
    if (context.read<RoomBloc>().state is RoomSubmitting) return;
    widget.onBack();
  }

  Future<bool> _join() async {
    final bloc = context.read<RoomBloc>();
    final code = _codeController.text;
    if (code.length != 4) {
      setState(() => _codeError = 'Enter the 4-letter room code.');
      return false;
    }
    if (bloc.state is RoomSubmitting) return false;

    setState(() => _codeError = null);
    final outcome = bloc.stream.firstWhere((state) => state is! RoomSubmitting);
    bloc.add(
      RoomJoinRequested(
        code: code,
        name: widget.playerName,
        character: widget.character,
      ),
    );
    try {
      final next = await outcome;
      return next is RoomConnecting || next is RoomLive;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ink = scheme.onSurface;
    final state = context.watch<RoomBloc>().state;
    final submitting = state is RoomSubmitting;
    final failure = state is RoomActionFailed ? state.message : null;
    final code = _codeController.text;
    final canJoin = code.length == 4;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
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
                    Enter(
                      order: 0,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: SoftIconButton(
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Back to home',
                          onPressed: submitting ? null : _back,
                        ),
                      ),
                    ),
                    const SizedBox(height: GSpace.lg),
                    Enter(
                      order: 1,
                      child: Center(
                        child: Hero(
                          tag: 'character-${widget.userId}',
                          child: GameCharacter.forUser(
                            userId: widget.userId,
                            character: widget.character,
                            size: 120,
                            mood: _typing
                                ? CharacterMood.thinking
                                : CharacterMood.idle,
                            still: _typing || submitting,
                            semanticLabel: 'Your character',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: GSpace.md),
                    Enter(
                      order: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Join a room',
                            style: theme.textTheme.headlineMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: GSpace.sm),
                          Text(
                            'Enter the 4-letter code from the host.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: ink.withValues(alpha: 0.78),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: GSpace.lg),
                    if (failure != null) ...[
                      Enter(
                        order: 0,
                        child: GBanner(
                          message: failure,
                          tone: GBannerTone.error,
                        ),
                      ),
                      const SizedBox(height: GSpace.md),
                    ],
                    Enter(
                      order: 3,
                      child: GTextField(
                        label: 'Room code',
                        controller: _codeController,
                        focusNode: _codeFocus,
                        hintText: 'ABCD',
                        // The code is the whole content of this screen, so it
                        // is set large, spaced out and centred under the copy.
                        textAlign: TextAlign.center,
                        fontSize: 44,
                        letterSpacing: 6,
                        errorText:
                            _codeError ??
                            (code.isNotEmpty && code.length < 4
                                ? 'Enter the 4-letter room code.'
                                : null),
                        enabled: !submitting,
                        autofocus: true,
                        textCapitalization: TextCapitalization.characters,
                        inputFormatters: [_RoomCodeFormatter()],
                        onChanged: (_) {
                          setState(() {
                            if (_codeError != null) _codeError = null;
                          });
                          if (context.read<RoomBloc>().state
                              is RoomActionFailed) {
                            context.read<RoomBloc>().add(
                              const RoomFailureDismissed(),
                            );
                          }
                        },
                        onSubmitted: (_) {
                          if (canJoin) {
                            _join();
                          } else {
                            setState(
                              () =>
                                  _codeError = 'Enter the 4-letter room code.',
                            );
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: GSpace.lg),
                    Enter(
                      order: 4,
                      child: GWorkButton(
                        key: const ValueKey('join-room-button'),
                        label: 'Join room',
                        done: 'Join room',
                        failed: 'Try again',
                        working: 'joining',
                        sticker: widget.character,
                        onTap: canJoin ? _join : null,
                      ),
                    ),
                    const SizedBox(height: GSpace.lg),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Keeps only letters, in capitals, up to four. So "ab cd" becomes "ABCD".
class _RoomCodeFormatter extends TextInputFormatter {
  static final RegExp _notLetter = RegExp(r'[^A-Za-z]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var letters = newValue.text.replaceAll(_notLetter, '').toUpperCase();
    if (letters.length > 4) letters = letters.substring(0, 4);
    return TextEditingValue(
      text: letters,
      selection: TextSelection.collapsed(offset: letters.length),
    );
  }
}
