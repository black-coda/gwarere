import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

/// A round, pale icon button for a quiet action such as going back. It is
/// 48 dp across, squishes with wobbo's [Bouncy], and has a tooltip that
/// doubles as its screen reader label.
class SoftIconButton extends StatelessWidget {
  const SoftIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.iconSize,
  });

  final IconData icon;
  final String tooltip;
  final double? iconSize;

  /// Null shows the disabled state.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final enabled = onPressed != null;
    final foreground = scheme.onSurface.withValues(alpha: enabled ? 1 : 0.4);

    return Tooltip(
      message: tooltip,
      child: Bouncy(
        onTap: onPressed,
        semanticLabel: tooltip,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: enabled
                ? scheme.surface
                : scheme.surface.withValues(alpha: 0.5),
            shape: BoxShape.circle,
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: theme.brightness == Brightness.dark
                            ? 0.35
                            : 0.08,
                      ),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Icon(
            icon,
            size: iconSize ?? 22,
            color: foreground,
            weight: 5,
          ),
        ),
      ),
    );
  }
}
