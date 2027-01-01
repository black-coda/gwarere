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

/// Choose the letter for this round. Only the round's master may pick,
/// and only from the letters the game has not used yet.
abstract class PickLetter extends _iv35mfmj.PlayerAction
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PickLetter._({required this.letter});

  factory PickLetter({required String letter}) = _PickLetterImpl;

  factory PickLetter.fromJson(Map<String, dynamic> jsonSerialization) {
    return PickLetter(letter: jsonSerialization['letter'] as String);
  }

  String letter;

  /// Returns a shallow copy of this [PickLetter]
  /// with some or all fields replaced by the given arguments.
  @override
  @_isc.useResult
  PickLetter copyWith({String? letter});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PickLetter',
      'letter': letter,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PickLetter',
      'letter': letter,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _PickLetterImpl extends PickLetter {
  _PickLetterImpl({required String letter}) : super._(letter: letter);

  /// Returns a shallow copy of this [PickLetter]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PickLetter copyWith({String? letter}) {
    return PickLetter(letter: letter ?? this.letter);
  }
}
