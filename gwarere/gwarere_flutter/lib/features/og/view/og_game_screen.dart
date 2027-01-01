import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../../core/game_audio.dart';
import '../../../ui/game_scaffold.dart';
import '../../../ui/waiting_view.dart';
import '../../lobby/bloc/room_bloc.dart';
import '../../lobby/data/room_repository.dart';
import '../bloc/og_bloc.dart';
import 'og_answers_view.dart';
import 'og_grading_view.dart';
import 'og_pick_view.dart';
import 'og_results_view.dart';
import 'og_winners_view.dart';

/// The whole I call on (O.G) game for one player: routes between Picking,
/// Answers, Grading, Results and Winners from the room's server view, and
/// hosts the shared game controls (leave, mute, reconnect banner and action
/// errors). The master is the clock, so there is no local countdown.
class OgGameScreen extends StatefulWidget {
  const OgGameScreen({
    super.key,
    required this.roomId,
    required this.currentUserId,
    required this.currentCharacter,
  });

  final int roomId;
  final String currentUserId;
  final String currentCharacter;

  @override
  State<OgGameScreen> createState() => _OgGameScreenState();
}

class _OgGameScreenState extends State<OgGameScreen> {
  late final OgBloc _ogBloc;

  bool _muted = false;
  bool _wasReconnecting = false;
  bool _askingLeave = false;

  @override
  void initState() {
    super.initState();
    _ogBloc = OgBloc(
      repository: context.read<RoomRepository>(),
      roomId: widget.roomId,
    );
    _syncFromState(context.read<RoomBloc>().state, initial: true);
    unawaited(GameAudio.instance.startGameMusic());
  }

  @override
  void dispose() {
    unawaited(GameAudio.instance.stopGameMusic());
    unawaited(GameAudio.instance.setMuted(false));
    _ogBloc.close();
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

  void _syncFromState(RoomState state, {bool initial = false}) {
    final view = _viewFrom(state);
    if (view == null) return;
    final og = view.gameView;
    if (og is! OgView) return;

    _ogBloc.syncRound(
      roundNumber: og.roundNumber,
      letter: og.letter,
      ownAnswers: og.ownAnswers,
    );

    // The master locked the round: a draft nobody pressed send on would
    // land as blank, so send it now — the server still takes answers while
    // grading is open.
    if (og.phase == OgPhase.grading) {
      unawaited(_ogBloc.submit(view: og, silent: true));
    }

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

  Widget _bodyFor(
    RoomView room,
    OgView view, {
    required bool live,
    required bool leaving,
    required bool submittedLocally,
  }) {
    final active = live && !leaving;
    final isFinished =
        room.status == RoomStatus.finished ||
        (view.phase == OgPhase.results && view.roundNumber >= view.totalRounds);
    if (isFinished) {
      return OgWinnersView(
        key: const ValueKey('winners-view'),
        room: room,
        view: view,
        currentUserId: widget.currentUserId,
        currentCharacter: widget.currentCharacter,
        live: active,
        onLeave: _confirmLeave,
      );
    }

    switch (view.phase) {
      case OgPhase.picking:
        return OgPickView(
          key: ValueKey('picking-round-${view.roundNumber}'),
          view: view,
          players: room.players,
          currentUserId: widget.currentUserId,
          currentCharacter: widget.currentCharacter,
          live: active,
        );
      case OgPhase.answering:
        final submitted =
            submittedLocally ||
            view.ownAnswers != null ||
            view.donePlayerIds.contains(widget.currentUserId);
        if (submitted) {
          return WaitingView(
            key: const ValueKey('waiting-answering'),
            donePlayerIds: view.donePlayerIds,
            players: room.players,
            currentUserId: widget.currentUserId,
            judging: false,
            live: active,
            youDone: submitted,
            title: 'Answers sent',
            body: 'The master locks every draft in when they send theirs.',
          );
        }
        return OgAnswersView(
          key: ValueKey('answers-round-${view.roundNumber}'),
          view: view,
          players: room.players,
          live: active,
          currentCharacter: widget.currentCharacter,
        );
      case OgPhase.grading:
        return OgGradingView(
          key: ValueKey('grading-round-${view.roundNumber}'),
          view: view,
          players: room.players,
          currentUserId: widget.currentUserId,
          currentCharacter: widget.currentCharacter,
          live: active,
        );
      case OgPhase.results:
        return OgResultsView(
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
    return BlocProvider<OgBloc>.value(
      value: _ogBloc,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _handleSystemBack();
        },
        child: BlocConsumer<RoomBloc, RoomState>(
          listener: (context, state) => _onRoomStateChanged(state),
          builder: (context, state) {
            final view = _viewFrom(state);
            final og = view?.gameView;
            if (view == null || og is! OgView) {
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

            return BlocBuilder<OgBloc, OgState>(
              builder: (context, ogState) {
                return GameScaffold(
                  roomCode: view.code,
                  roundLabel: 'Round ${og.roundNumber} of ${og.totalRounds}',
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
                  actionError: ogState.actionError,
                  onDismissActionError: _ogBloc.clearError,
                  child: _bodyFor(
                    view,
                    og,
                    live: live,
                    leaving: leaving,
                    submittedLocally: ogState.submitted,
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
