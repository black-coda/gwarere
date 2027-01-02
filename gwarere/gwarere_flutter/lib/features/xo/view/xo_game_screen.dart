import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/game_audio.dart';
import '../../../ui/game_scaffold.dart';
import '../../lobby/bloc/room_bloc.dart';
import '../../lobby/data/room_repository.dart';
import '../bloc/xo_bloc.dart';
import '../xo_text.dart';
import 'xo_board_view.dart';
import 'xo_results_view.dart';
import 'xo_winners_view.dart';

/// The whole X and O game for one player: routes between the board, the
/// match results and the winners from the room's server view, and hosts
/// the shared game controls (leave, mute, reconnect banner and action
/// errors).
///
/// There is no countdown on screen while the clock has room to breathe —
/// the server's turn timer is the clock, and the board only warns once
/// it has dropped to [xoUrgentSeconds].
class XoGameScreen extends StatefulWidget {
  const XoGameScreen({
    super.key,
    required this.roomId,
    required this.currentUserId,
    required this.currentCharacter,
  });

  final int roomId;
  final String currentUserId;
  final String currentCharacter;

  @override
  State<XoGameScreen> createState() => _XoGameScreenState();
}

class _XoGameScreenState extends State<XoGameScreen> {
  late final XoBloc _xoBloc;

  bool _muted = false;
  bool _wasReconnecting = false;
  bool _askingLeave = false;

  /// The local copy of the turn clock, ticking down between server
  /// views. Null while no clock is running.
  int? _remaining;
  Timer? _countdownTimer;

  /// The view the countdown was last started from, so a state change
  /// that only repeats the same view cannot restart it from stale
  /// seconds.
  RoomView? _countdownView;

  @override
  void initState() {
    super.initState();
    _xoBloc = XoBloc(
      repository: context.read<RoomRepository>(),
      roomId: widget.roomId,
    );
    _syncFromState(context.read<RoomBloc>().state, initial: true);
    unawaited(GameAudio.instance.startGameMusic());
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    unawaited(GameAudio.instance.stopGameMusic());
    unawaited(GameAudio.instance.setMuted(false));
    _xoBloc.close();
    super.dispose();
  }

  void _onRoomStateChanged(RoomState state) {
    _syncFromState(state);
    if (state is RoomReconnecting) {
      if (!_wasReconnecting && _viewFrom(state) != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          showLiquidBanner(
            context,
            const LiquidBanner(
              title: 'Reconnecting',
              body: 'Your game will pick up where it left off.',
              sticker: 'offline',
            ),
          );
        });
      }
      _wasReconnecting = true;
    } else {
      _wasReconnecting = false;
    }
  }

  RoomView? _viewFrom(RoomState state) => switch (state) {
    RoomLive(:final view) => view,
    RoomReconnecting(:final last) => last,
    RoomLeaving(:final last) => last,
    _ => null,
  };

  String? _noticeIn(RoomState state) => switch (state) {
    RoomLive(:final notice) => notice,
    RoomReconnecting(:final notice) => notice,
    _ => null,
  };

  /// Keeps the local turn clock in step with the server's: stopped
  /// unless a match is live with a deadline, restarted whenever a real
  /// update brings fresh seconds, and left alone when the same view
  /// object arrives again.
  void _syncCountdown(RoomView view, XoView xo, {required bool live}) {
    final seconds = live && xo.phase == XoPhase.playing
        ? view.secondsLeft
        : null;
    if (seconds == null) {
      _countdownTimer?.cancel();
      _countdownTimer = null;
      _countdownView = null;
      _remaining = null;
      return;
    }
    if (identical(view, _countdownView) && _countdownTimer != null) return;

    _countdownView = view;
    _remaining = seconds < 0 ? 0 : seconds;
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        _countdownTimer?.cancel();
        _countdownTimer = null;
        return;
      }
      final left = _remaining;
      if (left == null) {
        _countdownTimer?.cancel();
        _countdownTimer = null;
        return;
      }
      if (left <= 1) {
        _countdownTimer?.cancel();
        _countdownTimer = null;
        setState(() => _remaining = 0);
        return;
      }
      setState(() => _remaining = left - 1);
    });
  }

  void _syncFromState(RoomState state, {bool initial = false}) {
    final view = _viewFrom(state);
    if (view == null) return;
    final xo = view.gameView;
    if (xo is! XoView) return;

    _syncCountdown(view, xo, live: state is RoomLive);

    if (!initial && mounted) setState(() {});
  }

  Future<void> _confirmLeave() async {
    if (_askingLeave) return;
    final bloc = context.read<RoomBloc>();
    if (bloc.state is! RoomLive) return;
    _askingLeave = true;
    final leave = await showStickerDialog<bool>(
      context,
      sticker: widget.currentCharacter,
      title: 'Leave the room?',
      body: 'You can join again with the room code.',
      mood: Mood.surprised,
      choices: const [
        StickerChoice('Stay', false, main: true),
        StickerChoice('Leave', true),
      ],
    );
    _askingLeave = false;
    if (leave == true && mounted) {
      context.read<RoomBloc>().add(const RoomLeftRequested());
    }
  }

  void _handleSystemBack() {
    final state = context.read<RoomBloc>().state;
    if (state is RoomLive) {
      _confirmLeave();
    }
  }

  void _toggleMute() {
    final next = !_muted;
    setState(() => _muted = next);
    unawaited(GameAudio.instance.setMuted(next));
  }

  /// The countdown, once the clock has dropped far enough to matter.
  /// Above that the board carries no timer at all.
  int? get _lowSeconds {
    final remaining = _remaining;
    if (remaining == null || remaining > xoUrgentSeconds) return null;
    return remaining;
  }

  Widget _bodyFor(
    RoomView room,
    XoView view, {
    required bool live,
    required bool leaving,
    required bool sending,
    required int? lowSeconds,
  }) {
    final active = live && !leaving;
    final isFinished =
        room.status == RoomStatus.finished ||
        (view.phase == XoPhase.results && view.roundNumber >= view.totalRounds);
    if (isFinished) {
      return XoWinnersView(
        key: const ValueKey('winners-view'),
        room: room,
        view: view,
        currentUserId: widget.currentUserId,
        currentCharacter: widget.currentCharacter,
        live: active,
        onLeave: _confirmLeave,
      );
    }

    return switch (view.phase) {
      XoPhase.playing => XoBoardView(
        key: ValueKey('board-match-${view.roundNumber}'),
        room: room,
        view: view,
        currentUserId: widget.currentUserId,
        currentCharacter: widget.currentCharacter,
        live: active,
        sending: sending,
        secondsLeft: lowSeconds,
      ),
      XoPhase.results => XoResultsView(
        key: ValueKey('results-match-${view.roundNumber}'),
        room: room,
        view: view,
        currentUserId: widget.currentUserId,
        currentCharacter: widget.currentCharacter,
        live: active,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<XoBloc>.value(
      value: _xoBloc,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _handleSystemBack();
        },
        child: BlocConsumer<RoomBloc, RoomState>(
          listener: (context, state) => _onRoomStateChanged(state),
          builder: (context, state) {
            final view = _viewFrom(state);
            final xo = view?.gameView;
            if (view == null || xo is! XoView) {
              return const Scaffold(
                body: SafeArea(
                  child: Center(
                    child: Text('Waiting for the game…'),
                  ),
                ),
              );
            }
            final live = state is RoomLive;
            final leaving = state is RoomLeaving;
            final reconnecting = state is RoomReconnecting;

            return BlocBuilder<XoBloc, XoState>(
              builder: (context, xoState) {
                return GameScaffold(
                  roomCode: view.code,
                  roundLabel: 'Match ${xo.roundNumber} of ${xo.totalRounds}',
                  live: live,
                  leaving: leaving,
                  reconnecting: reconnecting,
                  muted: _muted,
                  onToggleMute: _toggleMute,
                  onLeave: _confirmLeave,
                  notice: _noticeIn(state),
                  onDismissNotice: () => context.read<RoomBloc>().add(
                    const RoomNoticeDismissed(),
                  ),
                  actionError: xoState.actionError,
                  onDismissActionError: _xoBloc.clearError,
                  child: _bodyFor(
                    view,
                    xo,
                    live: live,
                    leaving: leaving,
                    sending: xoState.sending,
                    lowSeconds: _lowSeconds,
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
