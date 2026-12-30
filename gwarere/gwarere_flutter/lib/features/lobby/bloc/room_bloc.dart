import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:gwarere_client/gwarere_client.dart';

import '../data/room_repository.dart';

/// Server-owned room state, as the app sees it.
sealed class RoomState {
  const RoomState();
}

/// No room is open; the player is on Home or Join.
final class RoomIdle extends RoomState {
  const RoomIdle();
}

/// A create or join request is on its way to the server.
final class RoomSubmitting extends RoomState {
  const RoomSubmitting();
}

/// Creating or joining failed; [message] is shown on the form.
final class RoomActionFailed extends RoomState {
  const RoomActionFailed(this.message);

  final String message;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RoomActionFailed && other.message == message;

  @override
  int get hashCode => Object.hash(RoomActionFailed, message);
}

/// The room is known and its view stream is opening for the first time.
final class RoomConnecting extends RoomState {
  const RoomConnecting(this.roomId);

  final int roomId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RoomConnecting && other.roomId == roomId;

  @override
  int get hashCode => Object.hash(RoomConnecting, roomId);
}

/// A fresh view from the server. [notice] is an optional error carried over
/// from a failed action, such as leaving the room.
final class RoomLive extends RoomState {
  const RoomLive(this.view, {this.notice});

  final RoomView view;
  final String? notice;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RoomLive && other.view == view && other.notice == notice;

  @override
  int get hashCode => Object.hash(RoomLive, view, notice);
}

/// The view stream dropped. The screen stays on [last] and actions wait
/// while the bloc tries again.
final class RoomReconnecting extends RoomState {
  const RoomReconnecting(this.roomId, {this.last, this.notice});

  final int roomId;
  final RoomView? last;
  final String? notice;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RoomReconnecting &&
          other.roomId == roomId &&
          other.last == last &&
          other.notice == notice;

  @override
  int get hashCode => Object.hash(RoomReconnecting, roomId, last, notice);
}

/// A leave request is on its way to the server.
final class RoomLeaving extends RoomState {
  const RoomLeaving(this.roomId, {this.last});

  final int roomId;
  final RoomView? last;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RoomLeaving && other.roomId == roomId && other.last == last;

  @override
  int get hashCode => Object.hash(RoomLeaving, roomId, last);
}

/// The server ended the watch because the room is gone or the player is no
/// longer a member. The player is told why and sent back home.
final class RoomClosed extends RoomState {
  const RoomClosed(this.message, {this.last});

  final String message;
  final RoomView? last;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RoomClosed && other.message == message && other.last == last;

  @override
  int get hashCode => Object.hash(RoomClosed, message, last);
}

sealed class RoomEvent {
  const RoomEvent();
}

final class RoomCreateRequested extends RoomEvent {
  const RoomCreateRequested({
    required this.name,
    required this.gameId,
    required this.duplicatePoints,
    required this.character,
  });

  final String name;
  final String gameId;
  final int duplicatePoints;
  final String character;
}

final class RoomJoinRequested extends RoomEvent {
  const RoomJoinRequested({
    required this.code,
    required this.name,
    required this.character,
  });

  final String code;
  final String name;
  final String character;
}

final class RoomLeftRequested extends RoomEvent {
  const RoomLeftRequested();
}

/// Host asks the server to start round one of the room's game.
final class RoomGameStartRequested extends RoomEvent {
  const RoomGameStartRequested();
}

final class RoomFailureDismissed extends RoomEvent {
  const RoomFailureDismissed();
}

final class RoomNoticeDismissed extends RoomEvent {
  const RoomNoticeDismissed();
}

final class RoomClosedDismissed extends RoomEvent {
  const RoomClosedDismissed();
}

/// Internal event: open the view stream for [roomId] and keep it open,
/// reconnecting when it drops.
final class RoomWatchStarted extends RoomEvent {
  const RoomWatchStarted(this.roomId);

  final int roomId;
}

/// Owns create, join, watch, reconnect and leave.
///
/// Create, join and leave are sequential. The watch is a loop owned by the
/// bloc: stopping it bumps a token so the loop exits quietly and cancels any
/// pending reconnect wait, and leaving always stops the watch before the
/// server call so a closed stream is not mistaken for a dropped connection.
class RoomBloc extends Bloc<RoomEvent, RoomState> {
  RoomBloc({
    required this.repository,
    this.initialReconnectDelay = const Duration(seconds: 1),
    this.maxReconnectDelay = const Duration(seconds: 16),
  }) : super(const RoomIdle()) {
    on<RoomCreateRequested>(_onCreate, transformer: sequential());
    on<RoomJoinRequested>(_onJoin, transformer: sequential());
    on<RoomLeftRequested>(_onLeave, transformer: sequential());
    on<RoomGameStartRequested>(_onGameStart, transformer: sequential());
    on<RoomFailureDismissed>(_onFailureDismissed);
    on<RoomNoticeDismissed>(_onNoticeDismissed);
    on<RoomClosedDismissed>(_onClosedDismissed);
    on<RoomWatchStarted>(_onWatchStarted);
  }

  final RoomRepository repository;
  final Duration initialReconnectDelay;
  final Duration maxReconnectDelay;

  /// Bumped by [_stopWatch] so a running watch loop knows to exit.
  int _watchToken = 0;
  StreamSubscription<RoomView>? _watchSubscription;
  Completer<void>? _watchWait;
  Timer? _retryTimer;
  Completer<void>? _retryWait;

  /// The room whose start request is in flight. Cleared by the first view
  /// that shows the game running, or by a failed request.
  int? _startingRoomId;

  @override
  Future<void> close() {
    _stopWatch();
    return super.close();
  }

  Future<void> _onCreate(
    RoomCreateRequested event,
    Emitter<RoomState> emit,
  ) async {
    if (state is! RoomIdle && state is! RoomActionFailed) return;
    emit(const RoomSubmitting());
    try {
      final created = await repository.createRoom(
        name: event.name,
        gameId: event.gameId,
        duplicatePoints: event.duplicatePoints,
        character: event.character,
      );
      if (emit.isDone) return;
      emit(RoomConnecting(created.roomId));
      add(RoomWatchStarted(created.roomId));
    } on RoomFailure catch (failure) {
      if (emit.isDone) return;
      emit(RoomActionFailed(failure.message));
    } catch (_) {
      if (emit.isDone) return;
      emit(const RoomActionFailed(RoomMessages.unexpected));
    }
  }

  Future<void> _onJoin(
    RoomJoinRequested event,
    Emitter<RoomState> emit,
  ) async {
    if (state is! RoomIdle && state is! RoomActionFailed) return;
    emit(const RoomSubmitting());
    try {
      final roomId = await repository.joinRoom(
        code: event.code,
        name: event.name,
        character: event.character,
      );
      if (emit.isDone) return;
      emit(RoomConnecting(roomId));
      add(RoomWatchStarted(roomId));
    } on RoomFailure catch (failure) {
      if (emit.isDone) return;
      emit(RoomActionFailed(failure.message));
    } catch (_) {
      if (emit.isDone) return;
      emit(const RoomActionFailed(RoomMessages.unexpected));
    }
  }

  Future<void> _onGameStart(
    RoomGameStartRequested event,
    Emitter<RoomState> emit,
  ) async {
    final current = state;
    if (current is! RoomLive || current.view.status != RoomStatus.lobby) {
      return;
    }
    final roomId = current.view.roomId;
    if (_startingRoomId == roomId) return;
    _startingRoomId = roomId;
    try {
      await repository.startGame(roomId);
    } on RoomFailure catch (failure) {
      _startingRoomId = null;
      if (emit.isDone) return;
      _showNotice(roomId, failure.message, emit);
    } catch (_) {
      _startingRoomId = null;
      if (emit.isDone) return;
      _showNotice(roomId, RoomMessages.startFailed, emit);
    }
  }

  /// Puts [message] on the room state currently showing so the player sees
  /// why a host action did not happen, without replacing a newer room view.
  void _showNotice(int roomId, String message, Emitter<RoomState> emit) {
    switch (state) {
      case RoomLive(:final view) when view.roomId == roomId:
        emit(RoomLive(view, notice: message));
      case RoomReconnecting(roomId: final id, :final last) when id == roomId:
        emit(RoomReconnecting(id, last: last, notice: message));
      default:
        return;
    }
  }

  Future<void> _onLeave(
    RoomLeftRequested event,
    Emitter<RoomState> emit,
  ) async {
    if (state is RoomLeaving) return;
    _startingRoomId = null;
    final roomId = _roomIdIn(state);
    if (roomId == null) return;
    final last = _lastViewIn(state);

    emit(RoomLeaving(roomId, last: last));

    // Stop the watch before calling leave, so the server closing the stream
    // is not mistaken for a dropped connection.
    _stopWatch();

    try {
      await repository.leaveRoom(roomId);
      if (emit.isDone) return;
      emit(const RoomIdle());
    } on RoomRejected {
      // Already out (the room is gone or membership ended elsewhere).
      if (emit.isDone) return;
      emit(const RoomIdle());
    } on RoomFailure {
      if (emit.isDone) return;
      _resumeAfterLeaveFailure(roomId, last, emit);
    } catch (_) {
      if (emit.isDone) return;
      _resumeAfterLeaveFailure(roomId, last, emit);
    }
  }

  void _resumeAfterLeaveFailure(
    int roomId,
    RoomView? last,
    Emitter<RoomState> emit,
  ) {
    const notice = RoomMessages.leaveFailed;
    if (last != null) {
      emit(RoomLive(last, notice: notice));
    } else {
      emit(RoomReconnecting(roomId, last: last, notice: notice));
    }
    add(RoomWatchStarted(roomId));
  }

  Future<void> _onWatchStarted(
    RoomWatchStarted event,
    Emitter<RoomState> emit,
  ) async {
    await _watchRoom(event.roomId, emit);
  }

  /// Stops the watch loop, if any: the loop wakes up, sees the changed token
  /// and returns without touching state. Any reconnect wait is cut short.
  ///
  /// Not awaited on purpose: callers such as leave need not wait on the
  /// stream's cancel bookkeeping, and every callback checks the token, so
  /// anything the old stream still delivers is ignored.
  void _stopWatch() {
    _watchToken++;
    final watchWait = _watchWait;
    _watchWait = null;
    if (watchWait != null && !watchWait.isCompleted) watchWait.complete();
    _retryTimer?.cancel();
    _retryTimer = null;
    final wait = _retryWait;
    _retryWait = null;
    if (wait != null && !wait.isCompleted) wait.complete();
    final subscription = _watchSubscription;
    _watchSubscription = null;
    if (subscription != null) unawaited(subscription.cancel());
  }

  Future<void> _watchRoom(int roomId, Emitter<RoomState> emit) async {
    final token = ++_watchToken;
    var last = _lastViewIn(state);
    var notice = _noticeIn(state);
    var delay = initialReconnectDelay;

    bool isCurrent() => !emit.isDone && token == _watchToken;

    while (isCurrent()) {
      var rejected = false;
      String? rejectedMessage;
      final closed = Completer<void>();
      _watchWait = closed;

      void finish() {
        if (!closed.isCompleted) closed.complete();
      }

      try {
        final stream = repository.watchRoom(roomId);
        _watchSubscription = stream.listen(
          (view) {
            if (!isCurrent()) return;
            last = view;
            delay = initialReconnectDelay;
            if (_startingRoomId == roomId && view.status != RoomStatus.lobby) {
              _startingRoomId = null;
            }
            emit(RoomLive(view, notice: notice));
            notice = null;
          },
          onError: (Object error, StackTrace stackTrace) {
            if (isCurrent() && error is RoomRejected) {
              rejected = true;
              rejectedMessage = error.message;
            }
            // With cancelOnError the stream closes on the first error
            // without calling onDone, so finish here too.
            finish();
          },
          onDone: finish,
          cancelOnError: true,
        );
      } on RoomRejected catch (error) {
        rejected = true;
        rejectedMessage = error.message;
        finish();
      } catch (_) {
        finish();
      }

      await closed.future;
      if (identical(_watchWait, closed)) _watchWait = null;
      _watchSubscription = null;
      if (!isCurrent()) return;

      if (rejected) {
        emit(
          RoomClosed(rejectedMessage ?? RoomMessages.unexpected, last: last),
        );
        return;
      }

      // The stream ended or failed in transit: keep the last view and try
      // again after a growing pause.
      emit(RoomReconnecting(roomId, last: last, notice: notice));
      await _waitBeforeRetry(delay);
      if (!isCurrent()) return;
      delay = delay < maxReconnectDelay ? delay * 2 : maxReconnectDelay;
    }
  }

  Future<void> _waitBeforeRetry(Duration delay) {
    final wait = Completer<void>();
    _retryWait = wait;
    _retryTimer = Timer(delay, () {
      if (!wait.isCompleted) wait.complete();
    });
    return wait.future;
  }

  void _onFailureDismissed(
    RoomFailureDismissed event,
    Emitter<RoomState> emit,
  ) {
    if (state is RoomActionFailed) emit(const RoomIdle());
  }

  void _onNoticeDismissed(RoomNoticeDismissed event, Emitter<RoomState> emit) {
    switch (state) {
      case RoomLive(:final view) when _noticeIn(state) != null:
        emit(RoomLive(view));
      case RoomReconnecting(:final roomId, :final last)
          when _noticeIn(state) != null:
        emit(RoomReconnecting(roomId, last: last));
      default:
        return;
    }
  }

  void _onClosedDismissed(RoomClosedDismissed event, Emitter<RoomState> emit) {
    if (state is RoomClosed) emit(const RoomIdle());
  }

  int? _roomIdIn(RoomState state) {
    return switch (state) {
      RoomConnecting(:final roomId) => roomId,
      RoomLive(:final view) => view.roomId,
      RoomReconnecting(:final roomId) => roomId,
      RoomLeaving(:final roomId) => roomId,
      _ => null,
    };
  }

  RoomView? _lastViewIn(RoomState state) {
    return switch (state) {
      RoomLive(:final view) => view,
      RoomReconnecting(:final last) => last,
      RoomLeaving(:final last) => last,
      RoomClosed(:final last) => last,
      _ => null,
    };
  }

  String? _noticeIn(RoomState state) {
    return switch (state) {
      RoomLive(:final notice) => notice,
      RoomReconnecting(:final notice) => notice,
      _ => null,
    };
  }
}
