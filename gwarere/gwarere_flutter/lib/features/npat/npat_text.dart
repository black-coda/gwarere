import 'package:gwarere_client/gwarere_client.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';

/// Client copies of the NPAT limits the server enforces. They only shape the
/// input (formatters and validation hints); the server stays the judge.
const int npatMaxAnswerLength = 40;
const int npatAnswerSeconds = 90;
const int npatReviewSeconds = 60;

extension NpatCategoryText on NpatCategory {
  String get label => switch (this) {
    NpatCategory.nameEntry => 'Name',
    NpatCategory.place => 'Place',
    NpatCategory.animal => 'Animal',
    NpatCategory.thing => 'Thing',
  };

  String get prompt => switch (this) {
    NpatCategory.nameEntry => 'A person’s name',
    NpatCategory.place => 'A place',
    NpatCategory.animal => 'An animal',
    NpatCategory.thing => 'A thing',
  };

  IconData get icon => switch (this) {
    NpatCategory.nameEntry => Icons.person_rounded,
    NpatCategory.place => Icons.place_rounded,
    NpatCategory.animal => Icons.pets_rounded,
    NpatCategory.thing => Icons.category_rounded,
  };
}

extension NpatAnswerStatusText on NpatAnswerStatus {
  String get label => switch (this) {
    NpatAnswerStatus.pending => 'Waiting',
    NpatAnswerStatus.unique => 'Unique',
    NpatAnswerStatus.shared => 'Shared',
    NpatAnswerStatus.rejected => 'Rejected',
    NpatAnswerStatus.blank => 'Blank',
  };

  Color get color => switch (this) {
    NpatAnswerStatus.unique => GColors.spruce,
    NpatAnswerStatus.shared => GColors.olive,
    NpatAnswerStatus.rejected => GColors.mauve,
    NpatAnswerStatus.pending || NpatAnswerStatus.blank => GColors.olive,
  };

  IconData get icon => switch (this) {
    NpatAnswerStatus.unique => Icons.workspace_premium_rounded,
    NpatAnswerStatus.shared => Icons.groups_rounded,
    NpatAnswerStatus.rejected => Icons.close_rounded,
    NpatAnswerStatus.pending => Icons.hourglass_empty_rounded,
    NpatAnswerStatus.blank => Icons.remove_rounded,
  };
}

/// Trims and collapses spaces the same way the server stores an answer.
String cleanNpatAnswer(String raw) =>
    raw.trim().replaceAll(RegExp(r'\s+'), ' ');

/// `1st`, `2nd`, `3rd`, `4th`, including the teens.
String npatOrdinal(int rank) {
  final mod100 = rank % 100;
  if (mod100 >= 11 && mod100 <= 13) return '${rank}th';
  return switch (rank % 10) {
    1 => '${rank}st',
    2 => '${rank}nd',
    3 => '${rank}rd',
    _ => '${rank}th',
  };
}

/// `+10`, `0`, `-5` as a signed points label.
String signedPoints(int points) => points > 0 ? '+$points' : '$points';

/// Ranks players by score, highest first. Ties share the same place.
List<({PlayerView player, int rank})> rankPlayers(
  List<PlayerView> players,
) {
  final sorted = [...players]
    ..sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
  final ranked = <({PlayerView player, int rank})>[];
  int? lastScore;
  var lastRank = 1;
  for (var i = 0; i < sorted.length; i++) {
    final player = sorted[i];
    if (i == 0 || player.score != lastScore) {
      lastRank = i + 1;
      lastScore = player.score;
    }
    ranked.add((player: player, rank: lastRank));
  }
  return ranked;
}
