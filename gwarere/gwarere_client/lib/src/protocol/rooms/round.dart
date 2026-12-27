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

/// One round of a game. Game state lives in [stateJson] so a new game needs
/// no new table.
abstract class Round
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  Round._({
    this.id,
    required this.roomId,
    required this.number,
    required this.stateJson,
    this.deadline,
  });

  factory Round({
    int? id,
    required int roomId,
    required int number,
    required String stateJson,
    DateTime? deadline,
  }) = _RoundImpl;

  factory Round.fromJson(Map<String, dynamic> jsonSerialization) {
    return Round(
      id: jsonSerialization['id'] as int?,
      roomId: jsonSerialization['roomId'] as int,
      number: jsonSerialization['number'] as int,
      stateJson: jsonSerialization['stateJson'] as String,
      deadline: jsonSerialization['deadline'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['deadline']),
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  int roomId;

  int number;

  String stateJson;

  DateTime? deadline;

  /// Returns a shallow copy of this [Round]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  Round copyWith({
    int? id,
    int? roomId,
    int? number,
    String? stateJson,
    DateTime? deadline = const _isc.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Round',
      if (id != null) 'id': id,
      'roomId': roomId,
      'number': number,
      'stateJson': stateJson,
      if (deadline != null) 'deadline': deadline?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Round',
      if (id != null) 'id': id,
      'roomId': roomId,
      'number': number,
      'stateJson': stateJson,
      if (deadline != null) 'deadline': deadline?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _RoundImpl extends Round {
  _RoundImpl({
    int? id,
    required int roomId,
    required int number,
    required String stateJson,
    DateTime? deadline,
  }) : super._(
         id: id,
         roomId: roomId,
         number: number,
         stateJson: stateJson,
         deadline: deadline,
       );

  /// Returns a shallow copy of this [Round]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  Round copyWith({
    Object? id = _Undefined,
    int? roomId,
    int? number,
    String? stateJson,
    DateTime? deadline = const _isc.$UndefinedDateTime(),
  }) {
    return Round(
      id: id is int? ? id : this.id,
      roomId: roomId ?? this.roomId,
      number: number ?? this.number,
      stateJson: stateJson ?? this.stateJson,
      deadline: deadline is _isc.UndefinedSentinel ? this.deadline : deadline,
    );
  }
}
