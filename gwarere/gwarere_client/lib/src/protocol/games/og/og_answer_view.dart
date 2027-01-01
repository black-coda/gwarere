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
import '../../games/og/og_grade.dart' as _ilrn9jxz;

/// One answer on the grading or results board, as any player sees it:
/// grading is live for the whole room so everyone can argue as the
/// master decides.
abstract class OgAnswerView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  OgAnswerView._({
    required this.authorId,
    required this.category,
    required this.text,
    required this.grade,
    required this.status,
    this.points,
  });

  factory OgAnswerView({
    required String authorId,
    required _iypwqte4.NpatCategory category,
    required String text,
    required _ilrn9jxz.OgGrade grade,
    required _iq66ub6p.NpatAnswerStatus status,
    int? points,
  }) = _OgAnswerViewImpl;

  factory OgAnswerView.fromJson(Map<String, dynamic> jsonSerialization) {
    return OgAnswerView(
      authorId: jsonSerialization['authorId'] as String,
      category: _iypwqte4.NpatCategory.fromJson(
        (jsonSerialization['category'] as String),
      ),
      text: jsonSerialization['text'] as String,
      grade: _ilrn9jxz.OgGrade.fromJson((jsonSerialization['grade'] as String)),
      status: _iq66ub6p.NpatAnswerStatus.fromJson(
        (jsonSerialization['status'] as String),
      ),
      points: jsonSerialization['points'] as int?,
    );
  }

  /// User id of the player who wrote it.
  String authorId;

  _iypwqte4.NpatCategory category;

  /// The cleaned answer as typed; empty when left blank.
  String text;

  /// What the master has decided so far; `ungraded` until they grade it.
  _ilrn9jxz.OgGrade grade;

  /// Where it stands once the round is scored.
  _iq66ub6p.NpatAnswerStatus status;

  /// Points it earned; null until the round is scored.
  int? points;

  /// Returns a shallow copy of this [OgAnswerView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  OgAnswerView copyWith({
    String? authorId,
    _iypwqte4.NpatCategory? category,
    String? text,
    _ilrn9jxz.OgGrade? grade,
    _iq66ub6p.NpatAnswerStatus? status,
    int? points,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'OgAnswerView',
      'authorId': authorId,
      'category': category.toJson(),
      'text': text,
      'grade': grade.toJson(),
      'status': status.toJson(),
      if (points != null) 'points': points,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'OgAnswerView',
      'authorId': authorId,
      'category': category.toJson(),
      'text': text,
      'grade': grade.toJson(),
      'status': status.toJson(),
      if (points != null) 'points': points,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _OgAnswerViewImpl extends OgAnswerView {
  _OgAnswerViewImpl({
    required String authorId,
    required _iypwqte4.NpatCategory category,
    required String text,
    required _ilrn9jxz.OgGrade grade,
    required _iq66ub6p.NpatAnswerStatus status,
    int? points,
  }) : super._(
         authorId: authorId,
         category: category,
         text: text,
         grade: grade,
         status: status,
         points: points,
       );

  /// Returns a shallow copy of this [OgAnswerView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  OgAnswerView copyWith({
    String? authorId,
    _iypwqte4.NpatCategory? category,
    String? text,
    _ilrn9jxz.OgGrade? grade,
    _iq66ub6p.NpatAnswerStatus? status,
    Object? points = _Undefined,
  }) {
    return OgAnswerView(
      authorId: authorId ?? this.authorId,
      category: category ?? this.category,
      text: text ?? this.text,
      grade: grade ?? this.grade,
      status: status ?? this.status,
      points: points is int? ? points : this.points,
    );
  }
}
