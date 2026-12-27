/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:gwarere_client/src/protocol/protocol.dart' as _i7ldh2n2;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import '../games/game_view.dart' as _ij6d5zke;
import '../rooms/player_view.dart' as _ijliol5t;
import '../rooms/room_status.dart' as _ifmzf66o;

/// One player's view of a room and its current round. Built per watcher, so
/// no player receives another player's secret.
abstract class RoomView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RoomView._({
    required this.roomId,
    required this.code,
    required this.status,
    required this.hostId,
    required this.gameId,
    required this.duplicatePoints,
    required this.players,
    this.phase,
    this.roundNumber,
    this.secondsLeft,
    this.gameView,
    required this.version,
  });

  factory RoomView({
    required int roomId,
    required String code,
    required _ifmzf66o.RoomStatus status,
    required String hostId,
    required String gameId,
    required int duplicatePoints,
    required List<_ijliol5t.PlayerView> players,
    String? phase,
    int? roundNumber,
    int? secondsLeft,
    _ij6d5zke.GameView? gameView,
    required int version,
  }) = _RoomViewImpl;

  factory RoomView.fromJson(Map<String, dynamic> jsonSerialization) {
    return RoomView(
      roomId: jsonSerialization['roomId'] as int,
      code: jsonSerialization['code'] as String,
      status: _ifmzf66o.RoomStatus.fromJson(
        (jsonSerialization['status'] as String),
      ),
      hostId: jsonSerialization['hostId'] as String,
      gameId: jsonSerialization['gameId'] as String,
      duplicatePoints: jsonSerialization['duplicatePoints'] as int,
      players: _i7ldh2n2.Protocol().deserialize<List<_ijliol5t.PlayerView>>(
        jsonSerialization['players'],
      ),
      phase: jsonSerialization['phase'] as String?,
      roundNumber: jsonSerialization['roundNumber'] as int?,
      secondsLeft: jsonSerialization['secondsLeft'] as int?,
      gameView: jsonSerialization['gameView'] == null
          ? null
          : _i7ldh2n2.Protocol().deserialize<_ij6d5zke.GameView>(
              jsonSerialization['gameView'],
            ),
      version: jsonSerialization['version'] as int,
    );
  }

  int roomId;

  String code;

  _ifmzf66o.RoomStatus status;

  String hostId;

  String gameId;

  int duplicatePoints;

  List<_ijliol5t.PlayerView> players;

  /// Engine phase, for example `answering`, `review` or `results`. Null in the
  /// lobby.
  String? phase;

  int? roundNumber;

  /// Sent by the server so a wrong phone clock does no harm.
  int? secondsLeft;

  _ij6d5zke.GameView? gameView;

  int version;

  /// Returns a shallow copy of this [RoomView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RoomView copyWith({
    int? roomId,
    String? code,
    _ifmzf66o.RoomStatus? status,
    String? hostId,
    String? gameId,
    int? duplicatePoints,
    List<_ijliol5t.PlayerView>? players,
    String? phase,
    int? roundNumber,
    int? secondsLeft,
    _ij6d5zke.GameView? gameView,
    int? version,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RoomView',
      'roomId': roomId,
      'code': code,
      'status': status.toJson(),
      'hostId': hostId,
      'gameId': gameId,
      'duplicatePoints': duplicatePoints,
      'players': players.toJson(valueToJson: (v) => v.toJson()),
      if (phase != null) 'phase': phase,
      if (roundNumber != null) 'roundNumber': roundNumber,
      if (secondsLeft != null) 'secondsLeft': secondsLeft,
      if (gameView != null) 'gameView': gameView?.toJson(),
      'version': version,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RoomView',
      'roomId': roomId,
      'code': code,
      'status': status.toJson(),
      'hostId': hostId,
      'gameId': gameId,
      'duplicatePoints': duplicatePoints,
      'players': players.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (phase != null) 'phase': phase,
      if (roundNumber != null) 'roundNumber': roundNumber,
      if (secondsLeft != null) 'secondsLeft': secondsLeft,
      if (gameView != null) 'gameView': gameView?.toJsonForProtocol(),
      'version': version,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _RoomViewImpl extends RoomView {
  _RoomViewImpl({
    required int roomId,
    required String code,
    required _ifmzf66o.RoomStatus status,
    required String hostId,
    required String gameId,
    required int duplicatePoints,
    required List<_ijliol5t.PlayerView> players,
    String? phase,
    int? roundNumber,
    int? secondsLeft,
    _ij6d5zke.GameView? gameView,
    required int version,
  }) : super._(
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
         gameView: gameView,
         version: version,
       );

  /// Returns a shallow copy of this [RoomView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RoomView copyWith({
    int? roomId,
    String? code,
    _ifmzf66o.RoomStatus? status,
    String? hostId,
    String? gameId,
    int? duplicatePoints,
    List<_ijliol5t.PlayerView>? players,
    Object? phase = _Undefined,
    Object? roundNumber = _Undefined,
    Object? secondsLeft = _Undefined,
    Object? gameView = _Undefined,
    int? version,
  }) {
    return RoomView(
      roomId: roomId ?? this.roomId,
      code: code ?? this.code,
      status: status ?? this.status,
      hostId: hostId ?? this.hostId,
      gameId: gameId ?? this.gameId,
      duplicatePoints: duplicatePoints ?? this.duplicatePoints,
      players: players ?? this.players.map((e0) => e0.copyWith()).toList(),
      phase: phase is String? ? phase : this.phase,
      roundNumber: roundNumber is int? ? roundNumber : this.roundNumber,
      secondsLeft: secondsLeft is int? ? secondsLeft : this.secondsLeft,
      gameView: gameView is _ij6d5zke.GameView?
          ? gameView
          : this.gameView?.copyWith(),
      version: version ?? this.version,
    );
  }
}
