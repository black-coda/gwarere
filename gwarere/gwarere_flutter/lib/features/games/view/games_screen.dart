import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/theme.dart';
import '../../../ui/game_card.dart';
import '../../lobby/bloc/room_bloc.dart';
import '../game_catalog.dart';
import 'game_detail_screen.dart';

/// Every game the app has, in one list of cards.
///
/// Tapping a card leaves the list for that game's own screen: what it is,
/// how it goes, what it pays, and the button that starts a room of it.
class GamesScreen extends StatelessWidget {
  const GamesScreen({
    super.key,
    required this.playerName,
    required this.character,
  });

  /// The name and wobbo character of the player starting the room, handed
  /// on to the game's screen.
  final String playerName;
  final String character;

  void _open(BuildContext context, GameEntry game) {
    // The room bloc sits below the navigator, in the signed-in flow, so the
    // route is handed its own reference to the same bloc.
    final bloc = context.read<RoomBloc>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<RoomBloc>.value(
          value: bloc,
          child: GameDetailScreen(
            game: game,
            playerName: playerName,
            character: character,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ink = scheme.onSurface;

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
                  Enter(
                    order: 0,
                    child: Text(
                      'Games',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontFamily: GFonts.rogue,
                      ),
                    ),
                  ),
                  const SizedBox(height: GSpace.xs),
                  Enter(
                    order: 1,
                    child: Text(
                      '${gameCatalog.length} ${gameCatalog.length == 1 ? 'game' : 'games'} to play together',
                      style: GText.body.copyWith(
                        color: ink.withValues(alpha: 0.65),
                      ),
                    ),
                  ),
                  const SizedBox(height: GSpace.md),
                  for (final (index, game) in gameCatalog.indexed) ...[
                    Enter(
                      order: 2 + index,
                      child: GameCard(
                        name: game.name,
                        playersLabel: game.playersLabel,
                        character: game.sticker,
                        onTap: () => _open(context, game),
                      ),
                    ),
                    const SizedBox(height: GSpace.sm),
                  ],
                  const SizedBox(height: GSpace.sm),
                  Enter(
                    order: 2 + gameCatalog.length,
                    child: const _MoreOnTheWay(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A quiet note under the list while the next games are still being built.
class _MoreOnTheWay extends StatelessWidget {
  const _MoreOnTheWay();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;

    return Container(
      padding: const EdgeInsets.all(GSpace.md),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(GRadius.card),
      ),
      child: Row(
        children: [
          Icon(
            Icons.hourglass_top_rounded,
            size: 20,
            color: ink.withValues(alpha: 0.55),
          ),
          const SizedBox(width: GSpace.sm),
          Expanded(
            child: Text(
              'More games are on the way',
              style: GText.body.copyWith(color: ink.withValues(alpha: 0.65)),
            ),
          ),
        ],
      ),
    );
  }
}
