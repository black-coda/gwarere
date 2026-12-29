import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wobbo/wobbo.dart';

import '../../core/game_audio.dart';
import '../../core/theme.dart';
import '../../ui/game_character.dart';
import 'npat_text.dart';

/// Who or what to call the top of a ranking when the first place is shared.
String npatWinnerNames(
  List<({PlayerView player, int rank})> ranked, {
  required String currentUserId,
}) {
  final winners = ranked.where((entry) => entry.rank == 1).toList();
  final names = winners.map((entry) => entry.player.name).toList();
  if (names.length <= 1) return names.isEmpty ? 'Nobody' : names.first;
  return '${names.take(names.length - 1).join(', ')} and ${names.last}';
}

/// Builds the recap pages from the real scores and answers of this room.
///
/// Used by both the round results and the game winners screen. [showRecap]
/// takes the same pages.
List<RecapPage> npatRecapPages({
  required RoomView room,
  required NpatView view,
  required String currentUserId,
  required String currentCharacter,
}) {
  final ranked = rankPlayers(room.players);
  if (ranked.isEmpty) {
    return const [
      RecapPage(
        GColors.spruce,
        title: 'Gwaréré',
        caption: 'No players to show yet.',
        sticker: 'party',
      ),
    ];
  }

  final top = ranked.first.player;
  final winners = npatWinnerNames(ranked, currentUserId: currentUserId);
  final gameOver =
      room.status == RoomStatus.finished ||
      (view.phase == NpatPhase.results && view.roundNumber >= view.totalRounds);
  final myRank = ranked.firstWhere(
    (entry) => entry.player.userId == currentUserId,
    orElse: () => ranked.first,
  );
  final isMeTop = top.userId == currentUserId;
  final myPoints = view.roundPoints[currentUserId] ?? 0;
  final myAnswers = view.answers.where(
    (answer) =>
        answer.authorId == currentUserId &&
        answer.status == NpatAnswerStatus.unique,
  );
  final uniqueCount = myAnswers.length;

  final bars = <RecapBar>[
    for (var i = 0; i < ranked.length; i++)
      RecapBar(
        ranked[i].player.name,
        ranked[i].player.score,
        sticker: ranked[i].player.userId == currentUserId
            ? currentCharacter
            : characterFor(ranked[i].player.userId),
        color: ranked[i].player.userId == currentUserId
            ? GColors.spruce
            : i.isEven
            ? GColors.olive
            : GColors.mauve,
        label: '${ranked[i].player.score}',
      ),
  ];

  return [
    RecapPage(
      GColors.spruce,
      title: gameOver
          ? (ranked.where((entry) => entry.rank == 1).length > 1
                ? '$winners tie for first'
                : '$winners wins')
          : 'Round ${view.roundNumber} leader',
      number: top.score,
      suffix: ' pts',
      sticker: top.userId == currentUserId
          ? currentCharacter
          : characterFor(top.userId),
      state: gameOver ? Mood.laugh : Mood.happy,
      caption: gameOver
          ? '${room.players.length} ${room.players.length == 1 ? 'player' : 'players'} · ${view.totalRounds} rounds'
          : '${top.name} is on top',
      back: RecapBack.confetti,
    ),
    RecapPage(
      GColors.mauve,
      title: gameOver
          ? 'Final scores'
          : 'Scores after round ${view.roundNumber}',
      bars: bars,
      caption:
          '${room.players.length} ${room.players.length == 1 ? 'player' : 'players'} in room ${room.code}',
      back: RecapBack.rays,
    ),
    RecapPage(
      GColors.olive,
      title: gameOver ? 'Your game' : 'Your round',
      number: gameOver ? myRank.player.score : myPoints,
      suffix: ' pts',
      sticker: currentCharacter,
      state: isMeTop ? Mood.laugh : Mood.happy,
      caption: gameOver
          ? 'You finished ${npatOrdinal(myRank.rank)} of ${room.players.length}'
          : '$uniqueCount unique ${uniqueCount == 1 ? 'answer' : 'answers'} · you are ${npatOrdinal(myRank.rank)}',
      back: RecapBack.waves,
    ),
  ];
}

/// Shows the recap with its own track, then brings the game music back when
/// the recap closes.
Future<void> showNpatRecap(
  BuildContext context, {
  required List<RecapPage> pages,
  required String done,
}) async {
  final audio = GameAudio.instance;
  final started = audio.enterRecap();
  try {
    await showRecap(context, pages: pages, done: done);
  } finally {
    await started;
    await audio.exitRecap();
  }
}
