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
import '../../games/npat/npat_answer_status.dart' as _iq66ub6p;
import '../../games/npat/npat_category.dart' as _iypwqte4;

/// One answer on the review or results board, as one player sees it.
abstract class NpatAnswerView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  NpatAnswerView._({
    required this.authorId,
    required this.category,
    required this.text,
    required this.status,
    required this.rejectVotes,
    required this.yourVote,
    this.points,
  });

  factory NpatAnswerView({
    required String authorId,
    required _iypwqte4.NpatCategory category,
    required String text,
    required _iq66ub6p.NpatAnswerStatus status,
    required int rejectVotes,
    required bool yourVote,
    int? points,
  }) = _NpatAnswerViewImpl;

  factory NpatAnswerView.fromJson(Map<String, dynamic> jsonSerialization) {
    return NpatAnswerView(
      authorId: jsonSerialization['authorId'] as String,
      category: _iypwqte4.NpatCategory.fromJson(
        (jsonSerialization['category'] as String),
      ),
      text: jsonSerialization['text'] as String,
      status: _iq66ub6p.NpatAnswerStatus.fromJson(
        (jsonSerialization['status'] as String),
      ),
      rejectVotes: jsonSerialization['rejectVotes'] as int,
      yourVote: _isc.BoolJsonExtension.fromJson(jsonSerialization['yourVote']),
      points: jsonSerialization['points'] as int?,
    );
  }

  /// User id of the player who wrote it.
  String authorId;

  _iypwqte4.NpatCategory category;

  /// The cleaned answer as typed; empty when left blank.
  String text;

  _iq66ub6p.NpatAnswerStatus status;

  /// How many other players voted to remove it.
  int rejectVotes;

  /// Whether the reader voted to remove it.
  bool yourVote;

  /// Points it earned; null until the round is scored.
  int? points;

  /// Returns a shallow copy of this [NpatAnswerView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  NpatAnswerView copyWith({
    String? authorId,
    _iypwqte4.NpatCategory? category,
    String? text,
    _iq66ub6p.NpatAnswerStatus? status,
    int? rejectVotes,
    bool? yourVote,
    int? points,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'NpatAnswerView',
      'authorId': authorId,
      'category': category.toJson(),
      'text': text,
      'status': status.toJson(),
      'rejectVotes': rejectVotes,
      'yourVote': yourVote,
      if (points != null) 'points': points,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'NpatAnswerView',
      'authorId': authorId,
      'category': category.toJson(),
      'text': text,
      'status': status.toJson(),
      'rejectVotes': rejectVotes,
      'yourVote': yourVote,
      if (points != null) 'points': points,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _NpatAnswerViewImpl extends NpatAnswerView {
  _NpatAnswerViewImpl({
    required String authorId,
    required _iypwqte4.NpatCategory category,
    required String text,
    required _iq66ub6p.NpatAnswerStatus status,
    required int rejectVotes,
    required bool yourVote,
    int? points,
  }) : super._(
         authorId: authorId,
         category: category,
         text: text,
         status: status,
         rejectVotes: rejectVotes,
         yourVote: yourVote,
         points: points,
       );

  /// Returns a shallow copy of this [NpatAnswerView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  NpatAnswerView copyWith({
    String? authorId,
    _iypwqte4.NpatCategory? category,
    String? text,
    _iq66ub6p.NpatAnswerStatus? status,
    int? rejectVotes,
    bool? yourVote,
    Object? points = _Undefined,
  }) {
    return NpatAnswerView(
      authorId: authorId ?? this.authorId,
      category: category ?? this.category,
      text: text ?? this.text,
      status: status ?? this.status,
      rejectVotes: rejectVotes ?? this.rejectVotes,
      yourVote: yourVote ?? this.yourVote,
      points: points is int? ? points : this.points,
    );
  }
}
