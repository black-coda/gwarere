import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gwarere/ui/soft_icon_button.dart' show SoftIconButton;
// import 'package:gwarere/ui/soft_icon_button.dart' show SoftIconButton;
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/theme.dart';
import '../../../ui/banner.dart';
import '../../../ui/g_buttons.dart';
import '../../../ui/game_character.dart';
import '../../lobby/bloc/room_bloc.dart';
import '../game_catalog.dart';

/// One game, explained: what it is, how it goes, what it pays, and the one
/// action that matters — a room of this game.
///
/// The rules scroll under a small bar that keeps the back button and, once
/// the header has gone, the game's title; the Play button is pinned to the
/// bottom so it is always in reach. The room itself belongs to the flow
/// above this route, so the listener pops as soon as a room opens and the
/// lobby takes the screen; leaving by hand only ever comes back to the list.
class GameDetailScreen extends StatefulWidget {
  const GameDetailScreen({
    super.key,
    required this.game,
    required this.playerName,
    required this.character,
  });

  final GameEntry game;

  /// The name and wobbo character of the player starting the room.
  final String playerName;
  final String character;

  @override
  State<GameDetailScreen> createState() => _GameDetailScreenState();
}

class _GameDetailScreenState extends State<GameDetailScreen> {
  /// How much of the small title in the top bar has faded in: 0 while the
  /// header's own title is on screen, 1 once it has scrolled away.
  final ValueNotifier<double> _collapsed = ValueNotifier(0);

  late final ScrollController _scroll = ScrollController()
    ..addListener(_trackCollapse);

  void _trackCollapse() {
    // The header's title slides under the bar at around 100px of scroll;
    // fade the small one in over the next 40.
    _collapsed.value = ((_scroll.offset - 100) / 40).clamp(0, 1).toDouble();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _collapsed.dispose();
    super.dispose();
  }

  Future<bool> _create() async {
    final bloc = context.read<RoomBloc>();
    if (bloc.state is RoomSubmitting) return false;
    final outcome = bloc.stream.firstWhere((state) => state is! RoomSubmitting);
    bloc.add(
      RoomCreateRequested(
        name: widget.playerName,
        gameId: widget.game.id,
        duplicatePoints: widget.game.duplicatePoints,
        character: widget.character,
      ),
    );
    try {
      final next = await outcome;
      return next is RoomConnecting || next is RoomLive;
    } catch (_) {
      return false;
    }
  }

  void _back() {
    final bloc = context.read<RoomBloc>();
    if (bloc.state is RoomSubmitting) return;
    bloc.add(const RoomFailureDismissed());
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ink = scheme.onSurface;
    final page = theme.scaffoldBackgroundColor;
    final state = context.watch<RoomBloc>().state;
    final submitting = state is RoomSubmitting;
    final failure = state is RoomActionFailed ? state.message : null;

    return BlocListener<RoomBloc, RoomState>(
      listenWhen: (_, next) => next is RoomConnecting || next is RoomLive,
      listener: (context, state) {
        final navigator = Navigator.of(context);
        if (navigator.canPop()) navigator.pop();
      },
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back();
        },
        child: Scaffold(
          body: SafeArea(
            // Everything sits inside the safe area — the bar keeps clear of
            // the status bar, the Play bar clear of the home indicator.
            child: Column(
              children: [
                Expanded(
                  child: CustomScrollView(
                    controller: _scroll,
                    slivers: [
                      SliverAppBar(
                        pinned: true,
                        backgroundColor: page,
                        surfaceTintColor: Colors.transparent,
                        scrolledUnderElevation: 0,
                        leadingWidth: 35,
                        automaticallyImplyActions: false,

                        title: ValueListenableBuilder<double>(
                          valueListenable: _collapsed,
                          builder: (context, t, _) => Opacity(
                            opacity: t,
                            child: ExcludeSemantics(
                              child: Text(
                                widget.game.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          GSpace.md,
                          GSpace.xs,
                          GSpace.md,
                          GSpace.lg,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxWidth: 480,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Enter(
                                    order: 1,
                                    child: _Header(game: widget.game),
                                  ),
                                  const SizedBox(height: GSpace.md),
                                  Enter(
                                    order: 2,
                                    child: Text(
                                      widget.game.about,
                                      style: GText.body.copyWith(
                                        height: 1.5,
                                        color: ink.withValues(alpha: 0.78),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: GSpace.md),
                                  Enter(
                                    order: 3,
                                    child: _Section(
                                      title: 'How to play',
                                      icon: Icons.rule_rounded,
                                      child: _Steps(
                                        steps: widget.game.howToPlay,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: GSpace.md),
                                  Enter(
                                    order: 4,
                                    child: _Section(
                                      title: 'Scoring',
                                      icon: Icons.emoji_events_rounded,
                                      child: _Scores(
                                        lines: widget.game.scoring,
                                        note: widget.game.scoringNote,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: GSpace.xl),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // A failed create stays above the button that retries it,
                // wherever the rules have scrolled to.
                if (failure != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      GSpace.md,
                      0,
                      GSpace.md,
                      GSpace.sm,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: GBanner(
                          message: failure,
                          tone: GBannerTone.error,
                        ),
                      ),
                    ),
                  ),
                _PlayBar(character: widget.character, onCreate: _create),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The one action, pinned to the bottom of the screen: the rules can
/// scroll as far as they like, Play never leaves the thumb's reach.
class _PlayBar extends StatelessWidget {
  const _PlayBar({required this.character, required this.onCreate});

  /// The wobbo character that stands on the button.
  final String character;
  final Future<bool> Function() onCreate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: ink.withValues(alpha: 0.08))),
      ),
      // Room for the sticker that stands on the button.
      padding: const EdgeInsets.fromLTRB(
        GSpace.md,
        GSpace.md,
        GSpace.md,
        GSpace.sm,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: GWorkButton(
            key: const ValueKey('create-game-room-button'),
            label: 'Play',
            done: 'Play',
            failed: 'Try again',
            working: 'creating',
            sticker: character,
            onTap: onCreate,
          ),
        ),
      ),
    );
  }
}

/// The game's face, kept short: sticker, name on two even lines, and the
/// three facts a player checks before pressing Play.
class _Header extends StatelessWidget {
  const _Header({required this.game});

  final GameEntry game;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final time = game.timePerRound;

    return Container(
      padding: const EdgeInsets.all(GSpace.md),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(GRadius.card),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GameCharacter.named(
            character: game.sticker,
            size: 72,
            showShadow: true,
            mood: .wave,
            semanticLabel: '${game.name} sticker',
          ),
          const SizedBox(height: GSpace.sm),
          Text(
            _twoLines(game.name),
            textAlign: TextAlign.center,
            // The body font in bold: the brush font is charming but harder
            // to read at a glance, and the card already sets this name in
            // the body font.
            style: theme.textTheme.headlineMedium?.copyWith(
              fontFamily: GFonts.body,
            ),
          ),
          const SizedBox(height: GSpace.sm),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: GSpace.sm,
            runSpacing: GSpace.sm,
            children: [
              _chip(context, Icons.groups_rounded, game.playersShortLabel),
              if (time != null)
                _chip(context, Icons.timer_rounded, _timeLabel(time)),
              if (game.rounds != null)
                _chip(context, Icons.repeat_rounded, '${game.rounds} rounds'),
            ],
          ),
        ],
      ),
    );
  }
}

/// One quiet fact under the title: an icon and a short label, in a pill.
Widget _chip(BuildContext context, IconData icon, String label) {
  final ink = Theme.of(context).colorScheme.onSurface;

  return Container(
    padding: const EdgeInsets.symmetric(horizontal: GSpace.sm + 4, vertical: 6),
    decoration: BoxDecoration(
      color: ink.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(GRadius.pill),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: ink.withValues(alpha: 0.65)),
        const SizedBox(width: GSpace.xs),
        // Loose, so a long label wraps inside the pill on a small screen
        // at large text instead of overflowing it.
        Flexible(
          child: Text(
            label,
            style: GText.label.copyWith(color: ink.withValues(alpha: 0.65)),
          ),
        ),
      ],
    ),
  );
}

/// [name] split across two lines as even as its words allow, so a long
/// title reads as two short balanced lines instead of one ragged one.
String _twoLines(String name) {
  final words = name.split(' ');
  if (words.length < 2) return name;
  var cut = 1;
  var gap = 1 << 30;
  for (var i = 1; i < words.length; i++) {
    final left = words.take(i).join(' ').length;
    final right = words.skip(i).join(' ').length;
    if ((left - right).abs() < gap) {
      gap = (left - right).abs();
      cut = i;
    }
  }
  return '${words.take(cut).join(' ')}\n${words.skip(cut).join(' ')}';
}

/// '90 sec', or a whole number of minutes as '2 min' — how long a round
/// lasts, short enough for a chip.
String _timeLabel(Duration d) => d.inSeconds >= 60 && d.inSeconds % 60 == 0
    ? '${d.inMinutes} min'
    : '${d.inSeconds} sec';

/// A titled white card holding one part of the rules.
class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = _accentOf(context);

    return Container(
      padding: const EdgeInsets.all(GSpace.md),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(GRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: accent),
              const SizedBox(width: GSpace.sm),
              Expanded(
                child: Text(
                  title,
                  style: GText.title.copyWith(fontSize: 18, height: 24 / 18),
                ),
              ),
            ],
          ),
          const SizedBox(height: GSpace.md),
          child,
        ],
      ),
    );
  }
}

/// The steps of the game, each under the one before it with its number.
class _Steps extends StatelessWidget {
  const _Steps({required this.steps});

  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final accent = _accentOf(context);
    // The number grows with the text setting, so it keeps fitting its
    // circle at 200% text.
    final fontSize = GText.label.fontSize ?? 13;
    final scale = MediaQuery.textScalerOf(context).scale(fontSize) / fontSize;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, step) in steps.indexed) ...[
          if (index > 0) const SizedBox(height: GSpace.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 26 * scale,
                height: 26 * scale,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${index + 1}',
                  style: GText.label.copyWith(color: accent),
                ),
              ),
              const SizedBox(width: GSpace.sm),
              Expanded(
                child: Text(
                  step,
                  style: GText.body.copyWith(
                    height: 1.4,
                    color: ink.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// What each kind of answer is worth, with its points in a pill, and any
/// rule worth spelling out under them — such as what a tied vote does.
class _Scores extends StatelessWidget {
  const _Scores({required this.lines, this.note});

  final List<({String what, String points})> lines;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final accent = _accentOf(context);
    final noteText = note;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, line) in lines.indexed) ...[
          if (index > 0) const SizedBox(height: GSpace.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  line.what,
                  style: GText.body.copyWith(
                    height: 1.4,
                    color: ink.withValues(alpha: 0.85),
                  ),
                ),
              ),
              const SizedBox(width: GSpace.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: GSpace.sm + 2,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(GRadius.pill),
                ),
                child: Text(
                  line.points,
                  style: GText.label.copyWith(fontSize: 15, color: accent),
                ),
              ),
            ],
          ),
        ],
        if (noteText != null) ...[
          const SizedBox(height: GSpace.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.how_to_vote_rounded,
                size: 16,
                color: ink.withValues(alpha: 0.55),
              ),
              const SizedBox(width: GSpace.xs),
              Expanded(
                child: Text(
                  noteText,
                  style: GText.body.copyWith(
                    fontSize: 14,
                    height: 1.4,
                    color: ink.withValues(alpha: 0.65),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Spruce on the cream page, its lighter twin on the dark one, so coloured
/// words keep their contrast in both.
Color _accentOf(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? GColors.darkSpruce
    : GColors.spruce;
