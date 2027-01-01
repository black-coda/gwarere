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

/// Keep or reject one answer while grading. Only the master may grade,
/// and they may grade their own card too.
abstract class GradeAnswer extends _iv35mfmj.PlayerAction
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  GradeAnswer._({
    required this.authorId,
    required this.category,
    required this.reject,
  });

  factory GradeAnswer({
    required String authorId,
    required _iazfk3x9.NpatCategory category,
    required bool reject,
  }) = _GradeAnswerImpl;

  factory GradeAnswer.fromJson(Map<String, dynamic> jsonSerialization) {
    return GradeAnswer(
      authorId: jsonSerialization['authorId'] as String,
      category: _iazfk3x9.NpatCategory.fromJson(
        (jsonSerialization['category'] as String),
      ),
      reject: _isc.BoolJsonExtension.fromJson(jsonSerialization['reject']),
    );
  }

  String authorId;

  _iazfk3x9.NpatCategory category;

  /// True to reject the answer, false to keep it.
  bool reject;

  /// Returns a shallow copy of this [GradeAnswer]
  /// with some or all fields replaced by the given arguments.
  @override
  @_isc.useResult
  GradeAnswer copyWith({
    String? authorId,
    _iazfk3x9.NpatCategory? category,
    bool? reject,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'GradeAnswer',
      'authorId': authorId,
      'category': category.toJson(),
      'reject': reject,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'GradeAnswer',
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

class _GradeAnswerImpl extends GradeAnswer {
  _GradeAnswerImpl({
    required String authorId,
    required _iazfk3x9.NpatCategory category,
    required bool reject,
  }) : super._(
         authorId: authorId,
         category: category,
         reject: reject,
       );

  /// Returns a shallow copy of this [GradeAnswer]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  GradeAnswer copyWith({
    String? authorId,
    _iazfk3x9.NpatCategory? category,
    bool? reject,
  }) {
    return GradeAnswer(
      authorId: authorId ?? this.authorId,
      category: category ?? this.category,
      reject: reject ?? this.reject,
    );
  }
}
