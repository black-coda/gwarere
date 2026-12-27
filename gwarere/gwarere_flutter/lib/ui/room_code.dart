import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../core/theme.dart';
import 'pill_button.dart';

/// Shows a room's short code in a white card, with a copy button that
/// confirms "Copied" and a share button.
class RoomCode extends StatefulWidget {
  const RoomCode({super.key, required this.code, this.onShare});

  final String code;

  /// Overrides the system share sheet, so tests can check the shared text.
  final Future<void> Function(String code)? onShare;

  static String shareText(String code) =>
      'Join my Gwaréré room. Room code: $code';

  @override
  State<RoomCode> createState() => _RoomCodeState();
}

class _RoomCodeState extends State<RoomCode> {
  bool _copied = false;
  String? _shareError;
  Timer? _copiedTimer;

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    try {
      await Clipboard.setData(ClipboardData(text: widget.code));
      if (!mounted) return;
      setState(() {
        _copied = true;
        _shareError = null;
      });
      _copiedTimer?.cancel();
      _copiedTimer = Timer(const Duration(seconds: 2), () {
        if (mounted) setState(() => _copied = false);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _copied = false;
        _shareError = 'Could not copy. Write the code down instead.';
      });
    }
  }

  Future<void> _share() async {
    setState(() => _shareError = null);
    try {
      final onShare = widget.onShare;
      if (onShare != null) {
        await onShare(widget.code);
      } else {
        await SharePlus.instance.share(
          ShareParams(text: RoomCode.shareText(widget.code)),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _shareError = 'Could not share. Copy the code instead.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final stackButtons = MediaQuery.textScalerOf(context).scale(16) > 24;

    final copyButton = SoftButton(
      label: _copied ? 'Copied' : 'Copy code',
      icon: _copied ? Icons.check_rounded : Icons.copy_rounded,
      onPressed: _copy,
    );
    final shareButton = SoftButton(
      label: 'Share',
      icon: Icons.ios_share_rounded,
      onPressed: _share,
    );

    return Container(
      padding: const EdgeInsets.all(GSpace.md),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(GRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'ROOM CODE',
            style: GText.label.copyWith(
              color: scheme.onSurface.withValues(alpha: 0.6),
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: GSpace.xs),
          Semantics(
            label: 'Room code ${widget.code.split('').join(' ')}',
            excludeSemantics: true,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                widget.code,
                textAlign: TextAlign.center,
                style: GText.display.copyWith(
                  fontSize: 56,
                  height: 64 / 56,
                  letterSpacing: 8,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(height: GSpace.md),
          if (stackButtons) ...[
            copyButton,
            const SizedBox(height: GSpace.sm),
            shareButton,
          ] else
            Row(
              children: [
                Expanded(child: copyButton),
                const SizedBox(width: GSpace.sm),
                Expanded(child: shareButton),
              ],
            ),
          if (_shareError != null)
            Padding(
              padding: const EdgeInsets.only(top: GSpace.sm, left: GSpace.sm),
              child: Text(
                _shareError!,
                style: GText.label.copyWith(color: scheme.error),
              ),
            ),
        ],
      ),
    );
  }
}
