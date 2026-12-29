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

/// Vote to remove or keep one answer during review.
abstract class VoteAnswer extends _iv35mfmj.PlayerAction
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  VoteAnswer._({
    required this.authorId,
    required this.category,
    required this.reject,
  });

  factory VoteAnswer({
    required String authorId,
    required _iazfk3x9.NpatCategory category,
    required bool reject,
  }) = _VoteAnswerImpl;

  factory VoteAnswer.fromJson(Map<String, dynamic> jsonSerialization) {
    return VoteAnswer(
      authorId: jsonSerialization['authorId'] as String,
      category: _iazfk3x9.NpatCategory.fromJson(
        (jsonSerialization['category'] as String),
      ),
      reject: _isc.BoolJsonExtension.fromJson(jsonSerialization['reject']),
    );
  }

  String authorId;

  _iazfk3x9.NpatCategory category;

  /// True to vote the answer out, false to leave it in.
  bool reject;

  /// Returns a shallow copy of this [VoteAnswer]
  /// with some or all fields replaced by the given arguments.
  @override
  @_isc.useResult
  VoteAnswer copyWith({
    String? authorId,
    _iazfk3x9.NpatCategory? category,
    bool? reject,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'VoteAnswer',
      'authorId': authorId,
      'category': category.toJson(),
      'reject': reject,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'VoteAnswer',
      'authorId': authorId,
      'category': category.toJson(),
      'reject': reject,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _VoteAnswerImpl extends VoteAnswer {
  _VoteAnswerImpl({
    required String authorId,
    required _iazfk3x9.NpatCategory category,
    required bool reject,
  }) : super._(
         authorId: authorId,
         category: category,
         reject: reject,
       );

  /// Returns a shallow copy of this [VoteAnswer]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  VoteAnswer copyWith({
    String? authorId,
    _iazfk3x9.NpatCategory? category,
    bool? reject,
  }) {
    return VoteAnswer(
      authorId: authorId ?? this.authorId,
      category: category ?? this.category,
      reject: reject ?? this.reject,
    );
  }
}
