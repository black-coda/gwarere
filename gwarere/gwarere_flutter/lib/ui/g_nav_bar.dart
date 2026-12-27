import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../core/theme.dart';

/// One stop on the floating pill nav: an icon and the word screen readers
/// say. The order in the list is the order of the buttons in the pill.
class GNavBarDestination {
  const GNavBarDestination({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

/// The floating pill at the bottom of the root screens: an ink pill holding
/// three round buttons, the middle one a touch bigger, with the selected
/// button filled with spruce so you always know which tab you are on.
class GNavBar extends StatelessWidget {
  const GNavBar({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.onSelect,
  });

  final List<GNavBarDestination> destinations;
  final int currentIndex;

  /// Called with the index of the button that was tapped.
  final ValueChanged<int> onSelect;

  /// Height of the pill itself. Screens do not need it: the pill lives in the
  /// scaffold's `bottomNavigationBar`, so content already stops above it.
  static const double height = 64;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? GColors.darkSpruce : GColors.spruce;
    final onAccent = isDark ? GColors.darkPage : GColors.white;
    final middle = destinations.length ~/ 2;

    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(GSpace.lg, 0, GSpace.lg, GSpace.sm),
      child: Align(
        // Full width so the pill sits centred in the bar, but only as tall as
        // the pill: a Centre would fill the slot and squeeze the screens.
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(GRadius.pill),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.2),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: GSpace.xs,
              vertical: GSpace.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (index, destination) in destinations.indexed)
                  Padding(
                    padding: EdgeInsets.only(
                      left: index == 0 ? 0 : GSpace.xl,
                    ),
                    child: _GNavButton(
                      destination: destination,
                      selected: index == currentIndex,
                      big: index == middle,
                      accent: accent,
                      onAccent: onAccent,
                      onTap: () => onSelect(index),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GNavButton extends StatelessWidget {
  const _GNavButton({
    required this.destination,
    required this.selected,
    required this.big,
    required this.accent,
    required this.onAccent,
    required this.onTap,
  });

  final GNavBarDestination destination;
  final bool selected;

  /// The middle button is drawn a little larger, as in the mock-up.
  final bool big;
  final Color accent;
  final Color onAccent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dimension = big ? 56.0 : 50.0;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Bouncy(
      onTap: onTap,
      semanticLabel: destination.label,
      selected: selected,
      child: AnimatedContainer(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        width: dimension,
        height: dimension,
        decoration: BoxDecoration(
          color: selected ? accent : scheme.surface,
          shape: BoxShape.circle,
        ),
        child: Icon(
          destination.icon,
          size: big ? 26 : 22,
          color: selected ? onAccent : scheme.onSurface,
        ),
      ),
    );
  }
}
