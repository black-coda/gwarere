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

/// End grading and score the round. Only the master may finish.
abstract class FinishGrading extends _iv35mfmj.PlayerAction
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FinishGrading._();

  factory FinishGrading() = _FinishGradingImpl;

  factory FinishGrading.fromJson(Map<String, dynamic> jsonSerialization) {
    return FinishGrading();
  }

  /// Returns a shallow copy of this [FinishGrading]
  /// with some or all fields replaced by the given arguments.
  @override
  @_isc.useResult
  FinishGrading copyWith();
  @override
  Map<String, dynamic> toJson() {
    return {'__className__': 'FinishGrading'};
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {'__className__': 'FinishGrading'};
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _FinishGradingImpl extends FinishGrading {
  _FinishGradingImpl() : super._();

  /// Returns a shallow copy of this [FinishGrading]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FinishGrading copyWith() {
    return FinishGrading();
  }
}
