import 'package:bloc/bloc.dart';
import 'package:gwarere_client/gwarere_client.dart';

import '../../lobby/data/room_repository.dart';
import '../npat_text.dart';

/// Local NPAT input: the answer draft, validation, and whether an action is
/// on its way to the server. The server view stays in `RoomBloc`; this state
/// never holds server truth beyond the round it was reset for.
class NpatState {
  const NpatState({
    this.name = '',
    this.place = '',
    this.animal = '',
    this.thing = '',
    this.fieldErrors = const {},
    this.actionError,
    this.sending = false,
    this.submitted = false,
    this.roundNumber,
    this.letter,
  });

  final String name;
  final String place;
  final String animal;
  final String thing;

  /// Validation messages for individual answer fields.
  final Map<NpatCategory, String> fieldErrors;

  /// A server or connection failure the player should read.
  final String? actionError;

  /// True while one action (submit, vote, finish review, next round) is in
  /// flight.
  final bool sending;

  /// True once this player's answers were sent for the current round.
  final bool submitted;
  final int? roundNumber;
  final String? letter;

  String answerFor(NpatCategory category) => switch (category) {
    NpatCategory.nameEntry => name,
    NpatCategory.place => place,
    NpatCategory.animal => animal,
    NpatCategory.thing => thing,
  };

  NpatState copyWith({
    String? name,
    String? place,
    String? animal,
    String? thing,
    Map<NpatCategory, String>? fieldErrors,
    Object? actionError = _unset,
    bool? sending,
    bool? submitted,
    Object? roundNumber = _unset,
    Object? letter = _unset,
  }) {
    return NpatState(
      name: name ?? this.name,
      place: place ?? this.place,
      animal: animal ?? this.animal,
      thing: thing ?? this.thing,
      fieldErrors: fieldErrors ?? this.fieldErrors,
      actionError: identical(actionError, _unset)
          ? this.actionError
          : actionError as String?,
      sending: sending ?? this.sending,
      submitted: submitted ?? this.submitted,
      roundNumber: identical(roundNumber, _unset)
          ? this.roundNumber
          : roundNumber as int?,
      letter: identical(letter, _unset) ? this.letter : letter as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NpatState &&
          other.name == name &&
          other.place == place &&
          other.animal == animal &&
          other.thing == thing &&
          _mapEquals(other.fieldErrors, fieldErrors) &&
          other.actionError == actionError &&
          other.sending == sending &&
          other.submitted == submitted &&
          other.roundNumber == roundNumber &&
          other.letter == letter;

  @override
  int get hashCode => Object.hash(
    name,
    place,
    animal,
    thing,
    Object.hashAll(fieldErrors.entries.map((e) => Object.hash(e.key, e.value))),
    actionError,
    sending,
    submitted,
    roundNumber,
    letter,
  );
}

const _unset = Object();

bool _mapEquals<N, V>(Map<N, V> a, Map<N, V> b) {
  if (a.length != b.length) return false;
  for (final entry in a.entries) {
    if (!b.containsKey(entry.key) || b[entry.key] != entry.value) return false;
  }
  return true;
}

/// Holds the local answer draft and sends NPAT actions through the room
/// repository. Server state arrives back through `RoomBloc`'s room stream.
class NpatBloc extends Cubit<NpatState> {
  NpatBloc({required this.repository, required this.roomId})
    : super(const NpatState());

  final RoomRepository repository;
  final int roomId;

  /// Resets the draft when the round changes, and remembers answers restored
  /// from the server (for example after reconnecting).
  void syncRound({
    required int roundNumber,
    required String letter,
    NpatAnswers? ownAnswers,
  }) {
    if (state.roundNumber == roundNumber) {
      if (ownAnswers != null && !state.submitted) {
        emit(state.copyWith(submitted: true));
      } else if (state.letter != letter) {
        emit(state.copyWith(letter: letter));
      }
      return;
    }
    emit(
      NpatState(
        roundNumber: roundNumber,
        letter: letter,
        name: ownAnswers?.name ?? '',
        place: ownAnswers?.place ?? '',
        animal: ownAnswers?.animal ?? '',
        thing: ownAnswers?.thing ?? '',
        submitted: ownAnswers != null,
      ),
    );
  }

  void setAnswer(NpatCategory category, String value) {
    if (state.answerFor(category) == value) return;
    final errors = {...state.fieldErrors}..remove(category);
    final draft = switch (category) {
      NpatCategory.nameEntry => state.copyWith(name: value),
      NpatCategory.place => state.copyWith(place: value),
      NpatCategory.animal => state.copyWith(animal: value),
      NpatCategory.thing => state.copyWith(thing: value),
    };
    emit(
      draft.copyWith(
        fieldErrors: Map<NpatCategory, String>.unmodifiable(errors),
        actionError: null,
      ),
    );
  }

  void clearError() {
    if (state.actionError == null) return;
    emit(state.copyWith(actionError: null));
  }

  /// Sends the four answers. With [silent] (the timer ran out) validation
  /// errors stay quiet and a late rejection is ignored, because the server's
  /// own timeout is already moving the round on.
  Future<bool> submit({required NpatView view, bool silent = false}) async {
    if (state.submitted) return true;
    if (state.sending) return false;

    final letter = view.letter.toUpperCase();
    String clean(String raw) => cleanNpatAnswer(raw);
    bool isValid(String value) {
      if (value.isEmpty) return true;
      if (value.runes.length > npatMaxAnswerLength) return false;
      final first = String.fromCharCode(value.runes.first).toUpperCase();
      return first == letter;
    }

    var name = clean(state.name);
    var place = clean(state.place);
    var animal = clean(state.animal);
    var thing = clean(state.thing);

    if (silent) {
      // Time ran out: send every valid answer and leave malformed fields
      // blank, so one typo does not cost the player the rest of the round.
      if (!isValid(name)) name = '';
      if (!isValid(place)) place = '';
      if (!isValid(animal)) animal = '';
      if (!isValid(thing)) thing = '';
    } else {
      final errors = <NpatCategory, String>{};
      void check(NpatCategory category, String value) {
        if (value.isEmpty) return;
        if (value.runes.length > npatMaxAnswerLength) {
          errors[category] =
              'Keep it to $npatMaxAnswerLength characters or fewer.';
          return;
        }
        final first = String.fromCharCode(value.runes.first).toUpperCase();
        if (first != letter) {
          errors[category] = 'Must start with ${view.letter}.';
        }
      }

      check(NpatCategory.nameEntry, name);
      check(NpatCategory.place, place);
      check(NpatCategory.animal, animal);
      check(NpatCategory.thing, thing);
      if (errors.isNotEmpty) {
        emit(
          state.copyWith(
            fieldErrors: Map<NpatCategory, String>.unmodifiable(errors),
            actionError: null,
          ),
        );
        return false;
      }
    }

    final round = state.roundNumber;
    emit(
      state.copyWith(
        sending: true,
        fieldErrors: const {},
        actionError: null,
      ),
    );

    try {
      await repository.act(
        roomId,
        SubmitAnswers(name: name, place: place, animal: animal, thing: thing),
      );
      if (state.roundNumber == round) {
        emit(state.copyWith(sending: false, submitted: true));
      }
      return true;
    } on RoomFailure catch (failure) {
      if (state.roundNumber == round) {
        emit(
          state.copyWith(
            sending: false,
            actionError: silent ? null : failure.message,
          ),
        );
      }
      return false;
    } catch (_) {
      if (state.roundNumber == round) {
        emit(
          state.copyWith(
            sending: false,
            actionError: silent ? null : RoomMessages.actionFailed,
          ),
        );
      }
      return false;
    }
  }

  Future<bool> vote(NpatAnswerView answer, bool reject) async {
    if (state.sending) return false;
    emit(state.copyWith(sending: true, actionError: null));
    try {
      await repository.act(
        roomId,
        VoteAnswer(
          authorId: answer.authorId,
          category: answer.category,
          reject: reject,
        ),
      );
      emit(state.copyWith(sending: false));
      return true;
    } on RoomFailure catch (failure) {
      emit(state.copyWith(sending: false, actionError: failure.message));
      return false;
    } catch (_) {
      emit(
        state.copyWith(sending: false, actionError: RoomMessages.actionFailed),
      );
      return false;
    }
  }

  Future<bool> finishReview() async {
    if (state.sending) return false;
    emit(state.copyWith(sending: true, actionError: null));
    try {
      await repository.act(roomId, FinishReview());
      emit(state.copyWith(sending: false));
      return true;
    } on RoomFailure catch (failure) {
      emit(state.copyWith(sending: false, actionError: failure.message));
      return false;
    } catch (_) {
      emit(
        state.copyWith(sending: false, actionError: RoomMessages.actionFailed),
      );
      return false;
    }
  }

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

  /// The host ends the game from the results screen instead of playing on:
  /// the scores so far become the final table.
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
