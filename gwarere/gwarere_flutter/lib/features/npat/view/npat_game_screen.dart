import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/game_audio.dart';
import '../../lobby/bloc/room_bloc.dart';
import '../../lobby/data/room_repository.dart';
import '../bloc/npat_bloc.dart';
import '../npat_recap.dart';
import '../npat_text.dart';
import 'npat_answers_view.dart';
import 'npat_game_scaffold.dart';
import 'npat_letter_view.dart';
import 'npat_results_view.dart';
import 'npat_review_view.dart';
import 'npat_waiting_view.dart';
import 'npat_winners_view.dart';

/// The whole NPAT game for one player: routes between Letter, Answers,
/// Waiting, Review, Results and Winners from the room's server view, runs the
/// local countdown, and hosts the shared game controls (leave, mute,
/// reconnect banner and action errors).
class NpatGameScreen extends StatefulWidget {
  const NpatGameScreen({
    super.key,
    required this.roomId,
    required this.currentUserId,
    required this.currentCharacter,
  });

  final int roomId;
  final String currentUserId;
  final String currentCharacter;

  @override
  State<NpatGameScreen> createState() => _NpatGameScreenState();
}

class _NpatGameScreenState extends State<NpatGameScreen> {
  late final NpatBloc _npatBloc;

  Timer? _countdownTimer;
  int _remainingSeconds = 0;
  String? _countdownKey;
  String? _timeUpKey;
  RoomView? _countdownView;
  int? _round;

  bool _showLetter = false;
  bool _live = true;
  bool _muted = false;
  bool _wasReconnecting = false;
  bool _askingLeave = false;

  @override
  void initState() {
    super.initState();
    _npatBloc = NpatBloc(
      repository: context.read<RoomRepository>(),
      roomId: widget.roomId,
    );
    final state = context.read<RoomBloc>().state;
    _syncFromState(state, initial: true);
    unawaited(GameAudio.instance.startGameMusic());
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    unawaited(GameAudio.instance.stopGameMusic());
    unawaited(GameAudio.instance.setMuted(false));
    _npatBloc.close();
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

  int _phaseSeconds(NpatPhase phase) => switch (phase) {
    NpatPhase.answering => npatAnswerSeconds,
    NpatPhase.review => npatReviewSeconds,
    NpatPhase.results => 0,
  };

  void _syncFromState(RoomState state, {bool initial = false}) {
    final view = _viewFrom(state);
    if (view == null) return;
    final npat = view.gameView;
    if (npat is! NpatView) return;

    _npatBloc.syncRound(
      roundNumber: npat.roundNumber,
      letter: npat.letter,
      ownAnswers: npat.ownAnswers,
    );

    var changed = false;
    if (_round != npat.roundNumber) {
      _round = npat.roundNumber;
      _showLetter =
          npat.phase == NpatPhase.answering &&
          npat.ownAnswers == null &&
          !npat.donePlayerIds.contains(widget.currentUserId);
      changed = true;
    }

    final live = state is RoomLive;
    if (!live) {
      _live = false;
      _countdownTimer?.cancel();
      _countdownTimer = null;
      if (changed && !initial && mounted) setState(() {});
      return;
    }

    _live = true;
    final key = '${npat.roundNumber}:${npat.phase.name}';
    final phaseChanged = _countdownKey != key;
    // A state change caused only by a notice keeping the same view object
    // must not restart the local clock from a stale `secondsLeft`.
    final sameView = identical(view, _countdownView);
    final timerStopped = _countdownTimer == null;
    if (!phaseChanged && sameView && !timerStopped) {
      if (changed && mounted) setState(() {});
      return;
    }
    if (phaseChanged) {
      _countdownKey = key;
      _timeUpKey = null;
    }
    _countdownView = view;
    final seconds = view.secondsLeft ?? _phaseSeconds(npat.phase);
    _remainingSeconds = seconds < 0 ? 0 : seconds;

    void apply() {
      _startCountdown(npat);
    }

    if (initial) {
      apply();
    } else if (mounted) {
      setState(apply);
    } else {
      apply();
    }
    if (_remainingSeconds == 0 && npat.phase != NpatPhase.results) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _handleTimeUp());
    }
  }

  void _startCountdown(NpatView npat) {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    if (!_live || _remainingSeconds <= 0 || npat.phase == NpatPhase.results) {
      return;
    }
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remainingSeconds <= 1) {
        _countdownTimer?.cancel();
        _countdownTimer = null;
        setState(() => _remainingSeconds = 0);
        _handleTimeUp();
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _handleTimeUp() {
    if (!mounted) return;
    final state = context.read<RoomBloc>().state;
    if (state is! RoomLive) return;
    final npat = state.view.gameView;
    if (npat is! NpatView || npat.phase != NpatPhase.answering) return;
    final key = '${npat.roundNumber}:${npat.phase.name}';
    if (_timeUpKey == key) return;
    _timeUpKey = key;
    unawaited(_npatBloc.submit(view: npat, silent: true));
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

  Future<void> _showRecap(RoomView room, NpatView view) {
    return showNpatRecap(
      context,
      pages: npatRecapPages(
        room: room,
        view: view,
        currentUserId: widget.currentUserId,
        currentCharacter: widget.currentCharacter,
      ),
      done: 'Done',
    );
  }

  void _toggleMute() {
    final next = !_muted;
    setState(() => _muted = next);
    unawaited(GameAudio.instance.setMuted(next));
  }

  Widget _bodyFor(
    RoomView room,
    NpatView view, {
    required bool live,
    required bool leaving,
    required bool submittedLocally,
  }) {
    final active = live && !leaving;
    final isFinished =
        room.status == RoomStatus.finished ||
        (view.phase == NpatPhase.results &&
            view.roundNumber >= view.totalRounds);
    if (isFinished) {
      return NpatWinnersView(
        key: const ValueKey('winners-view'),
        room: room,
        view: view,
        currentUserId: widget.currentUserId,
        currentCharacter: widget.currentCharacter,
        live: active,
        onShowRecap: () => _showRecap(room, view),
        onLeave: _confirmLeave,
      );
    }

    switch (view.phase) {
      case NpatPhase.answering:
        final submitted =
            submittedLocally ||
            view.ownAnswers != null ||
            view.donePlayerIds.contains(widget.currentUserId);
        if (submitted) {
          return NpatWaitingView(
            key: const ValueKey('waiting-answering'),
            view: view,
            players: room.players,
            currentUserId: widget.currentUserId,
            currentCharacter: widget.currentCharacter,
            judging: false,
            live: active,
            youDone: submitted,
          );
        }
        if (_showLetter) {
          return NpatLetterView(
            key: ValueKey('letter-round-${view.roundNumber}'),
            letter: view.letter,
            roundNumber: view.roundNumber,
            live: active,
            currentCharacter: widget.currentCharacter,
            onStart: () {
              if (!active) return;
              setState(() => _showLetter = false);
            },
          );
        }
        return NpatAnswersView(
          key: ValueKey('answers-round-${view.roundNumber}'),
          view: view,
          secondsLeft: _remainingSeconds,
          live: active,
          currentCharacter: widget.currentCharacter,
        );
      case NpatPhase.review:
        if (view.donePlayerIds.contains(widget.currentUserId)) {
          return NpatWaitingView(
            key: const ValueKey('waiting-review'),
            view: view,
            players: room.players,
            currentUserId: widget.currentUserId,
            currentCharacter: widget.currentCharacter,
            judging: true,
            live: active,
          );
        }
        return NpatReviewView(
          key: ValueKey('review-round-${view.roundNumber}'),
          view: view,
          players: room.players,
          currentUserId: widget.currentUserId,
          currentCharacter: widget.currentCharacter,
          secondsLeft: _remainingSeconds,
          live: active,
        );
      case NpatPhase.results:
        return NpatResultsView(
          key: ValueKey('results-round-${view.roundNumber}'),
          room: room,
          view: view,
          currentUserId: widget.currentUserId,
          currentCharacter: widget.currentCharacter,
          live: active,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<NpatBloc>.value(
      value: _npatBloc,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _handleSystemBack();
        },
        child: BlocConsumer<RoomBloc, RoomState>(
          listener: (context, state) => _onRoomStateChanged(state),
          builder: (context, state) {
            final view = _viewFrom(state);
            final npat = view?.gameView;
            if (view == null || npat is! NpatView) {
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

            return BlocBuilder<NpatBloc, NpatState>(
              builder: (context, npatState) {
                return NpatGameScaffold(
                  roomCode: view.code,
                  roundLabel:
                      'Round ${npat.roundNumber} of ${npat.totalRounds}',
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
                  actionError: npatState.actionError,
                  onDismissActionError: _npatBloc.clearError,
                  child: _bodyFor(
                    view,
                    npat,
                    live: live,
                    leaving: leaving,
                    submittedLocally: npatState.submitted,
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
