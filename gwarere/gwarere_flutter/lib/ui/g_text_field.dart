import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// How long a freshly typed character takes to settle on its baseline.
const Duration _kGlyphPop = Duration(milliseconds: 550);

/// Follows [bouncySpring]: the character pops up quickly, overshoots a little
/// and comes to rest, the way a spring would.
class _SpringPopCurve extends Curve {
  const _SpringPopCurve(this.duration);

  final Duration duration;

  @override
  double transformInternal(double t) {
    if (t >= 1) return 1;
    final seconds =
        t * duration.inMicroseconds / Duration.microsecondsPerSecond;
    return SpringSimulation(bouncySpring, 0, 1, 0).x(seconds);
  }
}

const _popCurve = _SpringPopCurve(_kGlyphPop);

/// The app's one text field: no box, no fill, no border.
///
/// The value is typed straight onto the page as one big line of display type
/// with a spruce caret, so the input reads as part of the headline rather than
/// as a container sitting on it. Every character you type springs into place —
/// up from below its baseline, small to full size. A small label sits above
/// the line and any error shows below it in the error colour with a message
/// that says what to do.
class GTextField extends StatelessWidget {
  const GTextField({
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
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final line = TextStyle(
      fontFamily: GFonts.heading,
      fontSize: fontSize,
      height: 1.2,
      fontWeight: FontWeight.w800,
      letterSpacing: letterSpacing,
      color: enabled ? ink : ink.withValues(alpha: 0.5),
      // The line is drawn character by character, so kerning and ligatures
      // are switched off here: the caret laid out by the field and the
      // animated letters must measure exactly the same.
      fontFeatures: const [
        FontFeature.disable('kern'),
        FontFeature.disable('liga'),
      ],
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
          child: Stack(
            children: [
              // The letters you see: each one animated in when it is typed.
              IgnorePointer(
                child: ExcludeSemantics(
                  child: SizedBox(
                    width: double.infinity,
                    child: _AnimatedFieldText(
                      controller: controller,
                      style: line,
                      textAlign: textAlign,
                      animate: !reduceMotion,
                    ),
                  ),
                ),
              ),
              // The real field: it holds the text, caret, selection and
              // keyboard, but its own glyphs are transparent so the animated
              // ones show through in their place.
              TextField(
                controller: controller,
                focusNode: focusNode,
                enabled: enabled,
                autofocus: autofocus,
                textAlign: textAlign,
                style: line.copyWith(color: Colors.transparent),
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
                  // No box: every border and the fill are turned off, so
                  // nothing from the theme's boxed field leaks back in.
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
            ],
          ),
        ),
      ],
    );
  }
}

/// One typed character and when it was born on the pop clock. A null [born]
/// means the character was already there (prefilled or set by code) and is
/// shown settled, without animating.
class _Glyph {
  const _Glyph(this.char, this.born);

  final String char;
  final Duration? born;
}

/// Draws the field's value character by character so each newly typed one can
/// spring into place. Positions match the hidden [TextField] exactly: same
/// style, same text alignment, same order.
class _AnimatedFieldText extends StatefulWidget {
  const _AnimatedFieldText({
    required this.controller,
    required this.style,
    required this.textAlign,
    required this.animate,
  });

  final TextEditingController controller;
  final TextStyle style;
  final TextAlign textAlign;
  final bool animate;

  @override
  State<_AnimatedFieldText> createState() => _AnimatedFieldTextState();
}

class _AnimatedFieldTextState extends State<_AnimatedFieldText>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final List<_Glyph> _glyphs = [];

  /// The pop clock, only ever moved forward while something is animating.
  Duration _now = Duration.zero;
  Duration _tickerBase = Duration.zero;

  late String _text;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _text = widget.controller.text;
    _fill(animate: false);
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant _AnimatedFieldText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == widget.controller) return;
    oldWidget.controller.removeListener(_onControllerChanged);
    widget.controller.addListener(_onControllerChanged);
    _text = widget.controller.text;
    _fill(animate: false);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _ticker.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    final next = widget.controller.text;
    if (next == _text) return;
    _text = next;
    setState(_reconcile);
    if (_animating) _ensureTicking();
  }

  bool get _animating => _glyphs.any(
    (glyph) => glyph.born != null && _now - glyph.born! < _kGlyphPop,
  );

  void _onTick(Duration elapsed) {
    setState(() => _now = _tickerBase + elapsed);
    if (!_animating) {
      _ticker.stop();
      _tickerBase = _now;
    }
  }

  void _ensureTicking() {
    if (_ticker.isActive) return;
    _tickerBase = _now;
    _ticker.start();
  }

  void _fill({required bool animate}) {
    final born = animate ? _now : null;
    _glyphs
      ..clear()
      ..addAll(_text.characters.map((char) => _Glyph(char, born)));
  }

  /// Keeps the characters that did not change (their animation keeps going,
  /// or stays finished) and gives every inserted character a fresh birth time.
  void _reconcile() {
    final next = _text.characters.toList(growable: false);
    final old = [for (final glyph in _glyphs) glyph.char];

    var prefix = 0;
    while (prefix < old.length &&
        prefix < next.length &&
        old[prefix] == next[prefix]) {
      prefix++;
    }
    var suffix = 0;
    while (suffix < old.length - prefix &&
        suffix < next.length - prefix &&
        old[old.length - 1 - suffix] == next[next.length - 1 - suffix]) {
      suffix++;
    }

    final born = widget.animate ? _now : null;
    _glyphs.replaceRange(
      prefix,
      old.length - suffix,
      [
        for (var i = prefix; i < next.length - suffix; i++)
          _Glyph(next[i], born),
      ],
    );
  }

  /// Width the typed line takes, measured the way the hidden field measures
  /// it, so the overlay knows when the text has run past the field's edge.
  double _lineWidth(BuildContext context) {
    final painter = TextPainter(
      text: TextSpan(text: _text, style: widget.style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    if (_glyphs.isEmpty) return const SizedBox.shrink();

    final lineWidth = _lineWidth(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        // Once the line is wider than the field the field scrolls to keep the
        // caret in view, so the overlay shows the end of the line too.
        final alignment = lineWidth > constraints.maxWidth
            ? AlignmentDirectional.centerEnd
            : switch (widget.textAlign) {
                TextAlign.center => Alignment.center,
                TextAlign.right ||
                TextAlign.end => AlignmentDirectional.centerEnd,
                _ => AlignmentDirectional.centerStart,
              };

        return UnconstrainedBox(
          alignment: alignment,
          clipBehavior: Clip.hardEdge,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            textDirection: Directionality.of(context),
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final glyph in _glyphs)
                _GlyphView(glyph: glyph, now: _now, style: widget.style),
            ],
          ),
        );
      },
    );
  }
}

class _GlyphView extends StatelessWidget {
  const _GlyphView({
    required this.glyph,
    required this.now,
    required this.style,
  });

  final _Glyph glyph;
  final Duration now;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    var t = 1.0;
    if (glyph.born != null) {
      final elapsed = now - glyph.born!;
      final progress = elapsed.inMicroseconds / _kGlyphPop.inMicroseconds;
      if (progress <= 0) {
        t = 0;
      } else if (progress < 1) {
        t = _popCurve.transform(progress);
      }
    }

    final fontSize = style.fontSize ?? 36;
    // Comes up from just under its place, and grows from small to full size,
    // overshooting slightly as the spring settles.
    final dy = (1 - t) * fontSize * 0.45;
    final scale = 1 + (t - 1) * 0.65;
    final opacity = t <= 0 ? 0.0 : (t >= 0.4 ? 1.0 : t * 2.5);

    return Opacity(
      opacity: opacity,
      child: Transform.translate(
        offset: Offset(0, dy),
        child: Transform.scale(
          scale: scale,
          alignment: Alignment.bottomCenter,
          child: Text(glyph.char, style: style),
        ),
      ),
    );
  }
}
