import 'package:material_ui/material_ui.dart';

import '../../../ui/g_nav_bar.dart';
import '../../games/view/games_screen.dart';
import 'home_screen.dart';
import 'placeholder_screen.dart';

/// The signed-in root of the app: the three tabs behind the floating pill
/// nav — Games, Home and the placeholder — with the pill at the bottom.
///
/// Only the root lives here. Joining a room and the lobby take the whole
/// screen and hide the pill, so this shell is swapped out while a room is
/// open.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.userId,
    required this.playerName,
    required this.character,
    required this.onChangeName,
    required this.onJoinRoom,
  });

  final String userId;
  final String playerName;

  /// The wobbo character the player picked for themselves.
  final String character;
  final VoidCallback onChangeName;
  final VoidCallback onJoinRoom;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  /// Home sits under the middle button of the pill, as in the mock-up.
  static const int _homeIndex = 1;

  int _index = _homeIndex;

  void _select(int index) {
    if (index == _index) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        // Tight constraints: each screen is a Scaffold and must fill the body.
        sizing: StackFit.expand,
        index: _index,
        children: [
          GamesScreen(
            playerName: widget.playerName,
            character: widget.character,
          ),
          HomeScreen(
            userId: widget.userId,
            playerName: widget.playerName,
            character: widget.character,
            onChangeName: widget.onChangeName,
            onJoinRoom: widget.onJoinRoom,
          ),
          const PlaceholderScreen(),
        ],
      ),
      bottomNavigationBar: GNavBar(
        currentIndex: _index,
        onSelect: _select,
        destinations: const [
          GNavBarDestination(
            icon: Icons.casino_rounded,
            label: 'Games',
          ),
          GNavBarDestination(
            icon: Icons.home_rounded,
            label: 'Home',
          ),
          GNavBarDestination(
            icon: Icons.grid_view_rounded,
            label: 'More',
          ),
        ],
      ),
    );
  }
}
