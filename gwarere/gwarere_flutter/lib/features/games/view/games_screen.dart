import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/theme.dart';
import '../../../ui/game_card.dart';
import '../../lobby/bloc/room_bloc.dart';
import '../game_catalog.dart';
import 'game_detail_screen.dart';

/// Every game the app has, in one two-column grid of tiles.
///
/// Tapping a tile leaves the grid for that game's own screen: what it is,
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
                  for (final (rowIndex, row) in _gridRows().indexed) ...[
                    if (rowIndex > 0) const SizedBox(height: GSpace.sm),
                    // The scroll view leaves the height unbounded, so the row
                    // is given the height of its tallest tile to stretch into
                    // and the two cards in it always match.
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (column, (index, game)) in row.indexed) ...[
                            if (column > 0) const SizedBox(width: GSpace.sm),
                            Expanded(
                              child: Enter(
                                order: 2 + index,
                                child: GameCard(
                                  tile: true,
                                  name: game.name,
                                  playersLabel: game.playersLabel,
                                  character: game.sticker,
                                  onTap: () => _open(context, game),
                                ),
                              ),
                            ),
                          ],
                          // An odd row keeps the empty half open, so the grid
                          // stays two columns wide all the way down.
                          if (row.length == 1) const Expanded(child: SizedBox()),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: GSpace.md),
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

/// The catalog as rows of two, each game keeping its index so the entrance
/// order still runs left to right, top to bottom.
///
/// The rows are built by hand rather than with a `GridView`, because a grid
/// that fixes each tile's height clips the name when the phone scales text
/// up: a row sizes to its tallest tile instead.
List<List<(int, GameEntry)>> _gridRows() => [
  for (var start = 0; start < gameCatalog.length; start += 2)
    [
      for (
        var index = start;
        index < start + 2 && index < gameCatalog.length;
        index++
      )
        (index, gameCatalog[index]),
    ],
];

/// A quiet note under the grid while the next games are still being built.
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
