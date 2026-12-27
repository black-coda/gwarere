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

/// Internal wake-up posted on the room channel after each change. Watchers
/// reload their own view when they receive it.
abstract class RoomChanged
    implements _is.SerializableModel, _is.ProtocolSerialization {
  RoomChanged._({required this.version});

  factory RoomChanged({required int version}) = _RoomChangedImpl;

  factory RoomChanged.fromJson(Map<String, dynamic> jsonSerialization) {
    return RoomChanged(version: jsonSerialization['version'] as int);
  }

  int version;

  /// Returns a shallow copy of this [RoomChanged]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  RoomChanged copyWith({int? version});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RoomChanged',
      'version': version,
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

class _RoomChangedImpl extends RoomChanged {
  _RoomChangedImpl({required int version}) : super._(version: version);

  /// Returns a shallow copy of this [RoomChanged]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  RoomChanged copyWith({int? version}) {
    return RoomChanged(version: version ?? this.version);
  }
}
