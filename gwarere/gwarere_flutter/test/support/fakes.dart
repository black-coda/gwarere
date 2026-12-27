import 'dart:async';

import 'package:gwarere/features/lobby/data/lobby_tour_store.dart';
import 'package:gwarere/features/lobby/data/room_repository.dart';
import 'package:gwarere/features/onboarding/onboarding_store.dart';
import 'package:gwarere/features/session/player_character_store.dart';
import 'package:gwarere/features/session/player_name_store.dart';
import 'package:gwarere/features/session/session_repository.dart';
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
  });

  final String name;
  final String gameId;
  final int duplicatePoints;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateCall &&
          other.name == name &&
          other.gameId == gameId &&
          other.duplicatePoints == duplicatePoints;

  @override
  int get hashCode => Object.hash(name, gameId, duplicatePoints);
}

class JoinCall {
  const JoinCall({required this.code, required this.name});

  final String code;
  final String name;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is JoinCall && other.code == code && other.name == name;

  @override
  int get hashCode => Object.hash(code, name);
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
    this.createGate,
    this.joinGate,
    this.leaveGate,
  }) : _watchStreams = [...watchStreams];

  CreatedRoom? createdRoom;
  int joinedRoomId;
  final List<Stream<RoomView>> _watchStreams;
  Object? createError;
  Object? joinError;
  Object? leaveError;

  /// When set, the matching call waits for this future before answering.
  Completer<void>? createGate;
  Completer<void>? joinGate;
  Completer<void>? leaveGate;

  final List<CreateCall> createCalls = [];
  final List<JoinCall> joinCalls = [];
  final List<int> watchCalls = [];
  final List<int> leaveCalls = [];
  int watchCount = 0;

  @override
  Future<CreatedRoom> createRoom({
    required String name,
    required String gameId,
    required int duplicatePoints,
  }) async {
    createCalls.add(
      CreateCall(name: name, gameId: gameId, duplicatePoints: duplicatePoints),
    );
    final gate = createGate;
    if (gate != null) await gate.future;
    final error = createError;
    if (error != null) throw error;
    return createdRoom ?? CreatedRoom(roomId: 7, code: 'ABCD');
  }

  @override
  Future<int> joinRoom({required String code, required String name}) async {
    joinCalls.add(JoinCall(code: code, name: name));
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
}

PlayerView player({
  required String userId,
  required String name,
  int score = 0,
  bool isHost = false,
}) => PlayerView(
  userId: userId,
  name: name,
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
