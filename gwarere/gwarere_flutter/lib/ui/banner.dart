import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

enum GBannerTone {
  error,
  info,
  reconnecting,
}

/// A message at the top of a screen, in a rounded pill-like card. Colour is
/// always paired with an icon and words.
class GBanner extends StatelessWidget {
  const GBanner({
    super.key,
    required this.message,
    required this.tone,
    this.onDismiss,
  });

  final String message;
  final GBannerTone tone;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final (Color background, IconData icon) = switch (tone) {
      GBannerTone.error => (GColors.mauve, Icons.error_outline),
      GBannerTone.info => (GColors.spruce, Icons.check_circle_outline),
      GBannerTone.reconnecting => (GColors.olive, Icons.wifi_off),
    };

    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: EdgeInsets.fromLTRB(16, 10, onDismiss == null ? 16 : 4, 10),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(GRadius.card),
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Icon(icon, size: 20, color: GColors.white),
            ),
            const SizedBox(width: GSpace.sm),
            Expanded(
              child: Text(
                message,
                style: GText.body.copyWith(
                  fontWeight: FontWeight.w600,
                  color: GColors.white,
                ),
              ),
            ),
            if (onDismiss != null)
              IconButton(
                onPressed: onDismiss,
                tooltip: 'Dismiss',
                icon: const Icon(Icons.close, size: 20, color: GColors.white),
                constraints: const BoxConstraints(
                  minWidth: 48,
                  minHeight: 48,
                ),
                padding: EdgeInsets.zero,
              ),
          ],
        ),
      ),
    );
  }
}
