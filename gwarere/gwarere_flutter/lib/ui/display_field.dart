import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// A field with no box: the value is typed straight onto the page as one big
/// line of type, with the caret in the accent colour, so the input reads as
/// part of the headline rather than as a container sitting on it.
///
/// Use it where the value *is* the content — a name, a room code. Anything
/// that needs a border around it stays in [GTextField].
class GDisplayField extends StatelessWidget {
  const GDisplayField({
    super.key,
    required this.label,
    required this.controller,
    this.hintText,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.autofocus = false,
    this.textAlign = TextAlign.start,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction = TextInputAction.done,
    this.inputFormatters,
    this.keyboardType,
    this.focusNode,
    this.fontSize = 36,
    this.letterSpacing = 0,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String? hintText;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  final bool autofocus;
  final TextAlign textAlign;
  final TextCapitalization textCapitalization;
  final TextInputAction textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputType? keyboardType;

  /// Size of the typed line. It is meant to be the biggest thing on screen.
  final double fontSize;

  /// Extra room between characters, for values that read as a code.
  final double letterSpacing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;

    final line = TextStyle(
      fontSize: fontSize,
      height: 1.2,
      fontWeight: FontWeight.w800,
      letterSpacing: letterSpacing,
      color: enabled ? ink : ink.withValues(alpha: 0.5),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: GSpace.xs),
          child: Text(
            label,
            textAlign: textAlign,
            style: GText.label.copyWith(color: ink.withValues(alpha: 0.6)),
          ),
        ),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            autofocus: autofocus,
            textAlign: textAlign,
            style: line,
            // The one bit of colour in the line: the spruce caret.
            cursorColor: scheme.secondary,
            cursorWidth: 3,
            cursorRadius: const Radius.circular(2),
            textCapitalization: textCapitalization,
            textInputAction: textInputAction,
            inputFormatters: inputFormatters,
            keyboardType: keyboardType,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: line.copyWith(color: ink.withValues(alpha: 0.26)),
              errorText: errorText,
              errorMaxLines: 3,
              // No box: every border and the fill are turned off, so nothing
              // from the theme's boxed field leaks back in.
              isDense: true,
              filled: false,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
            ),
          ),
        ),
      ],
    );
  }
}
