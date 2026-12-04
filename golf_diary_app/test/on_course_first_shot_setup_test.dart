import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:golf_diary_app/data/ph_golf_hole_coords.dart';
import 'package:golf_diary_app/on_course/club_suggest.dart';
import 'package:golf_diary_app/screens/fairway_tracker_screen.dart';
import 'package:golf_diary_app/services/local_database_service.dart';
import 'package:golf_diary_app/services/pin_distance.dart';
import 'package:golf_diary_app/theme/app_theme.dart';
import 'package:golf_diary_app/widgets/fwy_overlays.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'support/on_course_test_helpers.dart';

void main() {
  const dbName = 'golf_diary_first_shot_setup.db';
  const course = 'Villamor Golf Club';

  setUp(() async {
    await LocalDatabaseService.debugClose();
    LocalDatabaseService.debugSetFileName(dbName);
    await deleteDatabase(join(await getDatabasesPath(), dbName));
  });

  tearDown(() async {
    await LocalDatabaseService.debugClose();
    LocalDatabaseService.debugSetFileName('golf_diary.db');
  });

  Finder key(String value) => find.byKey(ValueKey(value));

  Future<void> idle(WidgetTester tester, [int ms = 400]) async {
    await tester
        .runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
    await tester.pump();
  }

  Future<void> pumpCourse(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final tee = holeCoordinates(course, 1)!;
    await tester.pumpWidget(MaterialApp(
      theme: buildGolfTheme(),
      home: FairwayTrackerScreen(
        positionForShot: () async => Position(
          latitude: tee.teeLat,
          longitude: tee.teeLon,
          timestamp: DateTime.utc(2026),
          accuracy: 1,
          altitude: 0,
          heading: 0,
          speed: 0,
          speedAccuracy: 0,
          altitudeAccuracy: 0,
          headingAccuracy: 0,
        ),
      ),
    ));
    for (var i = 0; i < 30; i++) {
      await idle(tester, 100);
      if (find.text('Driver').evaluate().isNotEmpty) break;
    }
    await submitCourseName(tester, course);
    await idle(tester, 600);
  }

  Future<String> suggestedName(WidgetTester tester) async {
    final db = LocalDatabaseService.instance;
    final clubs = (await tester.runAsync(db.getAllClubs))!;
    final h1 = holeCoordinates(course, 1)!;
    final par = (await tester.runAsync(() async =>
        (await db.getHoleScore((await db.getActiveRoundId())!, 1))!.par))!;
    return suggestTeeClub(
      distanceYards: yardsToHole(h1, fromLat: h1.teeLat, fromLon: h1.teeLon),
      par: par,
      clubs: clubs,
    )!
        .name;
  }

  String railClub(WidgetTester tester) =>
      tester.widget<FwyRailTile>(key('oncourse-club-summary')).value!;

  testWidgets('a fresh hole preselects the suggested club; Record is one tap',
      (tester) async {
    await pumpCourse(tester);
    expect(key('oncourse-setup-strip'), findsOneWidget);
    expect(key('oncourse-setup-step-club'), findsOneWidget);
    expect(key('oncourse-setup-club-suggested'), findsOneWidget);
    final name = await suggestedName(tester);
    expect(railClub(tester), name);

    await tester.tap(key('oncourse-record-shot-btn'));
    await idle(tester);
    expect(find.text('Shots this hole (1) ⌃'), findsOneWidget);
    expect(key('oncourse-setup-strip'), findsNothing);
    final db = LocalDatabaseService.instance;
    final shot = (await tester.runAsync(
            () async => db.getShotsForHole((await db.getActiveRoundId())!, 1)))!
        .single;
    expect(shot.lieType, 'tee');
  });

  testWidgets('club then lie close the strip; Record stays a separate tap',
      (tester) async {
    await pumpCourse(tester);
    await tester.ensureVisible(key('oncourse-setup-club-chip-3wood'));
    await tester.pump();
    await tester.tap(key('oncourse-setup-club-chip-3wood'));
    await tester.pump();
    expect(railClub(tester), '3 Wood');
    expect(key('oncourse-setup-step-lie'), findsOneWidget);

    await tester.ensureVisible(key('oncourse-setup-lie-chip-fairway'));
    await tester.pump();
    await tester.tap(key('oncourse-setup-lie-chip-fairway'));
    await tester.pump();
    expect(key('oncourse-setup-strip'), findsNothing);
    expect(find.text('Shots this hole (0) ⌃'), findsOneWidget);

    await tester.tap(key('oncourse-record-shot-btn'));
    await idle(tester);
    final db = LocalDatabaseService.instance;
    final shot = (await tester.runAsync(
            () async => db.getShotsForHole((await db.getActiveRoundId())!, 1)))!
        .single;
    expect(shot.clubId, '3wood');
    expect(shot.lieType, 'fairway');
  });

  String railLie(WidgetTester tester) =>
      tester.widget<FwyRailTile>(key('oncourse-lie-summary')).value!;

  /// First club chip in the open sheet whose center is inside the 390×844 view.
  Future<({String id, String name})> tapVisibleClub(WidgetTester tester) async {
    final chips = find.byWidgetPredicate((w) =>
        w.key is ValueKey<String> &&
        (w.key as ValueKey<String>)
            .value
            .startsWith('oncourse-club-sheet-chip-'));
    final current = railClub(tester);
    for (final element in chips.evaluate()) {
      final chip = element.widget as ChoiceChip;
      final name = (chip.label as Text).data!;
      if (name == current) continue;
      final box = element.renderObject as RenderBox;
      final center = box.localToGlobal(box.size.center(Offset.zero));
      if (center.dx < 0 ||
          center.dx > 390 ||
          center.dy < 0 ||
          center.dy > 844) {
        continue;
      }
      final id = (chip.key as ValueKey<String>)
          .value
          .replaceFirst('oncourse-club-sheet-chip-', '');
      await tester.tap(find.byWidget(chip));
      return (id: id, name: name);
    }
    fail('No club chip is on screen');
  }

  testWidgets('More stays on club when the sheet is dismissed',
      (tester) async {
    await pumpCourse(tester);
    await tester.ensureVisible(key('oncourse-setup-club-more'));
    await tester.pump();
    await tester.tap(key('oncourse-setup-club-more'));
    await settleSheet(tester);
    expect(key('oncourse-club-sheet'), findsOneWidget);
    Navigator.of(tester.element(key('oncourse-club-sheet'))).pop();
    await idle(tester, 300);
    expect(key('oncourse-lie-sheet'), findsNothing);
    expect(key('oncourse-setup-step-club'), findsOneWidget);
    expect(key('oncourse-setup-step-lie'), findsNothing);
    expect(find.text('Shots this hole (0) ⌃'), findsOneWidget);
  });

  testWidgets('More advances the strip to lie after a club choice',
      (tester) async {
    await pumpCourse(tester);
    await tester.ensureVisible(key('oncourse-setup-club-more'));
    await tester.pump();
    await tester.tap(key('oncourse-setup-club-more'));
    await settleSheet(tester);
    final picked = await tapVisibleClub(tester);
    await settleSheet(tester);
    expect(key('oncourse-club-sheet'), findsNothing);
    expect(key('oncourse-lie-sheet'), findsNothing);
    expect(railClub(tester), picked.name);
    expect(key('oncourse-setup-step-lie'), findsOneWidget);
    expect(find.text('Shots this hole (0) ⌃'), findsOneWidget);
  });

  testWidgets('a mid-hole club choice opens lie and does not record',
      (tester) async {
    await pumpCourse(tester);
    await tester.tap(key('oncourse-record-shot-btn'));
    await idle(tester);
    expect(find.text('Shots this hole (1) ⌃'), findsOneWidget);
    expect(key('oncourse-setup-strip'), findsNothing);

    await tester.tap(key('oncourse-club-summary'));
    await settleSheet(tester);
    expect(key('oncourse-club-sheet'), findsOneWidget);
    final before = railClub(tester);
    Navigator.of(tester.element(key('oncourse-club-sheet'))).pop();
    await idle(tester, 300);
    expect(key('oncourse-lie-sheet'), findsNothing);
    expect(railClub(tester), before);
    expect(find.text('Shots this hole (1) ⌃'), findsOneWidget);

    await tester.tap(key('oncourse-club-summary'));
    await settleSheet(tester);
    final picked = await tapVisibleClub(tester);
    await settleSheet(tester);
    expect(key('oncourse-club-sheet'), findsNothing);
    expect(key('oncourse-lie-sheet'), findsOneWidget);
    expect(railClub(tester), picked.name);
    expect(find.text('Shots this hole (1) ⌃'), findsOneWidget);

    await tester.ensureVisible(key('oncourse-lie-chip-rough'));
    await tester.pump();
    await tester.tap(key('oncourse-lie-chip-rough'));
    await settleSheet(tester);
    expect(key('oncourse-lie-sheet'), findsNothing);
    expect(railLie(tester), 'Rough');
    expect(find.text('Shots this hole (1) ⌃'), findsOneWidget);

    await tester.tap(key('oncourse-record-shot-btn'));
    await idle(tester);
    expect(find.text('Shots this hole (2) ⌃'), findsOneWidget);
    final db = LocalDatabaseService.instance;
    final shots = (await tester.runAsync(
        () async => db.getShotsForHole((await db.getActiveRoundId())!, 1)))!;
    expect(shots.last.clubId, picked.id);
    expect(shots.last.lieType, 'rough');
  });

  testWidgets('skip hides the strip for the hole', (tester) async {
    await pumpCourse(tester);
    await tester.tap(key('oncourse-setup-skip'));
    await tester.pump();
    expect(key('oncourse-setup-strip'), findsNothing);
    await tester.tap(find.byKey(const Key('shell-header-overflow-btn')));
    await settleSheet(tester);
    Navigator.of(tester.element(key('oncourse-overflow-gps'))).pop();
    await settleSheet(tester);
    expect(key('oncourse-setup-strip'), findsNothing);
  });
}
