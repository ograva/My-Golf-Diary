import 'dart:ui';

import '../models/golf_models.dart';
import 'fwy_aim.dart';
import 'on_course_shot_segment.dart';

/// Recorded strokes for one hole, ready to draw on the FWY map.
class StrokeTrack {
  const StrokeTrack({
    required this.points,
    required this.numbers,
    required this.estimated,
    required this.segmentYards,
    required this.holedOut,
    this.holeOutYards,
  });

  /// Hole-local start of each stroke, stroke 1 first.
  final List<Offset> points;

  /// Stroke number drawn on each point.
  final List<int> numbers;

  /// True where the stroke has no recorded position and was placed by the
  /// green so the count stays visible.
  final List<bool> estimated;

  /// Yards for the segment ending at `points[i + 1]`, or null.
  final List<int?> segmentYards;

  /// The last stroke went in: the track ends at the pin.
  final bool holedOut;

  /// Distance of the holing stroke to the pin, when known.
  final int? holeOutYards;

  static const empty = StrokeTrack(
    points: [],
    numbers: [],
    estimated: [],
    segmentYards: [],
    holedOut: false,
  );
}

/// Places every stroke of a hole, including strokes without a position, and
/// labels each segment with the yards travelled.
///
/// [toLocal] projects a GPS fix into hole-local metres; it is null on a
/// stand-in hole, where strokes sit on the centre line by distance.
StrokeTrack buildStrokeTrack({
  required List<ShotRecord> shots,
  required Offset green,
  StandinHole? standin,
  Offset Function(double lat, double lon)? toLocal,
}) {
  if (shots.isEmpty) return StrokeTrack.empty;
  final sorted = [...shots]
    ..sort((a, b) => a.strokeNumber.compareTo(b.strokeNumber));

  final points = <Offset>[];
  final estimated = <bool>[];
  if (standin != null || toLocal == null) {
    final hole = standin ?? const StandinHole(380);
    points.addAll(hole.strokePositions(sorted));
    estimated.addAll(List.filled(sorted.length, false));
  } else {
    var missing = 0;
    for (final shot in sorted) {
      if (shot.startLat != 0 || shot.startLon != 0) {
        points.add(toLocal(shot.startLat, shot.startLon));
        estimated.add(false);
      } else {
        points.add(_besideGreen(green, missing++));
        estimated.add(true);
      }
    }
  }

  final segmentYards = <int?>[
    for (var i = 1; i < sorted.length; i++)
      if (standin != null || toLocal == null)
        sorted[i - 1].distanceYards > 0
            ? sorted[i - 1].distanceYards.round()
            : null
      else if (estimated[i - 1] || estimated[i])
        null
      else
        segmentYardsEndingAt(sorted, sorted[i]),
  ];

  final last = sorted.last;
  return StrokeTrack(
    points: points,
    numbers: [for (final shot in sorted) shot.strokeNumber],
    estimated: estimated,
    segmentYards: segmentYards,
    holedOut: last.endsHole,
    holeOutYards: last.endsHole ? toHoleYards(last) : null,
  );
}

/// Fans strokes without a position just short of the pin, alternating sides.
Offset _besideGreen(Offset green, int index) {
  final side = index.isEven ? 1.0 : -1.0;
  final step = 3.0 + 3.0 * (index ~/ 2);
  return green + Offset(side * step, -6);
}
