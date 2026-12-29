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

/// Lock in (or replace) your four answers while the round is open.
abstract class SubmitAnswers extends _iv35mfmj.PlayerAction
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  SubmitAnswers._({
    required this.name,
    required this.place,
    required this.animal,
    required this.thing,
  });

  factory SubmitAnswers({
    required String name,
    required String place,
    required String animal,
    required String thing,
  }) = _SubmitAnswersImpl;

  factory SubmitAnswers.fromJson(Map<String, dynamic> jsonSerialization) {
    return SubmitAnswers(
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

  /// Returns a shallow copy of this [SubmitAnswers]
  /// with some or all fields replaced by the given arguments.
  @override
  @_isc.useResult
  SubmitAnswers copyWith({
    String? name,
    String? place,
    String? animal,
    String? thing,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'SubmitAnswers',
      'name': name,
      'place': place,
      'animal': animal,
      'thing': thing,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'SubmitAnswers',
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

class _SubmitAnswersImpl extends SubmitAnswers {
  _SubmitAnswersImpl({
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

  /// Returns a shallow copy of this [SubmitAnswers]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SubmitAnswers copyWith({
    String? name,
    String? place,
    String? animal,
    String? thing,
  }) {
    return SubmitAnswers(
      name: name ?? this.name,
      place: place ?? this.place,
      animal: animal ?? this.animal,
      thing: thing ?? this.thing,
    );
  }
}
