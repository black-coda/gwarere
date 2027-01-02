import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/entry_intent.dart';
import '../../../core/game_audio.dart';
import '../../../core/theme.dart';
import '../../../ui/game_character.dart';
import '../../lobby/bloc/room_bloc.dart';
import '../../lobby/data/lobby_tour_store.dart';
import '../../lobby/data/room_repository.dart';
import '../../lobby/view/lobby_screen.dart';
import '../../npat/view/npat_game_screen.dart';
import '../../og/view/og_game_screen.dart';
import '../../session/session_cubit.dart';
import '../../session/view/name_screen.dart';
import '../../xo/view/xo_game_screen.dart';
import '../../games/game_catalog.dart';
import 'home_screen.dart';
import 'home_shell.dart';
import 'join_room_screen.dart';

/// The signed-in app: Home, Join and the Lobby, all sharing one [RoomBloc].
///
/// Which screen shows follows the room state. Home and Join are two views of
/// the same root screen, so leaving a room always lands on Home.
class SignedInFlow extends StatefulWidget {
  const SignedInFlow({
    super.key,
    required this.userId,
    required this.playerName,
    required this.character,
    required this.lobbyTourStore,
    this.initialIntent,
    this.onEntryHandled,
  });

  final String userId;
  final String playerName;

  /// The wobbo character the player picked for themselves.
  final String character;
  final LobbyTourStore lobbyTourStore;

  /// Where the last onboarding step sent the player, if any.
  final EntryIntent? initialIntent;

  /// Tells the gate that [initialIntent] has been used.
  final VoidCallback? onEntryHandled;

  @override
  State<SignedInFlow> createState() => _SignedInFlowState();
}

class _SignedInFlowState extends State<SignedInFlow> {
  late final RoomBloc _roomBloc;
  bool _showJoin = false;
  bool _entryCreating = false;

  static bool _isInRoom(RoomState state) =>
      state is RoomConnecting ||
      state is RoomLive ||
      state is RoomReconnecting ||
      state is RoomLeaving ||
      state is RoomClosed;

  static RoomView? _viewIn(RoomState state) => switch (state) {
    RoomLive(:final view) => view,
    RoomReconnecting(:final last) => last,
    RoomLeaving(:final last) => last,
    _ => null,
  };

  /// Whether the client can play this room's game: the catalog is the list
  /// of games the app has screens for.
  static bool _isKnownGame(String gameId) =>
      gameCatalog.any((game) => game.id == gameId);

  @override
  void initState() {
    super.initState();
    _roomBloc = RoomBloc(repository: context.read<RoomRepository>());
    unawaited(GameAudio.instance.playMenuMusic());
    final intent = widget.initialIntent;
    if (intent != null) {
      widget.onEntryHandled?.call();
      _showJoin = intent == EntryIntent.joinRoom;
      _entryCreating = intent == EntryIntent.createRoom;
      if (_entryCreating) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _roomBloc.add(
            RoomCreateRequested(
              name: widget.playerName,
              gameId: HomeScreen.gameId,
              duplicatePoints: HomeScreen.duplicatePoints,
              character: widget.character,
            ),
          );
        });
      }
    }
  }

  @override
  void dispose() {
    unawaited(GameAudio.instance.stopAll());
    _roomBloc.close();
    super.dispose();
  }

  /// Routes the background music to the screen currently on show.
  void _syncMusic(RoomState state) {
    final view = _viewIn(state);
    final inGame =
        view != null &&
        _isKnownGame(view.gameId) &&
        view.status != RoomStatus.lobby;
    if (inGame) {
      unawaited(GameAudio.instance.startGameMusic());
    } else {
      unawaited(GameAudio.instance.playMenuMusic());
    }
  }

  void _backToHome() {
    if (_roomBloc.state is RoomSubmitting) return;
    _roomBloc.add(const RoomFailureDismissed());
    setState(() => _showJoin = false);
  }

  void _openJoin() {
    _roomBloc.add(const RoomFailureDismissed());
    setState(() => _showJoin = true);
  }

  Future<void> _editName() async {
    final session = context.read<SessionCubit>();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NameScreen(
          userId: widget.userId,
          character: widget.character,
          initialName: widget.playerName,
          headline: 'Change your name',
          saveLabel: 'Save name',
          showBack: true,
          onSave: session.setName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<RoomBloc>.value(
      value: _roomBloc,
      child: BlocConsumer<RoomBloc, RoomState>(
        listener: (context, state) {
          _syncMusic(state);
          if (_showJoin && _isInRoom(state)) {
            setState(() => _showJoin = false);
          }
          if (_entryCreating && state is! RoomSubmitting) {
            setState(() => _entryCreating = false);
          }
        },
        builder: (context, state) {
          if (_isInRoom(state)) {
            final view = _viewIn(state);
            if (view != null &&
                _isKnownGame(view.gameId) &&
                view.status != RoomStatus.lobby) {
              return switch (view.gameId) {
                'og' => OgGameScreen(
                  key: ValueKey('og-game-${view.roomId}'),
                  roomId: view.roomId,
                  currentUserId: widget.userId,
                  currentCharacter: widget.character,
                ),
                'xo' => XoGameScreen(
                  key: ValueKey('xo-game-${view.roomId}'),
                  roomId: view.roomId,
                  currentUserId: widget.userId,
                  currentCharacter: widget.character,
                ),
                _ => NpatGameScreen(
                  key: ValueKey('npat-game-${view.roomId}'),
                  roomId: view.roomId,
                  currentUserId: widget.userId,
                  currentCharacter: widget.character,
                ),
              };
            }
            return LobbyScreen(
              currentUserId: widget.userId,
              currentCharacter: widget.character,
              lobbyTourStore: widget.lobbyTourStore,
            );
          }
          if (_entryCreating) {
            return _StartingRoomView(character: widget.character);
          }
          if (_showJoin) {
            return JoinRoomScreen(
              userId: widget.userId,
              playerName: widget.playerName,
              character: widget.character,
              onBack: _backToHome,
            );
          }
          return HomeShell(
            userId: widget.userId,
            playerName: widget.playerName,
            character: widget.character,
            onChangeName: _editName,
            onJoinRoom: _openJoin,
          );
        },
      ),
    );
  }
}

class _StartingRoomView extends StatelessWidget {
  const _StartingRoomView({required this.character});

  final String character;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GameCharacter.named(
                character: character,
                size: 120,
                mood: CharacterMood.thinking,
                semanticLabel: 'Your character',
              ),
              const SizedBox(height: GSpace.md),
              TypingDots(
                color: scheme.onSurface,
                semanticLabel: 'Creating room',
              ),
              const SizedBox(height: GSpace.md),
              Text(
                'Creating room…',
                textAlign: TextAlign.center,
                style: GText.body.copyWith(color: scheme.onSurface),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
