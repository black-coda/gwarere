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

/// A signed-in user who has joined a room.
abstract class Player
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  Player._({
    this.id,
    required this.roomId,
    required this.userId,
    required this.name,
    String? character,
    required this.score,
  }) : character = character ?? 'ada';

  factory Player({
    int? id,
    required int roomId,
    required String userId,
    required String name,
    String? character,
    required int score,
  }) = _PlayerImpl;

  factory Player.fromJson(Map<String, dynamic> jsonSerialization) {
    return Player(
      id: jsonSerialization['id'] as int?,
      roomId: jsonSerialization['roomId'] as int,
      userId: jsonSerialization['userId'] as String,
      name: jsonSerialization['name'] as String,
      character: jsonSerialization['character'] as String?,
      score: jsonSerialization['score'] as int,
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  int roomId;

  String userId;

  String name;

  String character;

  int score;

  /// Returns a shallow copy of this [Player]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  Player copyWith({
    int? id,
    int? roomId,
    String? userId,
    String? name,
    String? character,
    int? score,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Player',
      if (id != null) 'id': id,
      'roomId': roomId,
      'userId': userId,
      'name': name,
      'character': character,
      'score': score,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Player',
      if (id != null) 'id': id,
      'roomId': roomId,
      'userId': userId,
      'name': name,
      'character': character,
      'score': score,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _PlayerImpl extends Player {
  _PlayerImpl({
    int? id,
    required int roomId,
    required String userId,
    required String name,
    String? character,
    required int score,
  }) : super._(
         id: id,
         roomId: roomId,
         userId: userId,
         name: name,
         character: character,
         score: score,
       );

  /// Returns a shallow copy of this [Player]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  Player copyWith({
    Object? id = _Undefined,
    int? roomId,
    String? userId,
    String? name,
    String? character,
    int? score,
  }) {
    return Player(
      id: id is int? ? id : this.id,
      roomId: roomId ?? this.roomId,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      character: character ?? this.character,
      score: score ?? this.score,
    );
  }
}
