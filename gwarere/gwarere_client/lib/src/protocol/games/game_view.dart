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
import 'package:gwarere_client/src/protocol/protocol.dart' as _i7ldh2n2;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import '../protocol.dart' as _iv35mfmj;
import 'npat/npat_answer_view.dart' as _imd4x63v;
import 'npat/npat_answers.dart' as _iimw8cqz;
import 'npat/npat_phase.dart' as _ito06c12;
import 'og/og_answer_view.dart' as _ieglhz6m;
import 'og/og_phase.dart' as _i5ygdajp;
import 'xo/xo_phase.dart' as _i0wo963n;
part 'npat/npat_view.dart';
part 'og/og_view.dart';
part 'xo/xo_view.dart';

/// Base type for the part of a round one player may see. Each game defines
/// its own concrete subclasses.
sealed class GameView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  GameView();

  /// Returns a shallow copy of this [GameView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  GameView copyWith();
}

class _Undefined {}

class _UndefinedNpatView$ownAnswers extends _isc.UndefinedSentinel
    implements _iimw8cqz.NpatAnswers {
  const _UndefinedNpatView$ownAnswers();
}
