import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../core/theme.dart';

/// The one main action on a screen: a 3D wobbo [StickerButton] in the theme's
/// ink colour, with a sticker that stands on it and hops when tapped.
///
/// Use [GWorkButton] instead when the action waits for the server.
class GStickerButton extends StatelessWidget {
  const GStickerButton({
    super.key,
    required this.label,
    required this.onTap,
    this.sticker,
    this.note,
    this.perch = Perch.on,
    this.crossing,
    this.height = 76,
    this.stickerSize = 88,
    this.mood,
    this.radius = 26,
    this.depth = 24,
    this.moves = true,
  });

  final String label;

  /// Null switches the button off: it stays down and its sticker sleeps.
  final VoidCallback? onTap;
  final String? sticker;
  final String? note;
  final Perch perch;
  final Crossing? crossing;
  final double height;
  final double stickerSize;
  final String? mood;
  final double radius;
  final double depth;
  final bool moves;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return StickerButton(
      label,
      onTap: onTap,
      sticker: sticker,
      note: note,
      color: scheme.primary,
      textColor: scheme.onPrimary,
      perch: perch,
      crossing: crossing,
      height: height,
      stickerSize: stickerSize,
      mood: mood,
      radius: radius,
      depth: depth,
      moves: moves,
    );
  }
}

/// A 3D button for a submit that waits for the server: it narrows while the
/// request is in flight, then shows [done] or [failed] before settling back.
///
/// [onTap] completes with whether the request worked. A thrown error counts
/// as false. Null switches the button off.
class GWorkButton extends StatelessWidget {
  const GWorkButton({
    super.key,
    required this.label,
    required this.done,
    required this.failed,
    required this.sticker,
    required this.onTap,
    this.height = 76,
    this.working = 'working',
  });

  final String label;
  final String done;
  final String failed;
  final String sticker;
  final Future<bool> Function()? onTap;
  final double height;

  /// What screen readers hear after the label while the button is busy.
  final String working;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return WorkButton(
      label,
      done: done,
      failed: failed,
      sticker: sticker,
      onTap: onTap,
      color: scheme.primary,
      textColor: scheme.onPrimary,
      doneColor: GColors.spruce,
      failedColor: GColors.mauve,
      working: working,
      height: height,
    );
  }
}

/// A slide-to-confirm button, for an action that should not happen by
/// accident such as the host starting the game. Null [onDone] switches it
/// off: the knob returns and the sticker shakes its head.
class GSlideButton extends StatelessWidget {
  const GSlideButton({
    super.key,
    required this.label,
    required this.sticker,
    required this.onDone,
    this.height = 72,
  });

  final String label;
  final String sticker;
  final VoidCallback? onDone;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SlideButton(
      label,
      sticker: sticker,
      onDone: onDone,
      color: scheme.primary,
      textColor: scheme.onPrimary,
      height: height,
    );
  }
}
