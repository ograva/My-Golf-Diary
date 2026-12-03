import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:golf_diary_app/data/ph_golf_hole_coords.dart';
import 'package:golf_diary_app/services/pin_distance.dart';
import 'package:golf_diary_app/screens/fairway_tracker_screen.dart';
import 'package:golf_diary_app/services/local_database_service.dart';
import 'package:golf_diary_app/theme/app_theme.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'support/on_course_test_helpers.dart';

void main() {
  const dbName = 'golf_diary_finish_gimme.db';

  setUp(() async {
    await LocalDatabaseService.debugClose();
    LocalDatabaseService.debugSetFileName(dbName);
    await deleteDatabase(join(await getDatabasesPath(), dbName));
  });

  tearDown(() async {
    await LocalDatabaseService.debugClose();
    LocalDatabaseService.debugSetFileName('golf_diary.db');
  });

  Position fixAt(double lat, double lon) => Position(
        latitude: lat,
        longitude: lon,
        timestamp: DateTime.utc(2026),
        accuracy: 1,
        altitude: 0,
        heading: 0,
        speed: 0,
        speedAccuracy: 0,
        altitudeAccuracy: 0,
        headingAccuracy: 0,
      );

  Finder key(String value) => find.byKey(ValueKey(value));

  Future<void> idle(WidgetTester tester, [int ms = 400]) async {
    await tester
        .runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await tester.pump();
  }

  testWidgets(
      'hole-number Finish saves the stroke from the ball with its yards to '
      'the pin; Gimme ends the next hole without a pickup', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const course = 'Villamor Golf Club';
    final h1 = holeCoordinates(course, 1)!;
    final h2 = holeCoordinates(course, 2)!;
    var fix = fixAt(h1.teeLat, h1.teeLon);

    await tester.pumpWidget(MaterialApp(
      theme: buildGolfTheme(),
      home: FairwayTrackerScreen(positionForShot: () async => fix),
    ));
    for (var i = 0; i < 30; i++) {
      await idle(tester, 100);
      if (find.text('Driver').evaluate().isNotEmpty) break;
    }
    await submitCourseName(tester, course);
    await idle(tester);

    await tester.tap(key('oncourse-record-shot-btn'));
    await idle(tester);

    // Ball 90% of the way to the green.
    final lat = h1.teeLat + (h1.greenLat - h1.teeLat) * 0.9;
    final lon = h1.teeLon + (h1.greenLon - h1.teeLon) * 0.9;
    fix = fixAt(lat, lon);
    expect(key('oncourse-finish-hole-dock-btn'), findsNothing);
    expect(key('oncourse-gimme-btn'), findsNothing);
    await tester.tap(find.byKey(const Key('on-course-hole-label')));
    await settleSheet(tester);
    expect(key('oncourse-hole-sheet-finish'), findsOneWidget);
    expect(key('oncourse-hole-sheet-concede'), findsOneWidget);
    await tester.tap(key('oncourse-hole-sheet-finish'));
    await settleSheet(tester);
    await idle(tester, 600);
    expect(find.text('Hole 2'), findsOneWidget);

    final db = LocalDatabaseService.instance;
    late String roundId;
    await tester.runAsync(() async => roundId = (await db.getActiveRoundId())!);
    final shots =
        (await tester.runAsync(() => db.getShotsForHole(roundId, 1)))!;
    expect(shots, hasLength(2));
    expect(shots.first.endLat, lat);
    final last = shots.last;
    expect(last.isHoled, isTrue);
    expect(last.startLat, lat);
    expect(last.lieType, isNot('green'));
    expect(last.distanceYards,
        yardsToHole(h1, fromLat: lat, fromLon: lon).toDouble());

    fix = fixAt(h2.teeLat, h2.teeLon);
    await tester.tap(find.byKey(const Key('on-course-hole-label')));
    await settleSheet(tester);
    await tester.tap(key('oncourse-hole-sheet-concede'));
    await settleSheet(tester);
    await idle(tester, 600);
    expect(find.text('Hole 3'), findsOneWidget);
    final hole2 = (await tester.runAsync(() => db.getHoleScore(roundId, 2)))!;
    expect(hole2.conceded, 0);
    expect(hole2.strokes, 1);
    final gimme =
        (await tester.runAsync(() => db.getShotsForHole(roundId, 2)))!.single;
    expect(gimme.isGimme, isTrue);

    await tester.tap(find.byKey(const Key('on-course-hole-previous')));
    await idle(tester);
    expect(key('oncourse-review-banner'), findsOneWidget);
    await tester.tap(key('oncourse-shots-peek'));
    await settleSheet(tester);
    expect(tester.widget<Text>(key('oncourse-shot-row-1-finish')).data,
        endsWith('Gimme'));
  });
}
