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

/// The four beats of one I call on (O.G) round: the master picks the
/// letter, everyone writes, the master grades in the open, then the round
/// is scored.
enum OgPhase implements _isc.SerializableModel {
  picking,
  answering,
  grading,
  results;

  static OgPhase fromJson(String name) {
    switch (name) {
      case 'picking':
        return OgPhase.picking;
      case 'answering':
        return OgPhase.answering;
      case 'grading':
        return OgPhase.grading;
      case 'results':
        return OgPhase.results;
      default:
        throw ArgumentError('Value "$name" cannot be converted to "OgPhase"');
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
