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
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import '../rooms/room_status.dart' as _ifmzf66o;

/// One game room. The server owns this row.
abstract class Room
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  Room._({
    this.id,
    required this.code,
    required this.hostId,
    required this.status,
    required this.gameId,
    required this.duplicatePoints,
    required this.version,
  });

  factory Room({
    int? id,
    required String code,
    required String hostId,
    required _ifmzf66o.RoomStatus status,
    required String gameId,
    required int duplicatePoints,
    required int version,
  }) = _RoomImpl;

  factory Room.fromJson(Map<String, dynamic> jsonSerialization) {
    return Room(
      id: jsonSerialization['id'] as int?,
      code: jsonSerialization['code'] as String,
      hostId: jsonSerialization['hostId'] as String,
      status: _ifmzf66o.RoomStatus.fromJson(
        (jsonSerialization['status'] as String),
      ),
      gameId: jsonSerialization['gameId'] as String,
      duplicatePoints: jsonSerialization['duplicatePoints'] as int,
      version: jsonSerialization['version'] as int,
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  /// Short code players type to join.
  String code;

  /// User id of the host.
  String hostId;

  _ifmzf66o.RoomStatus status;

  String gameId;

  int duplicatePoints;

  /// Bumped on every change, so a watcher can tell views apart.
  int version;

  /// Returns a shallow copy of this [Room]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  Room copyWith({
    int? id,
    String? code,
    String? hostId,
    _ifmzf66o.RoomStatus? status,
    String? gameId,
    int? duplicatePoints,
    int? version,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Room',
      if (id != null) 'id': id,
      'code': code,
      'hostId': hostId,
      'status': status.toJson(),
      'gameId': gameId,
      'duplicatePoints': duplicatePoints,
      'version': version,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Room',
      if (id != null) 'id': id,
      'code': code,
      'hostId': hostId,
      'status': status.toJson(),
      'gameId': gameId,
      'duplicatePoints': duplicatePoints,
      'version': version,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _RoomImpl extends Room {
  _RoomImpl({
    int? id,
    required String code,
    required String hostId,
    required _ifmzf66o.RoomStatus status,
    required String gameId,
    required int duplicatePoints,
    required int version,
  }) : super._(
         id: id,
         code: code,
         hostId: hostId,
         status: status,
         gameId: gameId,
         duplicatePoints: duplicatePoints,
         version: version,
       );

  /// Returns a shallow copy of this [Room]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  Room copyWith({
    Object? id = _Undefined,
    String? code,
    String? hostId,
    _ifmzf66o.RoomStatus? status,
    String? gameId,
    int? duplicatePoints,
    int? version,
  }) {
    return Room(
      id: id is int? ? id : this.id,
      code: code ?? this.code,
      hostId: hostId ?? this.hostId,
      status: status ?? this.status,
      gameId: gameId ?? this.gameId,
      duplicatePoints: duplicatePoints ?? this.duplicatePoints,
      version: version ?? this.version,
    );
  }
}
