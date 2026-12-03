import '../models/golf_models.dart';

/// Yards a club is trusted to go for a suggestion: the My Bag average, else
/// the median of logged range averages. Null when neither exists.
double? suggestYards(Club club, List<double> trend) {
  if (club.avgDistance > 0) return club.avgDistance;
  final logged = trend.where((y) => y > 0).toList()..sort();
  if (logged.isEmpty) return null;
  final mid = logged.length ~/ 2;
  return logged.length.isOdd
      ? logged[mid]
      : (logged[mid - 1] + logged[mid]) / 2;
}

/// Clubs with a known distance, longest first. Putters and clubs with no bag
/// average or range data are left out.
List<({Club club, double yards})> suggestibleClubs(
    List<Club> clubs, Map<String, List<double>> trends) {
  final out = <({Club club, double yards})>[];
  for (final club in clubs) {
    if (club.category == 'putter') continue;
    final yards = suggestYards(club, trends[club.id] ?? const []);
    if (yards != null) out.add((club: club, yards: yards));
  }
  out.sort((a, b) => b.yards.compareTo(a.yards));
  return out;
}

/// Tee club for a hole [distanceYards] long: the longest club on a par 4/5
/// that is out of reach, else the shortest club that gets within 5 yards,
/// else the longest. Null when no club has a distance.
Club? suggestTeeClub({
  required int distanceYards,
  required int par,
  required List<Club> clubs,
  Map<String, List<double>> trends = const {},
}) {
  final known = suggestibleClubs(clubs, trends);
  if (known.isEmpty) return null;
  final longest = known.first;
  if (par >= 4 && distanceYards > longest.yards) return longest.club;
  for (final entry in known.reversed) {
    if (entry.yards >= distanceYards - 5) return entry.club;
  }
  return longest.club;
}
