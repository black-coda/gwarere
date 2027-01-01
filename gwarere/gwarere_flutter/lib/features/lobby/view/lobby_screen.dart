import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/theme.dart';
import '../../../ui/banner.dart';
import '../../../ui/g_buttons.dart';
import '../../../ui/game_character.dart';
import '../../../ui/pill_button.dart';
import '../../../ui/player_stage.dart';
import '../../../ui/room_code.dart';
import '../../../ui/soft_icon_button.dart';
import '../../games/game_catalog.dart';
import '../bloc/room_bloc.dart';
import '../data/lobby_tour_store.dart';

/// The room lobby: code, a stage of player stickers, settings and the host's
/// start button.
///
/// While the connection is down the last view stays on screen with every
/// character asleep and every action disabled, and a banner says
/// "Reconnecting". Leaving asks first with a sticker dialog.
class LobbyScreen extends StatefulWidget {
  const LobbyScreen({
    super.key,
    required this.currentUserId,
    required this.currentCharacter,
    required this.lobbyTourStore,
  });

  final String currentUserId;

  /// The wobbo character the player picked for themselves.
  final String currentCharacter;
  final LobbyTourStore lobbyTourStore;

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  final GlobalKey _codeKey = GlobalKey();
  final GlobalKey _stageKey = GlobalKey();
  final GlobalKey _settingsKey = GlobalKey();
  final GlobalKey _leaveKey = GlobalKey();

  String? _lastHostId;
  String? _hostNotice;

  bool _playersSeeded = false;
  Set<String> _knownPlayerIds = {};
  bool _wasReconnecting = false;
  bool _tourChecked = false;
  bool _tourShowing = false;
  bool _askingLeave = false;

  @override
  void initState() {
    super.initState();
    // The lobby can mount straight into a live view (after create or join),
    // which no listener event announces. Remember its host and players
    // silently, so only later changes count as news.
    final state = context.read<RoomBloc>().state;
    if (state is RoomLive) {
      _lastHostId = state.view.hostId;
      _seedPlayers(state.view);
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowTour());
    }
  }

  void _seedPlayers(RoomView view) {
    _playersSeeded = true;
    _knownPlayerIds = view.players.map((player) => player.userId).toSet();
  }

  void _onRoomStateChanged(RoomState state) {
    switch (state) {
      case RoomLive(:final view):
        _wasReconnecting = false;
        _trackHostChange(view);
        _trackPlayers(view);
        _maybeShowTour();
      case RoomReconnecting(:final last):
        if (last != null && !_wasReconnecting) {
          _showBanner(
            const LiquidBanner(
              title: 'Reconnecting',
              body: 'Your room will pick up where it left off.',
              sticker: 'offline',
            ),
          );
        }
        _wasReconnecting = true;
      default:
        _wasReconnecting = false;
    }
  }

  void _showBanner(LiquidBanner banner) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showLiquidBanner(context, banner);
    });
  }

  void _trackHostChange(RoomView view) {
    final previous = _lastHostId;
    final current = view.hostId;
    _lastHostId = current;
    if (previous == null || previous == current) return;

    final message = current == widget.currentUserId
        ? 'You are the host now.'
        : null;
    if (message != _hostNotice) {
      setState(() => _hostNotice = message);
    }
  }

  void _trackPlayers(RoomView view) {
    final ids = view.players.map((player) => player.userId).toSet();
    if (!_playersSeeded) {
      _seedPlayers(view);
      return;
    }
    final joined = view.players
        .where(
          (player) =>
              player.userId != widget.currentUserId &&
              !_knownPlayerIds.contains(player.userId),
        )
        .toList();
    _knownPlayerIds = ids;

    for (final player in joined) {
      final count = view.players.length;
      final countLabel = count == 1
          ? '1 player is in'
          : '$count players are in';
      _showBanner(
        LiquidBanner(
          title: '${player.name} is in',
          body: countLabel,
          sticker: player.character,
        ),
      );
    }
  }

  Future<void> _maybeShowTour() async {
    if (_tourChecked || _tourShowing || !mounted) return;
    _tourChecked = true;
    final seen = await widget.lobbyTourStore.seen(widget.currentUserId);
    if (!mounted || seen) return;
    if (context.read<RoomBloc>().state is! RoomLive) {
      _tourChecked = false;
      return;
    }

    _tourShowing = true;
    final steps = [
      TourStep(
        'Share the room code',
        body: 'Friends join with this 4-letter code.',
        target: _codeKey,
      ),
      TourStep(
        'Your party',
        body: 'Tap a sticker to react. Hold to see who. Drag to play.',
        target: _stageKey,
      ),
      TourStep(
        'Leaving the room',
        body: 'You can leave any time and join again with the code.',
        target: _leaveKey,
        mood: Mood.calm,
      ),
    ];
    await showTour(
      context,
      guide: widget.currentCharacter,
      steps: steps,
      next: 'Next',
      back: 'Back',
      skip: 'Skip',
      done: 'Got it',
    );
    _tourShowing = false;
    try {
      await widget.lobbyTourStore.markSeen(widget.currentUserId);
    } catch (_) {
      // A tour that cannot be remembered is still better shown than stuck.
    }
  }

  Future<void> _confirmLeave() async {
    if (_askingLeave) return;
    final bloc = context.read<RoomBloc>();
    if (bloc.state is! RoomLive) return;

    _askingLeave = true;
    final leave = await showStickerDialog<bool>(
      context,
      sticker: widget.currentCharacter,
      title: 'Leave the room?',
      body: 'You can join again with the room code.',
      mood: Mood.surprised,
      choices: const [
        StickerChoice('Stay', false, main: true),
        StickerChoice('Leave', true),
      ],
    );
    _askingLeave = false;
    if (leave == true && mounted) {
      context.read<RoomBloc>().add(const RoomLeftRequested());
    }
  }

  void _handleSystemBack() {
    final bloc = context.read<RoomBloc>();
    final state = bloc.state;
    if (state is RoomLive) {
      _confirmLeave();
    } else if (state is RoomClosed) {
      bloc.add(const RoomClosedDismissed());
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleSystemBack();
      },
      child: BlocConsumer<RoomBloc, RoomState>(
        listener: (context, state) => _onRoomStateChanged(state),
        builder: (context, state) {
          final Widget screen;
          switch (state) {
            case RoomClosed(:final message):
              screen = _ClosedView(
                message: message,
                character: widget.currentCharacter,
              );
            case RoomConnecting():
              screen = _WaitingView(
                message: 'Opening room…',
                character: widget.currentCharacter,
              );
            case RoomLeaving(:final last) when last == null:
              screen = _WaitingView(
                message: 'Leaving room…',
                character: widget.currentCharacter,
              );
            case RoomReconnecting(:final last) when last == null:
              screen = const _OfflineView();
            case RoomLive(:final view, :final notice):
              screen = _LobbyView(
                view: view,
                currentUserId: widget.currentUserId,
                currentCharacter: widget.currentCharacter,
                live: true,
                leaving: false,
                notice: notice,
                hostNotice: _hostNotice,
                onDismissHostNotice: () => setState(() => _hostNotice = null),
                onBack: _handleSystemBack,
                onLeave: _confirmLeave,
                codeKey: _codeKey,
                stageKey: _stageKey,
                settingsKey: _settingsKey,
                leaveKey: _leaveKey,
              );
            case RoomReconnecting(:final last, :final notice):
              screen = _LobbyView(
                view: last!,
                currentUserId: widget.currentUserId,
                currentCharacter: widget.currentCharacter,
                live: false,
                leaving: false,
                notice: notice,
                hostNotice: _hostNotice,
                onDismissHostNotice: () => setState(() => _hostNotice = null),
                onBack: _handleSystemBack,
                onLeave: _confirmLeave,
                codeKey: _codeKey,
                stageKey: _stageKey,
                settingsKey: _settingsKey,
                leaveKey: _leaveKey,
              );
            case RoomLeaving(:final last):
              screen = _LobbyView(
                view: last!,
                currentUserId: widget.currentUserId,
                currentCharacter: widget.currentCharacter,
                live: false,
                leaving: true,
                hostNotice: _hostNotice,
                onDismissHostNotice: () => setState(() => _hostNotice = null),
                onBack: _handleSystemBack,
                onLeave: _confirmLeave,
                codeKey: _codeKey,
                stageKey: _stageKey,
                settingsKey: _settingsKey,
                leaveKey: _leaveKey,
              );
            default:
              screen = _WaitingView(
                message: 'Opening room…',
                character: widget.currentCharacter,
              );
          }
          return screen;
        },
      ),
    );
  }
}

class _LobbyView extends StatelessWidget {
  const _LobbyView({
    required this.view,
    required this.currentUserId,
    required this.currentCharacter,
    required this.live,
    required this.leaving,
    required this.hostNotice,
    required this.onDismissHostNotice,
    required this.onBack,
    required this.onLeave,
    required this.codeKey,
    required this.stageKey,
    required this.settingsKey,
    required this.leaveKey,
    this.notice,
  });

  final RoomView view;
  final String currentUserId;
  final String currentCharacter;
  final bool live;
  final bool leaving;
  final String? notice;
  final String? hostNotice;
  final VoidCallback onDismissHostNotice;

  /// Leaves the room the way the system back gesture does: ask first, then
  /// go home. Disabled while the room is reconnecting or already leaving.
  final VoidCallback onBack;
  final VoidCallback onLeave;
  final GlobalKey codeKey;
  final GlobalKey stageKey;
  final GlobalKey settingsKey;
  final GlobalKey leaveKey;

  /// The room's game as the catalog names it, falling back to the raw id
  /// for anything the client does not know yet.
  static String _gameName(String gameId) =>
      gameCatalog
          .where((game) => game.id == gameId)
          .map((game) => game.name)
          .firstOrNull ??
      gameId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ink = scheme.onSurface;
    final players = view.players;
    final isHost = view.hostId == currentUserId;
    final actionsDisabled = !live || leaving;
    final isReconnecting = !live && !leaving;

    String? hostName;
    for (final player in players) {
      if (player.userId == view.hostId) {
        hostName = player.name;
        break;
      }
    }

    final mutedBody = GText.body.copyWith(
      color: ink.withValues(alpha: 0.75),
    );
    final playerCount = players.length == 1
        ? '1 player is in'
        : '${players.length} players are in';

    return Scaffold(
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
                  // const SizedBox(height: GSpace.sm),
                  if (isReconnecting) ...[
                    // The liquid banner shown on reconnect carries the words;
                    // this keeps the state readable if it has already faded.
                    const GBanner(
                      message: 'Reconnecting',
                      tone: GBannerTone.reconnecting,
                    ),
                    const SizedBox(height: GSpace.sm),
                  ],
                  if (notice != null) ...[
                    GBanner(
                      message: notice!,
                      tone: GBannerTone.error,
                      onDismiss: () => context.read<RoomBloc>().add(
                        const RoomNoticeDismissed(),
                      ),
                    ),
                    const SizedBox(height: GSpace.sm),
                  ],
                  if (hostNotice != null) ...[
                    GBanner(
                      message: hostNotice!,
                      tone: GBannerTone.info,
                      onDismiss: onDismissHostNotice,
                    ),
                    const SizedBox(height: GSpace.sm),
                  ],
                  Enter(
                    order: 1,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: .spaceBetween,
                          children: [
                            Text(
                              'Lobby',
                              style: theme.textTheme.headlineMedium,
                            ),
                            Enter(
                              order: 0,
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: SizedBox.square(
                                  dimension: 30,
                                  child: Center(
                                    child: SoftIconButton(
                                      icon: CupertinoIcons.square_arrow_left,
                                      tooltip: 'Back',
                                      iconSize: 16,
                                      onPressed: actionsDisabled
                                          ? null
                                          : onBack,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: GSpace.xs),
                        Wrap(
                          spacing: GSpace.sm,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(playerCount, style: mutedBody),
                            Text(
                              _gameName(view.gameId),
                              style: GText.label.copyWith(
                                color: ink.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: GSpace.md),
                  Enter(
                    order: 2,
                    child: Container(
                      key: stageKey,
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(GRadius.card),
                      ),
                      child: players.isEmpty
                          ? const StickerEmpty(
                              sticker: 'party',
                              title: 'Invite a friend',
                              body: 'Share the room code so friends can join.',
                              size: 120,
                            )
                          : PlayerStage(
                              players: players,
                              currentUserId: currentUserId,
                              live: live && !leaving,
                            ),
                    ),
                  ),
                  const SizedBox(height: GSpace.xs),
                  Text(
                    'Tap a sticker to react. Hold to see who. Drag to play.',
                    textAlign: TextAlign.center,
                    style: GText.label.copyWith(
                      color: ink.withValues(alpha: 0.62),
                    ),
                  ),
                  const SizedBox(height: GSpace.md),
                  Enter(
                    order: 3,
                    child: RoomCode(key: codeKey, code: view.code),
                  ),
                  const SizedBox(height: GSpace.md),
                  Enter(
                    order: 4,
                    child: _SettingsCard(
                      key: settingsKey,
                      duplicatePoints: view.duplicatePoints,
                    ),
                  ),
                  const SizedBox(height: GSpace.lg),
                  Enter(
                    order: 5,
                    child: isHost
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              GSlideButton(
                                key: const ValueKey('start-round-button'),
                                label: 'Start round',
                                sticker: currentCharacter,
                                onDone: players.length >= 2 && live && !leaving
                                    ? () => context.read<RoomBloc>().add(
                                        const RoomGameStartRequested(),
                                      )
                                    : null,
                              ),
                              const SizedBox(height: GSpace.sm),
                              Text(
                                players.length < 2
                                    ? 'Invite at least one friend to start.'
                                    : !live
                                    ? 'Reconnecting… you can start when you are back.'
                                    : 'Slide to start when everyone is ready.',
                                style: mutedBody,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          )
                        : Text(
                            hostName == null
                                ? 'Waiting for the host to start.'
                                : 'Waiting for $hostName to start.',
                            style: mutedBody,
                            textAlign: TextAlign.center,
                          ),
                  ),
                  const SizedBox(height: GSpace.md),
                  Enter(
                    order: 6,
                    child: SoftButton(
                      key: leaveKey,
                      label: leaving ? 'Leaving room…' : 'Leave room',
                      icon: Icons.logout_rounded,
                      loading: leaving,
                      onPressed: actionsDisabled ? null : onLeave,
                    ),
                  ),
                  const SizedBox(height: GSpace.lg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({super.key, required this.duplicatePoints});

  final int duplicatePoints;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ink = scheme.onSurface;
    final label = duplicatePoints > 0
        ? '+$duplicatePoints points'
        : '$duplicatePoints points';

    return Container(
      padding: const EdgeInsets.all(GSpace.md),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(GRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: GColors.olive.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.copy_all_rounded,
                  size: 22,
                  color: GColors.olive,
                ),
              ),
              const SizedBox(width: GSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Duplicate answers',
                      style: GText.body.copyWith(
                        fontWeight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'When two players write the same answer.',
                      style: GText.label.copyWith(
                        fontWeight: FontWeight.w400,
                        height: 18 / 13,
                        color: ink.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: GSpace.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(GRadius.pill),
            ),
            child: Text(label, style: GText.label.copyWith(color: ink)),
          ),
        ],
      ),
    );
  }
}

class _WaitingView extends StatelessWidget {
  const _WaitingView({required this.message, required this.character});

  final String message;
  final String character;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(GSpace.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GameCharacter.named(
                  character: character,
                  size: 112,
                  mood: CharacterMood.thinking,
                  semanticLabel: 'Your character',
                ),
                const SizedBox(height: GSpace.md),
                TypingDots(color: scheme.onSurface, semanticLabel: message),
                const SizedBox(height: GSpace.md),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: GText.body.copyWith(color: scheme.onSurface),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OfflineView extends StatelessWidget {
  const _OfflineView();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: StickerEmpty(
          sticker: 'offline',
          title: 'No connection',
          body: 'Reconnecting…',
        ),
      ),
    );
  }
}

class _ClosedView extends StatelessWidget {
  const _ClosedView({required this.message, required this.character});

  final String message;
  final String character;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: StickerEmpty(
          sticker: 'no_results',
          title: message,
          body: 'The host may have closed the room.',
          action: SizedBox(
            width: 260,
            child: GStickerButton(
              label: 'Back to home',
              sticker: character,
              height: 72,
              onTap: () => context.read<RoomBloc>().add(
                const RoomClosedDismissed(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
