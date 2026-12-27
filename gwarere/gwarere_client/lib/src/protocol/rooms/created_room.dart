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

/// What a player needs to open the lobby of a room they just created.
abstract class CreatedRoom
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  CreatedRoom._({
    required this.roomId,
    required this.code,
  });

  factory CreatedRoom({
    required int roomId,
    required String code,
  }) = _CreatedRoomImpl;

  factory CreatedRoom.fromJson(Map<String, dynamic> jsonSerialization) {
    return CreatedRoom(
      roomId: jsonSerialization['roomId'] as int,
      code: jsonSerialization['code'] as String,
    );
  }

  int roomId;

  String code;

  /// Returns a shallow copy of this [CreatedRoom]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  CreatedRoom copyWith({
    int? roomId,
    String? code,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CreatedRoom',
      'roomId': roomId,
      'code': code,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CreatedRoom',
      'roomId': roomId,
      'code': code,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _CreatedRoomImpl extends CreatedRoom {
  _CreatedRoomImpl({
    required int roomId,
    required String code,
  }) : super._(
         roomId: roomId,
         code: code,
       );

  /// Returns a shallow copy of this [CreatedRoom]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  CreatedRoom copyWith({
    int? roomId,
    String? code,
  }) {
    return CreatedRoom(
      roomId: roomId ?? this.roomId,
      code: code ?? this.code,
    );
  }
}
