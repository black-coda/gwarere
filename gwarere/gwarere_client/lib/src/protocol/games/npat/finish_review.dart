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

/// Mark yourself done voting; review moves on once every player is done.
abstract class FinishReview extends _iv35mfmj.PlayerAction
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FinishReview._();

  factory FinishReview() = _FinishReviewImpl;

  factory FinishReview.fromJson(Map<String, dynamic> jsonSerialization) {
    return FinishReview();
  }

  /// Returns a shallow copy of this [FinishReview]
  /// with some or all fields replaced by the given arguments.
  @override
  @_isc.useResult
  FinishReview copyWith();
  @override
  Map<String, dynamic> toJson() {
    return {'__className__': 'FinishReview'};
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {'__className__': 'FinishReview'};
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _FinishReviewImpl extends FinishReview {
  _FinishReviewImpl() : super._();

  /// Returns a shallow copy of this [FinishReview]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FinishReview copyWith() {
    return FinishReview();
  }
}
