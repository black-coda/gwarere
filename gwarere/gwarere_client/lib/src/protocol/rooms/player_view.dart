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

/// What every member of a room may see about one player.
abstract class PlayerView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PlayerView._({
    required this.userId,
    required this.name,
    required this.character,
    required this.score,
    required this.isHost,
  });

  factory PlayerView({
    required String userId,
    required String name,
    required String character,
    required int score,
    required bool isHost,
  }) = _PlayerViewImpl;

  factory PlayerView.fromJson(Map<String, dynamic> jsonSerialization) {
    return PlayerView(
      userId: jsonSerialization['userId'] as String,
      name: jsonSerialization['name'] as String,
      character: jsonSerialization['character'] as String,
      score: jsonSerialization['score'] as int,
      isHost: _isc.BoolJsonExtension.fromJson(jsonSerialization['isHost']),
    );
  }

  String userId;

  String name;

  String character;

  int score;

  bool isHost;

  /// Returns a shallow copy of this [PlayerView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PlayerView copyWith({
    String? userId,
    String? name,
    String? character,
    int? score,
    bool? isHost,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PlayerView',
      'userId': userId,
      'name': name,
      'character': character,
      'score': score,
      'isHost': isHost,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PlayerView',
      'userId': userId,
      'name': name,
      'character': character,
      'score': score,
      'isHost': isHost,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _PlayerViewImpl extends PlayerView {
  _PlayerViewImpl({
    required String userId,
    required String name,
    required String character,
    required int score,
    required bool isHost,
  }) : super._(
         userId: userId,
         name: name,
         character: character,
         score: score,
         isHost: isHost,
       );

  /// Returns a shallow copy of this [PlayerView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PlayerView copyWith({
    String? userId,
    String? name,
    String? character,
    int? score,
    bool? isHost,
  }) {
    return PlayerView(
      userId: userId ?? this.userId,
      name: name ?? this.name,
      character: character ?? this.character,
      score: score ?? this.score,
      isHost: isHost ?? this.isHost,
    );
  }
}
