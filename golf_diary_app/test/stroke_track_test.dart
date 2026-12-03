import 'package:flutter_test/flutter_test.dart';
import 'package:golf_diary_app/models/golf_models.dart';
import 'package:golf_diary_app/on_course/fwy_aim.dart';
import 'package:golf_diary_app/on_course/on_course_shot_segment.dart';
import 'package:golf_diary_app/on_course/stroke_track.dart';

ShotRecord shot(
  int n, {
  double lat = 0,
  double lon = 0,
  double distance = 0,
  double? putt,
  bool holed = false,
  String lie = 'fairway',
}) =>
    ShotRecord(
      id: 's$n',
      roundId: 'r',
      holeNumber: 1,
      strokeNumber: n,
      clubId: 'c',
      lieType: lie,
      startLat: lat,
      startLon: lon,
      distanceYards: distance,
      puttDistanceYards: putt,
      notes: holed ? kHoledShotNote : '',
      timestamp: n,
    );

void main() {
  const green = Offset(0, 300);
  Offset project(double lat, double lon) => Offset(lon * 1000, lat * 1000);

  test('strokes without a position keep their numbers and sit by the green',
      () {
    final track = buildStrokeTrack(
      shots: [
        shot(1, lat: 0.01, lon: 0.001),
        shot(2, lat: 0.2, lon: 0.002),
        shot(3, lie: 'green'),
        shot(4, lie: 'green', putt: 2, holed: true),
      ],
      green: green,
      toLocal: project,
    );
    expect(track.numbers, [1, 2, 3, 4]);
    expect(track.estimated, [false, false, true, true]);
    expect(track.points[0], project(0.01, 0.001));
    expect((track.points[2] - green).distance, lessThan(10));
    expect((track.points[3] - green).distance, lessThan(10));
    expect(track.points[2], isNot(track.points[3]));
    // One label per segment; segments touching an estimated stroke are blank.
    expect(track.segmentYards.length, 3);
    expect(track.segmentYards[0], isNotNull);
    expect(track.segmentYards.sublist(1), [null, null]);
    expect(track.holedOut, isTrue);
    expect(track.holeOutYards, 2);
  });

  test('a stand-in hole places strokes by distance and labels each segment',
      () {
    const standin = StandinHole(380);
    final track = buildStrokeTrack(
      shots: [
        shot(1, distance: 240),
        shot(2, distance: 120),
        shot(3, holed: true),
      ],
      green: standin.green,
      standin: standin,
    );
    expect(track.points.length, 3);
    expect(track.segmentYards, [240, 120]);
    expect(track.holedOut, isTrue);
    expect(track.holeOutYards, isNull);
  });

  test('an open hole does not end at the pin', () {
    final track = buildStrokeTrack(
      shots: [shot(1, lat: 0.01, lon: 0.01)],
      green: green,
      toLocal: project,
    );
    expect(track.holedOut, isFalse);
    expect(buildStrokeTrack(shots: const [], green: green).points, isEmpty);
  });

  test('finish label shows the distance to the hole with Holed', () {
    expect(finishShotLabel(shot(4, putt: 8, holed: true)), '8 yds · Holed');
    expect(finishShotLabel(shot(4, putt: 1, holed: true)), '1 yd · Holed');
    expect(
        finishShotLabel(shot(2, distance: 42, holed: true)), '42 yds · Holed');
    expect(finishShotLabel(shot(4, holed: true)), 'Holed');
  });
}
