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
import 'package:serverpod/serverpod.dart' as _is;

/// Tells the server to close a round phase when its timer runs out. Stale
/// deadlines (wrong round or phase) are ignored.
abstract class RoundDeadline
    implements _is.SerializableModel, _is.ProtocolSerialization {
  RoundDeadline._({
    required this.roomId,
    required this.roundNumber,
    required this.phase,
  });

  factory RoundDeadline({
    required int roomId,
    required int roundNumber,
    required String phase,
  }) = _RoundDeadlineImpl;

  factory RoundDeadline.fromJson(Map<String, dynamic> jsonSerialization) {
    return RoundDeadline(
      roomId: jsonSerialization['roomId'] as int,
      roundNumber: jsonSerialization['roundNumber'] as int,
      phase: jsonSerialization['phase'] as String,
    );
  }

  int roomId;

  int roundNumber;

  /// Engine phase the timer was set for.
  String phase;

  /// Returns a shallow copy of this [RoundDeadline]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  RoundDeadline copyWith({
    int? roomId,
    int? roundNumber,
    String? phase,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RoundDeadline',
      'roomId': roomId,
      'roundNumber': roundNumber,
      'phase': phase,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _RoundDeadlineImpl extends RoundDeadline {
  _RoundDeadlineImpl({
    required int roomId,
    required int roundNumber,
    required String phase,
  }) : super._(
         roomId: roomId,
         roundNumber: roundNumber,
         phase: phase,
       );

  /// Returns a shallow copy of this [RoundDeadline]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  RoundDeadline copyWith({
    int? roomId,
    int? roundNumber,
    String? phase,
  }) {
    return RoundDeadline(
      roomId: roomId ?? this.roomId,
      roundNumber: roundNumber ?? this.roundNumber,
      phase: phase ?? this.phase,
    );
  }
}
