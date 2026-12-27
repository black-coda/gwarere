# Gwaréré: architecture and code design

26 Dec 2026 · @Someone

## Scope and system overview

The server owns the game. The phone shows the state and sends actions. This stops cheating and keeps all players in step.

- Each player uses one phone. Players are in the same room.
- The first release has one online game: Name Place Animal Thing.
- Prompt card games run on one phone with no server.
- Stack: Flutter, Serverpod 4, Postgres, bloc, `wobbo: ^0.4.0`.

![Diagram: Phones send actions, the server sends each player a view (system overview)](images/chart-1b7ea7df5ba20911.png)

+ Flutter app · Widgets and blocs · Room repository
+ Serverpod server (highlighted) · Room endpoint and service · Game engines and timers
+ Postgres
+ Flutter app → Serverpod server: actions
+ Serverpod server → Flutter app: RoomView stream
+ Serverpod server ↔ Postgres

## Folder structure

`serverpod create gwarere` makes three packages. Group code by feature, not by file type.

```text
gwarere/
  gwarere_server/lib/src/
    rooms/            room_endpoint.dart, room_service.dart, *.spy.yaml
    games/
      game_engine.dart
      game_registry.dart
      npat/           npat_engine.dart, npat_state.dart, *.spy.yaml
  gwarere_client/       generated, do not edit
  gwarere_flutter/lib/
    core/             client, router, theme
    ui/               game_character.dart, shared widgets
    features/
      home/           create or join
      lobby/          data/, bloc/, view/
      npat/           bloc/, view/
      prompt_cards/   offline, assets/*.json
```

The rules live in `games/`. Engines do not import `Session` or the database, so you can test them with plain `dart test`.

## Data models

Store three tables. Keep each game’s data in the round as JSON, so a new game needs no new table. Answers live in that JSON.

```yaml
# room.spy.yaml
class: Room
table: room
fields:
  code: String
  hostId: String
  status: RoomStatus
  gameId: String
  duplicatePoints: int
  version: int
indexes:
  room_code_idx:
    fields: code
    unique: true
```

```yaml
# player.spy.yaml
class: Player
table: player
fields:
  roomId: int, relation(parent=room)
  userId: String
  name: String
  score: int
indexes:
  player_room_user_idx:
    fields: roomId, userId
    unique: true
```

```yaml
# round.spy.yaml
class: Round
table: round
fields:
  roomId: int, relation(parent=room)
  number: int
  stateJson: String
  deadline: DateTime?
```

`RoomStatus` is an enum: `lobby`, `playing`, `finished`. `RoomView` is a model with no table. It holds what one player can see: players, scores, phase, seconds left, game view and `version`.

## Server design and endpoints

Endpoints stay thin. `RoomService` does the work. Every endpoint requires sign-in and checks that the caller is in the room.

| Method                                      | Who    | Result                 |
| ------------------------------------------- | ------ | ---------------------- |
| `createRoom(name, gameId, duplicatePoints)` | anyone | room id and code       |
| `joinRoom(code, name)`                      | anyone | room id                |
| `watchRoom(roomId)`                         | member | `Stream<RoomView>`     |
| `startGame(roomId)`                         | host   | starts round 1         |
| `act(roomId, action)`                       | member | changes the game state |
| `nextRound(roomId)`                         | host   | new round              |
| `leaveRoom(roomId)`                         | member | removes the player     |

Each change follows the same path: open a transaction, lock the room row, run the engine, save, add 1 to `version`, commit, then post a `RoomChanged` message. The lock stops two submits from overwriting each other.

Each watcher builds its own view. No player receives another player’s secret.

```dart
Stream<RoomView> watchRoom(Session session, int roomId) async* {
  final userId = session.authenticated!.userIdentifier;
  await _rooms.requireMember(session, roomId, userId);

  final changes = session.messages.createStream<RoomChanged>('room_$roomId');
  yield await _rooms.viewFor(session, roomId, userId);

  await for (final _ in changes) {
    yield await _rooms.viewFor(session, roomId, userId);
  }
}
```

For timers, save `deadline` in the round and schedule a Serverpod future call. When it runs, check the round number and phase first, so an old timer does nothing. One server is enough at first. More servers need Redis to share messages.

## Game engine interface

An engine is a set of pure functions: state in, new state out. To add an online game, write one engine and one screen, then register both.

```dart
abstract interface class GameEngine<S> {
  String get id;
  int get minPlayers;

  S start(GameContext context);
  S apply(S state, int playerId, PlayerAction action);
  S onTimeout(S state);
  GameView viewFor(S state, int playerId);

  Map<String, dynamic> encode(S state);
  S decode(Map<String, dynamic> json);
}
```

`GameContext` holds the player ids, settings, time and a `Random`. Tests pass fixed values.

`PlayerAction` and `GameView` are sealed Serverpod models (`sealed: true`), so a Dart `switch` must handle every case.

| Game                    | Phases                     | Actions                                       |
| ----------------------- | -------------------------- | --------------------------------------------- |
| Name Place Animal Thing | answering, review, results | `SubmitAnswers`, `VoteAnswer`, `FinishReview` |

NPAT rules:

- The server picks a letter that the room has not used.
- An answer must start with that letter. Trim spaces and ignore case.
- In review, players vote out doubtful answers. A majority removes the answer.
- A unique answer scores 10. A shared answer scores `duplicatePoints` (5, 0 or -5). A blank or rejected answer scores 0.
- `viewFor` hides other players’ answers until review.

## Flutter app and bloc design

Data flows one way. Widget → bloc → repository → Serverpod client. The stream brings the new state back.

| Bloc           | Job                            |
| -------------- | ------------------------------ |
| `SessionCubit` | sign-in and player name        |
| `RoomBloc`     | create, join, watch, reconnect |
| `NpatBloc`     | answer draft, submit, votes    |
| `PromptCubit`  | offline cards                  |

`RoomBloc` is the only owner of server state. Game blocs hold only local input and send actions.

```dart
sealed class RoomState {}
final class RoomConnecting extends RoomState {}
final class RoomLive extends RoomState { RoomLive(this.view); final RoomView view; }
final class RoomReconnecting extends RoomState { RoomReconnecting(this.last); final RoomView? last; }

// Register with transformer: restartable() from bloc_concurrency.
Future<void> _onWatch(RoomWatched event, Emitter<RoomState> emit) async {
  RoomView? last;
  var delay = 1;
  while (!emit.isDone) {
    await emit.onEach<RoomView>(
      _repository.watch(event.roomId),
      onData: (view) {
        last = view;
        delay = 1;
        emit(RoomLive(view));
      },
      onError: (_, __) {},
    );
    if (emit.isDone) return;
    emit(RoomReconnecting(last));
    await Future<void>.delayed(Duration(seconds: delay));
    delay = delay < 16 ? delay * 2 : 16;
  }
}
```

The server sends seconds left, not only a time of day. The phone counts down from that value, so a wrong phone clock does no harm.

Put `wobbo` behind one widget. Screens use `GameCharacter(mood: Mood.happy)` and do not import `wobbo`. Its API is not checked yet, so write the widget body after you read the package docs.

## Reconnect, security, tests, build order

A reconnect needs no special code on the server: the first item in the stream is the current view. Sign-in is anonymous, so the app must keep the session on the phone.

Security rules:

- Take the user from the session, never from a parameter.
- Check host and member rights in the service.
- Limit name and answer length. Limit join attempts, so nobody can guess room codes.

Tests:

- Unit tests for each engine, mainly scoring and timeouts.
- Serverpod integration tests for join, act and watch, with two users.
- `bloc_test` for `RoomBloc`, with a fake repository that drops the stream.

Build in this order:

1. Create the project, anonymous sign-in and the three models.
2. Room endpoints and the lobby.
3. NPAT engine with unit tests.
4. NPAT screens and timer.
5. Reconnect tests on real phones.
6. Prompt cards.

[Serverpod 4](https://serverpod.dev/blog/serverpod-4) labels offline sync experimental, so this design does not use it. Check the code samples against the current Serverpod docs when you write them. They are not compiled.
