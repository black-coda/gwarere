import 'package:material_ui/material_ui.dart';

import '../../../core/theme.dart';
import '../../../ui/banner.dart';
import '../../../ui/soft_icon_button.dart';

/// The frame around every NPAT game screen: room code and round up top, a
/// mute switch, leave, and the banners for reconnecting and failed actions.
class NpatGameScaffold extends StatelessWidget {
  const NpatGameScaffold({
    super.key,
    required this.roomCode,
    required this.roundLabel,
    required this.live,
    required this.leaving,
    required this.reconnecting,
    required this.muted,
    required this.onToggleMute,
    required this.onLeave,
    required this.child,
    this.notice,
    this.actionError,
    this.onDismissNotice,
    this.onDismissActionError,
  });

  final String roomCode;
  final String roundLabel;
  final bool live;
  final bool leaving;
  final bool reconnecting;
  final bool muted;
  final VoidCallback onToggleMute;
  final VoidCallback onLeave;
  final Widget child;
  final String? notice;
  final String? actionError;
  final VoidCallback? onDismissNotice;
  final VoidCallback? onDismissActionError;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                GSpace.sm,
                GSpace.sm,
                GSpace.sm,
                0,
              ),
              child: Row(
                children: [
                  SoftIconButton(
                    key: const ValueKey('leave-room-button'),
                    icon: Icons.logout_rounded,
                    tooltip: leaving ? 'Leaving room…' : 'Leave room',
                    onPressed: live && !leaving ? onLeave : null,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: GSpace.sm,
                      ),
                      child: Semantics(
                        container: true,
                        label: 'Room $roomCode, $roundLabel',
                        child: ExcludeSemantics(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'ROOM $roomCode',
                                  style: GText.label.copyWith(
                                    color: ink.withValues(alpha: 0.6),
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  roundLabel,
                                  style: GText.label.copyWith(
                                    color: ink.withValues(alpha: 0.75),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  SoftIconButton(
                    key: const ValueKey('mute-button'),
                    icon: muted
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                    tooltip: muted ? 'Unmute sound' : 'Mute sound',
                    onPressed: onToggleMute,
                  ),
                ],
              ),
            ),
            if (reconnecting)
              const Padding(
                padding: EdgeInsets.fromLTRB(
                  GSpace.md,
                  GSpace.sm,
                  GSpace.md,
                  0,
                ),
                child: GBanner(
                  message: 'Reconnecting',
                  tone: GBannerTone.reconnecting,
                ),
              ),
            if (leaving)
              const Padding(
                padding: EdgeInsets.fromLTRB(
                  GSpace.md,
                  GSpace.sm,
                  GSpace.md,
                  0,
                ),
                child: GBanner(
                  message: 'Leaving room…',
                  tone: GBannerTone.info,
                ),
              ),
            if (notice != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  GSpace.md,
                  GSpace.sm,
                  GSpace.md,
                  0,
                ),
                child: GBanner(
                  message: notice!,
                  tone: GBannerTone.error,
                  onDismiss: onDismissNotice,
                ),
              ),
            if (actionError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  GSpace.md,
                  GSpace.sm,
                  GSpace.md,
                  0,
                ),
                child: GBanner(
                  message: actionError!,
                  tone: GBannerTone.error,
                  onDismiss: onDismissActionError,
                ),
              ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
