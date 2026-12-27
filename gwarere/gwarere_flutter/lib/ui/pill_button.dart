import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../core/theme.dart';

/// The main action on a screen: an ink pill, 52 dp tall, with an icon and a
/// word. Kept for screens that have not moved to [GStickerButton] yet.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
  });

  final String label;

  /// Null shows the disabled state. A loading button also ignores taps.
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return _PillButton(
      label: label,
      onPressed: onPressed,
      icon: icon,
      loading: loading,
      tone: _PillTone.ink,
    );
  }
}

/// A pale pill for a secondary action under the main button. It presses with
/// wobbo's [Bouncy] squish and springs back on release.
class SoftButton extends StatelessWidget {
  const SoftButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final enabled = onPressed != null && !loading;
    final active = onPressed != null || loading;
    final foreground = scheme.onSurface.withValues(
      alpha: onPressed != null ? 1 : (loading ? 0.85 : 0.42),
    );

    // The squash comes from Bouncy; the light tap under the finger comes
    // from here, so every pill in the app answers the same way.
    final action = onPressed;
    final press = enabled && action != null
        ? () {
            HapticFeedback.lightImpact();
            action();
          }
        : null;

    return Bouncy(
      onTap: press,
      semanticLabel: label,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(
          horizontal: GSpace.md,
          vertical: GSpace.sm,
        ),
        decoration: BoxDecoration(
          color: active
              ? scheme.surface
              : scheme.surface.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(GRadius.pill),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (loading) ...[
              SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  color: foreground,
                ),
              ),
              const SizedBox(width: GSpace.sm),
            ] else if (icon != null) ...[
              Icon(icon, size: 20, color: foreground),
              const SizedBox(width: GSpace.sm),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
                textAlign: TextAlign.center,
                style: GText.body.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                  color: foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _PillTone { ink, soft }

class _PillButton extends StatefulWidget {
  const _PillButton({
    required this.label,
    required this.onPressed,
    required this.icon,
    required this.loading,
    required this.tone,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final _PillTone tone;

  @override
  State<_PillButton> createState() => _PillButtonState();
}

class _PillButtonState extends State<_PillButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  @override
  void didUpdateWidget(_PillButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled && _pressed) _pressed = false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isActive = widget.onPressed != null || widget.loading;

    late final Color background;
    late final Color foreground;
    if (!isActive) {
      background = scheme.onSurface.withValues(alpha: 0.12);
      foreground = scheme.onSurface.withValues(alpha: 0.42);
    } else if (widget.tone == _PillTone.ink) {
      background = scheme.primary;
      foreground = scheme.onPrimary;
    } else {
      background = scheme.surface;
      foreground = scheme.onSurface;
    }

    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final scaleDuration = reduceMotion
        ? Duration.zero
        : (_pressed
              ? const Duration(milliseconds: 90)
              : const Duration(milliseconds: 260));
    final softShadow = widget.tone == _PillTone.soft && isActive
        ? [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ]
        : null;

    return Semantics(
      container: true,
      button: true,
      enabled: _enabled,
      label: widget.label,
      onTap: _enabled ? widget.onPressed : null,
      excludeSemantics: true,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: scaleDuration,
        curve: _pressed ? Curves.easeOut : Curves.easeOutBack,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(GRadius.pill),
            boxShadow: softShadow,
          ),
          child: Material(
            color: background,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _enabled ? widget.onPressed : null,
              onHighlightChanged: (highlighted) {
                if (!isActive || _pressed == highlighted) return;
                if (highlighted) HapticFeedback.lightImpact();
                setState(() => _pressed = highlighted);
              },
              splashFactory: NoSplash.splashFactory,
              highlightColor: Colors.transparent,
              hoverColor: foreground.withValues(alpha: 0.06),
              focusColor: foreground.withValues(alpha: 0.12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: GSpace.md,
                    vertical: GSpace.sm,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (widget.loading) ...[
                        SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: foreground,
                          ),
                        ),
                        const SizedBox(width: GSpace.sm),
                      ] else if (widget.icon != null) ...[
                        Icon(widget.icon, size: 20, color: foreground),
                        const SizedBox(width: GSpace.sm),
                      ],
                      Flexible(
                        child: Text(
                          widget.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          softWrap: false,
                          textAlign: TextAlign.center,
                          style: GText.body.copyWith(
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                            color: foreground,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
