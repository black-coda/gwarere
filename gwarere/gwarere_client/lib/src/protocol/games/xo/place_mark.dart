/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

part of '../player_action.dart';

/// Claim one square of the nine. Only the player to move may place a
/// mark, and only on a square nobody has taken yet.
abstract class PlaceMark extends _iv35mfmj.PlayerAction
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PlaceMark._({required this.cell});

  factory PlaceMark({required int cell}) = _PlaceMarkImpl;

  factory PlaceMark.fromJson(Map<String, dynamic> jsonSerialization) {
    return PlaceMark(cell: jsonSerialization['cell'] as int);
  }

  int cell;

  /// Returns a shallow copy of this [PlaceMark]
  /// with some or all fields replaced by the given arguments.
  @override
  @_isc.useResult
  PlaceMark copyWith({int? cell});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PlaceMark',
      'cell': cell,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PlaceMark',
      'cell': cell,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _PlaceMarkImpl extends PlaceMark {
  _PlaceMarkImpl({required int cell}) : super._(cell: cell);

  /// Returns a shallow copy of this [PlaceMark]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PlaceMark copyWith({int? cell}) {
    return PlaceMark(cell: cell ?? this.cell);
  }
}
