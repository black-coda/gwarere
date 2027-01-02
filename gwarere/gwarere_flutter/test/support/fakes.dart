import 'dart:async';

import 'package:gwarere/core/game_audio.dart';
import 'package:gwarere/features/lobby/data/lobby_tour_store.dart';
import 'package:gwarere/features/lobby/data/room_repository.dart';
import 'package:gwarere/features/onboarding/onboarding_store.dart';
import 'package:gwarere/features/session/player_character_store.dart';
import 'package:gwarere/features/session/player_name_store.dart';
import 'package:gwarere/features/session/session_repository.dart';
import 'package:gwarere/ui/game_character.dart';
import 'package:gwarere_client/gwarere_client.dart';

class FakeSessionRepository implements SessionRepository {
  FakeSessionRepository({
    this.storedUserId,
    this.signInError,
    this.newUserId = 'new-user',
  });

  String? storedUserId;
  Object? signInError;
  String newUserId;
  int restoreCalls = 0;
  int signInCalls = 0;

  @override
  Future<String?> restore() async {
    restoreCalls++;
    return storedUserId;
  }

  @override
  Future<String> signInAnonymously() async {
    signInCalls++;
    final error = signInError;
    if (error != null) {
      signInError = null;
      throw error;
    }
    return newUserId;
  }
}

class InMemoryPlayerNameStore implements PlayerNameStore {
  InMemoryPlayerNameStore([Map<String, String>? names]) : names = {...?names};

  final Map<String, String> names;
  Object? readError;
  Object? writeError;
  int writeCalls = 0;

  @override
  Future<String?> read(String userId) async {
    final error = readError;
    if (error != null) throw error;
    return names[userId];
  }

  @override
  Future<void> write(String userId, String name) async {
    writeCalls++;
    final error = writeError;
    if (error != null) throw error;
    names[userId] = name;
  }
}

class InMemoryPlayerCharacterStore implements PlayerCharacterStore {
  InMemoryPlayerCharacterStore([Map<String, String>? characters])
    : characters = {...?characters};

  final Map<String, String> characters;
  Object? readError;
  Object? writeError;
  int writeCalls = 0;

  @override
  Future<String?> read(String userId) async {
    final error = readError;
    if (error != null) throw error;
    return characters[userId];
  }

  @override
  Future<void> write(String userId, String character) async {
    writeCalls++;
    final error = writeError;
    if (error != null) throw error;
    characters[userId] = character;
  }
}

class InMemoryOnboardingStore implements OnboardingStore {
  InMemoryOnboardingStore([Map<String, OnboardingProgress>? progress])
    : progress = {...?progress};

  final Map<String, OnboardingProgress> progress;
  Object? readError;
  Object? writeError;
  int writeCalls = 0;

  @override
  Future<OnboardingProgress> read(String userId) async {
    final error = readError;
    if (error != null) throw error;
    return progress[userId] ?? const OnboardingProgress();
  }

  @override
  Future<void> write(String userId, OnboardingProgress value) async {
    writeCalls++;
    final error = writeError;
    if (error != null) throw error;
    progress[userId] = value;
  }
}

class InMemoryLobbyTourStore implements LobbyTourStore {
  /// By default the tour counts as seen, so flows that are not about the tour
  /// do not have to walk through it. Pass [seenByDefault] false to show it.
  InMemoryLobbyTourStore({this.seenByDefault = true, Set<String>? seen})
    : _seen = {...?seen};

  final bool seenByDefault;
  final Set<String> _seen;
  int markSeenCalls = 0;

  @override
  Future<bool> seen(String userId) async =>
      seenByDefault || _seen.contains(userId);

  @override
  Future<void> markSeen(String userId) async {
    markSeenCalls++;
    _seen.add(userId);
  }
}

class CreateCall {
  const CreateCall({
    required this.name,
    required this.gameId,
    required this.duplicatePoints,
    required this.character,
  });

  final String name;
  final String gameId;
  final int duplicatePoints;
  final String character;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateCall &&
          other.name == name &&
          other.gameId == gameId &&
          other.duplicatePoints == duplicatePoints &&
          other.character == character;

  @override
  int get hashCode => Object.hash(name, gameId, duplicatePoints, character);
}

class JoinCall {
  const JoinCall({
    required this.code,
    required this.name,
    required this.character,
  });

  final String code;
  final String name;
  final String character;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is JoinCall &&
          other.code == code &&
          other.name == name &&
          other.character == character;

  @override
  int get hashCode => Object.hash(code, name, character);
}

class ActionCall {
  const ActionCall(this.roomId, this.action);

  final int roomId;
  final PlayerAction action;

  @override
  String toString() => 'ActionCall($roomId, $action)';
}

/// In-memory room server for bloc and widget tests.
///
/// Each `watchRoom` call takes the next stream from [watchStreams]. When the
/// list is empty it returns a stream that stays open and never emits.
class FakeRoomRepository implements RoomRepository {
  FakeRoomRepository({
    this.createdRoom,
    this.joinedRoomId = 7,
    List<Stream<RoomView>> watchStreams = const [],
    this.createError,
    this.joinError,
    this.leaveError,
    this.startGameError,
    this.actError,
    this.nextRoundError,
    this.endGameError,
    this.createGate,
    this.joinGate,
    this.leaveGate,
    this.startGameGate,
    this.actGate,
    this.nextRoundGate,
    this.endGameGate,
  }) : _watchStreams = [...watchStreams];

  CreatedRoom? createdRoom;
  int joinedRoomId;
  final List<Stream<RoomView>> _watchStreams;
  Object? createError;
  Object? joinError;
  Object? leaveError;
  Object? startGameError;
  Object? actError;
  Object? nextRoundError;
  Object? endGameError;

  /// When set, the matching call waits for this future before answering.
  Completer<void>? createGate;
  Completer<void>? joinGate;
  Completer<void>? leaveGate;
  Completer<void>? startGameGate;
  Completer<void>? actGate;
  Completer<void>? nextRoundGate;
  Completer<void>? endGameGate;

  final List<CreateCall> createCalls = [];
  final List<JoinCall> joinCalls = [];
  final List<int> watchCalls = [];
  final List<int> leaveCalls = [];
  final List<int> startGameCalls = [];
  final List<ActionCall> actionCalls = [];
  final List<int> nextRoundCalls = [];
  final List<int> endGameCalls = [];
  int watchCount = 0;

  @override
  Future<CreatedRoom> createRoom({
    required String name,
    required String gameId,
    required int duplicatePoints,
    required String character,
  }) async {
    createCalls.add(
      CreateCall(
        name: name,
        gameId: gameId,
        duplicatePoints: duplicatePoints,
        character: character,
      ),
    );
    final gate = createGate;
    if (gate != null) await gate.future;
    final error = createError;
    if (error != null) throw error;
    return createdRoom ?? CreatedRoom(roomId: 7, code: 'ABCD');
  }

  @override
  Future<int> joinRoom({
    required String code,
    required String name,
    required String character,
  }) async {
    joinCalls.add(JoinCall(code: code, name: name, character: character));
    final gate = joinGate;
    if (gate != null) await gate.future;
    final error = joinError;
    if (error != null) throw error;
    return joinedRoomId;
  }

  @override
  Stream<RoomView> watchRoom(int roomId) {
    watchCalls.add(roomId);
    final index = watchCount++;
    if (index < _watchStreams.length) return _watchStreams[index];
    return StreamController<RoomView>().stream;
  }

  @override
  Future<void> leaveRoom(int roomId) async {
    leaveCalls.add(roomId);
    final gate = leaveGate;
    if (gate != null) await gate.future;
    final error = leaveError;
    if (error != null) throw error;
  }

  @override
  Future<void> startGame(int roomId) async {
    startGameCalls.add(roomId);
    final gate = startGameGate;
    if (gate != null) await gate.future;
    final error = startGameError;
    if (error != null) throw error;
  }

  @override
  Future<void> act(int roomId, PlayerAction action) async {
    actionCalls.add(ActionCall(roomId, action));
    final gate = actGate;
    if (gate != null) await gate.future;
    final error = actError;
    if (error != null) throw error;
  }

  @override
  Future<void> nextRound(int roomId) async {
    nextRoundCalls.add(roomId);
    final gate = nextRoundGate;
    if (gate != null) await gate.future;
    final error = nextRoundError;
    if (error != null) throw error;
  }

  @override
  Future<void> endGame(int roomId) async {
    endGameCalls.add(roomId);
    final gate = endGameGate;
    if (gate != null) await gate.future;
    final error = endGameError;
    if (error != null) throw error;
  }
}

PlayerView player({
  required String userId,
  required String name,
  String? character,
  int score = 0,
  bool isHost = false,
}) => PlayerView(
  userId: userId,
  name: name,
  character: character ?? defaultCharacterFor(userId),
  score: score,
  isHost: isHost,
);

RoomView roomView({
  int roomId = 7,
  String code = 'ABCD',
  RoomStatus status = RoomStatus.lobby,
  String hostId = 'host-1',
  String gameId = 'npat',
  int duplicatePoints = 5,
  required List<PlayerView> players,
  String? phase,
  int? roundNumber,
  int? secondsLeft,
  int version = 0,
}) => RoomView(
  roomId: roomId,
  code: code,
  status: status,
  hostId: hostId,
  gameId: gameId,
  duplicatePoints: duplicatePoints,
  players: players,
  phase: phase,
  roundNumber: roundNumber,
  secondsLeft: secondsLeft,
  version: version,
);

/// Polls until [condition] is true or a short deadline passes.
Future<void> pumpUntil(
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 2),
}) async {
  final end = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(end)) {
      throw TimeoutException('Condition was not met in time.');
    }
    await Future<void>.delayed(const Duration(milliseconds: 1));
  }
}

NpatAnswerView npatAnswer({
  required String authorId,
  required NpatCategory category,
  required String text,
  NpatAnswerStatus status = NpatAnswerStatus.pending,
  int rejectVotes = 0,
  bool yourVote = false,
  int? points,
}) => NpatAnswerView(
  authorId: authorId,
  category: category,
  text: text,
  status: status,
  rejectVotes: rejectVotes,
  yourVote: yourVote,
  points: points,
);

NpatView npatView({
  int roundNumber = 1,
  int totalRounds = 5,
  String letter = 'A',
  NpatPhase phase = NpatPhase.answering,
  List<NpatAnswerView> answers = const [],
  List<String> donePlayerIds = const [],
  NpatAnswers? ownAnswers,
  Map<String, int> roundPoints = const {},
  int votesToReject = 2,
}) => NpatView(
  roundNumber: roundNumber,
  totalRounds: totalRounds,
  letter: letter,
  phase: phase,
  answers: answers,
  donePlayerIds: donePlayerIds,
  ownAnswers: ownAnswers,
  roundPoints: roundPoints,
  votesToReject: votesToReject,
);

RoomView npatRoomView({
  int roomId = 7,
  String code = 'ABCD',
  RoomStatus status = RoomStatus.playing,
  String hostId = 'user-1',
  String gameId = 'npat',
  int duplicatePoints = 5,
  required List<PlayerView> players,
  required NpatView view,
  int? secondsLeft,
  int version = 0,
}) {
  final phase = view.phase;
  return RoomView(
    roomId: roomId,
    code: code,
    status: status,
    hostId: hostId,
    gameId: gameId,
    duplicatePoints: duplicatePoints,
    players: players,
    phase: phase.name,
    roundNumber: view.roundNumber,
    secondsLeft:
        secondsLeft ??
        switch (phase) {
          NpatPhase.answering => 90,
          NpatPhase.review => 60,
          NpatPhase.results => null,
        },
    gameView: view,
    version: version,
  );
}

OgAnswerView ogAnswer({
  required String authorId,
  required NpatCategory category,
  required String text,
  OgGrade grade = OgGrade.ungraded,
  NpatAnswerStatus status = NpatAnswerStatus.pending,
  int? points,
}) => OgAnswerView(
  authorId: authorId,
  category: category,
  text: text,
  grade: grade,
  status: status,
  points: points,
);

OgView ogView({
  int roundNumber = 1,
  int totalRounds = 26,
  String? letter = 'A',
  OgPhase phase = OgPhase.answering,
  String masterId = 'user-1',
  List<String> usedLetters = const [],
  List<OgAnswerView> answers = const [],
  List<String> donePlayerIds = const [],
  NpatAnswers? ownAnswers,
  Map<String, int> roundPoints = const {},
}) => OgView(
  roundNumber: roundNumber,
  totalRounds: totalRounds,
  letter: letter,
  phase: phase,
  masterId: masterId,
  usedLetters: usedLetters,
  answers: answers,
  donePlayerIds: donePlayerIds,
  ownAnswers: ownAnswers,
  roundPoints: roundPoints,
);

RoomView ogRoomView({
  int roomId = 7,
  String code = 'ABCD',
  RoomStatus status = RoomStatus.playing,
  String hostId = 'user-1',
  String gameId = 'og',
  int duplicatePoints = 5,
  required List<PlayerView> players,
  required OgView view,
  int version = 0,
}) => RoomView(
  roomId: roomId,
  code: code,
  status: status,
  hostId: hostId,
  gameId: gameId,
  duplicatePoints: duplicatePoints,
  players: players,
  phase: view.phase.name,
  roundNumber: view.roundNumber,
  secondsLeft: null,
  gameView: view,
  version: version,
);

XoView xoView({
  int roundNumber = 1,
  int totalRounds = 5,
  XoPhase phase = XoPhase.playing,
  List<int> board = const [0, 0, 0, 0, 0, 0, 0, 0, 0],
  String xId = 'user-1',
  String? toMoveId = 'user-1',
  String? winnerId,
  Map<String, int> roundPoints = const {},
}) => XoView(
  roundNumber: roundNumber,
  totalRounds: totalRounds,
  phase: phase,
  board: board,
  xId: xId,
  toMoveId: toMoveId,
  winnerId: winnerId,
  roundPoints: roundPoints,
);

RoomView xoRoomView({
  int roomId = 7,
  String code = 'ABCD',
  RoomStatus status = RoomStatus.playing,
  String hostId = 'user-1',
  String gameId = 'xo',
  int duplicatePoints = 5,
  required List<PlayerView> players,
  required XoView view,
  int? secondsLeft,
  int version = 0,
}) => RoomView(
  roomId: roomId,
  code: code,
  status: status,
  hostId: hostId,
  gameId: gameId,
  duplicatePoints: duplicatePoints,
  players: players,
  phase: view.phase.name,
  roundNumber: view.roundNumber,
  secondsLeft:
      secondsLeft ??
      switch (view.phase) {
        XoPhase.playing => 30,
        XoPhase.results => null,
      },
  gameView: view,
  version: version,
);

/// Records audio calls instead of touching platform channels.
class FakeGameAudioBackend implements GameAudioBackend {
  final List<String> calls = [];
  bool muted = false;
  bool disposed = false;

  @override
  Future<void> playLoop(String track) async {
    calls.add('loop:$track');
  }

  @override
  Future<void> playOnce(String track) async {
    calls.add('once:$track');
  }

  @override
  Future<void> stopLoop() async {
    calls.add('stopLoop');
  }

  @override
  Future<void> stopOneShot() async {
    calls.add('stopOneShot');
  }

  @override
  Future<void> setMuted(bool value) async {
    muted = value;
    calls.add('muted:$value');
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }

  List<String> get played =>
      calls.where((call) => call.contains(':audio/')).toList();
}
