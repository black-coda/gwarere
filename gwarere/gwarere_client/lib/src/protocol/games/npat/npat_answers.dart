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

/// One player's four answers in a round.
abstract class NpatAnswers
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  NpatAnswers._({
    required this.name,
    required this.place,
    required this.animal,
    required this.thing,
  });

  factory NpatAnswers({
    required String name,
    required String place,
    required String animal,
    required String thing,
  }) = _NpatAnswersImpl;

  factory NpatAnswers.fromJson(Map<String, dynamic> jsonSerialization) {
    return NpatAnswers(
      name: jsonSerialization['name'] as String,
      place: jsonSerialization['place'] as String,
      animal: jsonSerialization['animal'] as String,
      thing: jsonSerialization['thing'] as String,
    );
  }

  String name;

  String place;

  String animal;

  String thing;

  /// Returns a shallow copy of this [NpatAnswers]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  NpatAnswers copyWith({
    String? name,
    String? place,
    String? animal,
    String? thing,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'NpatAnswers',
      'name': name,
      'place': place,
      'animal': animal,
      'thing': thing,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'NpatAnswers',
      'name': name,
      'place': place,
      'animal': animal,
      'thing': thing,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _NpatAnswersImpl extends NpatAnswers {
  _NpatAnswersImpl({
    required String name,
    required String place,
    required String animal,
    required String thing,
  }) : super._(
         name: name,
         place: place,
         animal: animal,
         thing: thing,
       );

  /// Returns a shallow copy of this [NpatAnswers]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  NpatAnswers copyWith({
    String? name,
    String? place,
    String? animal,
    String? thing,
  }) {
    return NpatAnswers(
      name: name ?? this.name,
      place: place ?? this.place,
      animal: animal ?? this.animal,
      thing: thing ?? this.thing,
    );
  }
}
