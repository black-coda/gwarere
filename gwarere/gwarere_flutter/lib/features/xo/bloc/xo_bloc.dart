import 'package:bloc/bloc.dart';
import 'package:gwarere_client/gwarere_client.dart';

import '../../lobby/data/room_repository.dart';

/// Local X and O input: whether a move is on its way, and any server
/// failure worth reading. The board itself lives in `RoomBloc`'s room
/// stream; this state never holds server truth beyond that.
class XoState {
  const XoState({this.sending = false, this.actionError});

  /// True while one action (place, next match, end game) is in flight.
  final bool sending;

  /// A server or connection failure the player should read.
  final String? actionError;

  XoState copyWith({bool? sending, Object? actionError = _unset}) {
    return XoState(
      sending: sending ?? this.sending,
      actionError: identical(actionError, _unset)
          ? this.actionError
          : actionError as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is XoState &&
          other.sending == sending &&
          other.actionError == actionError;

  @override
  int get hashCode => Object.hash(sending, actionError);
}

const _unset = Object();

/// Sends X and O actions through the room repository. Server state
/// arrives back through `RoomBloc`'s room stream.
class XoBloc extends Cubit<XoState> {
  XoBloc({required this.repository, required this.roomId})
    : super(const XoState());

  final RoomRepository repository;
  final int roomId;

  void clearError() {
    if (state.actionError == null) return;
    emit(state.copyWith(actionError: null));
  }

  /// Claims one empty square. The server decides whether it is really
  /// this player's turn on an empty square; a refusal comes back as the
  /// action error.
  Future<bool> placeMark(int cell) async {
    if (state.sending) return false;
    emit(state.copyWith(sending: true, actionError: null));
    try {
      await repository.act(roomId, PlaceMark(cell: cell));
      emit(state.copyWith(sending: false));
      return true;
    } on RoomFailure catch (failure) {
      emit(state.copyWith(sending: false, actionError: failure.message));
      return false;
    } catch (_) {
      emit(
        state.copyWith(
          sending: false,
          actionError: RoomMessages.actionFailed,
        ),
      );
      return false;
    }
  }

  /// The host moves the game from one match's results to the next.
  Future<bool> nextRound() async {
    if (state.sending) return false;
    emit(state.copyWith(sending: true, actionError: null));
    try {
      await repository.nextRound(roomId);
      emit(state.copyWith(sending: false));
      return true;
    } on RoomFailure catch (failure) {
      emit(state.copyWith(sending: false, actionError: failure.message));
      return false;
    } catch (_) {
      emit(
        state.copyWith(
          sending: false,
          actionError: RoomMessages.nextRoundFailed,
        ),
      );
      return false;
    }
  }

  /// The host ends the game from the results screen instead of playing
  /// on: the scores so far become the final table.
  Future<bool> endGame() async {
    if (state.sending) return false;
    emit(state.copyWith(sending: true, actionError: null));
    try {
      await repository.endGame(roomId);
      emit(state.copyWith(sending: false));
      return true;
    } on RoomFailure catch (failure) {
      emit(state.copyWith(sending: false, actionError: failure.message));
      return false;
    } catch (_) {
      emit(
        state.copyWith(
          sending: false,
          actionError: RoomMessages.endGameFailed,
        ),
      );
      return false;
    }
  }
}
