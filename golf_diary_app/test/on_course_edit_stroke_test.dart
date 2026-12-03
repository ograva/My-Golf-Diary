import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_diary_app/models/golf_models.dart';
import 'package:golf_diary_app/screens/fairway_tracker_screen.dart';
import 'package:golf_diary_app/services/local_database_service.dart';
import 'package:golf_diary_app/theme/app_theme.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'support/on_course_test_helpers.dart';

void main() {
  const dbName = 'golf_diary_on_course_edit_stroke.db';
  final db = LocalDatabaseService.instance;

  setUp(() async {
    await LocalDatabaseService.debugClose();
    LocalDatabaseService.debugSetFileName(dbName);
    await deleteDatabase(join(await getDatabasesPath(), dbName));
  });

  tearDown(() async {
    await LocalDatabaseService.debugClose();
    LocalDatabaseService.debugSetFileName('golf_diary.db');
  });

  Future<void> stroke(String roundId, double lat, double lon) async {
    await db.recordFairwayHit(
      roundId: roundId,
      holeNumber: 1,
      clubId: '7iron',
      lieType: 'fairway',
      currentLat: lat,
      currentLon: lon,
    );
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }

  group('database', () {
    test('moveShot re-measures the stroke before and the stroke itself',
        () async {
      final roundId = await db.startNewRound(courseName: 'Move', par: 4);
      await stroke(roundId, 14.0, 121.0);
      await stroke(roundId, 14.001, 121.0);
      await stroke(roundId, 14.002, 121.0);
      final before = await db.getShotsForHole(roundId, 1);

      await db.moveShot(before[1], 14.0005, 121.0);
      final after = await db.getShotsForHole(roundId, 1);
      expect(after[1].startLat, 14.0005);
      expect(after[0].endLat, 14.0005);
      expect(after[0].distanceYards, closeTo(before[0].distanceYards / 2, 2));
      expect(after[1].endLat, 14.002);
      expect(after[1].distanceYards, closeTo(before[1].distanceYards * 1.5, 2));
      expect(after[2].startLat, 14.002, reason: 'next stroke stays put');
    });

    test('putt distance is kept on the green and cleared off it', () async {
      final roundId = await db.startNewRound(courseName: 'Putt', par: 4);
      await stroke(roundId, 0, 0);
      final shot = (await db.getShotsForHole(roundId, 1)).single;

      await db.updateShotDetails(
          shotId: shot.id,
          clubId: 'putter',
          lieType: 'green',
          puttDistanceYards: 4,
          updatePutt: true);
      expect(
          (await db.getShotsForHole(roundId, 1)).single.puttDistanceYards, 4);

      await db.updateShotDetails(
          shotId: shot.id,
          clubId: '7iron',
          lieType: 'fairway',
          puttDistanceYards: 4,
          updatePutt: true);
      expect((await db.getShotsForHole(roundId, 1)).single.puttDistanceYards,
          isNull);
    });
  });

  group('sheet', () {
    Finder key(String value) => find.byKey(ValueKey(value));

    Future<void> idle(WidgetTester tester, [int ms = 400]) async {
      await tester
          .runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
      await tester.pump();
    }

    Future<void> tapKey(WidgetTester tester, String value) async {
      await tester.ensureVisible(key(value));
      await tester.pump();
      await tester.tap(key(value));
      await idle(tester);
    }

    Future<ShotRecord> onlyShot(WidgetTester tester) async =>
        (await tester.runAsync(() async =>
                db.getShotsForHole((await db.getActiveRoundId())!, 1)))!
            .single;

    Future<void> pumpSimStroke(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 2600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
          theme: buildGolfTheme(), home: const FairwayTrackerScreen()));
      for (var i = 0; i < 20 && find.text('Driver').evaluate().isEmpty; i++) {
        await idle(tester, 100);
      }
      await selectSimulator(tester);
      await tester.enterText(key('oncourse-sim-yards-field'), '150');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump(const Duration(milliseconds: 300));
      await tapKey(tester, 'oncourse-record-shot-btn');
    }

    Future<void> openEdit(WidgetTester tester) async {
      final row = find.textContaining('Stroke 1 ·');
      await tester.scrollUntilVisible(row, 400,
          scrollable: find
              .descendant(
                  of: find.byType(CustomScrollView),
                  matching: find.byType(Scrollable))
              .first);
      await tester.pump();
      await tester.tap(row);
      await settleSheet(tester);
      expect(key('oncourse-edit-stroke-sheet'), findsOneWidget);
    }

    testWidgets('edits club, lie, penalties and paced yards', (tester) async {
      await pumpSimStroke(tester);
      await openEdit(tester);
      expect(key('oncourse-edit-stroke-move'), findsNothing,
          reason: 'no map in SIM');
      expect(find.text('Delete stroke'), findsOneWidget);

      await tapKey(tester, 'oncourse-edit-stroke-club-chip-putter');
      await tapKey(tester, 'oncourse-edit-stroke-lie-chip-green');
      await tapKey(tester, 'oncourse-edit-stroke-putt-chip-3');
      await tapKey(tester, 'oncourse-edit-stroke-penalty-step-up');
      await tapKey(tester, 'oncourse-edit-stroke-penalty-step-up');
      expect(
          tester.widget<Text>(key('oncourse-edit-stroke-penalty-count')).data,
          '2');
      await tapKey(tester, 'oncourse-edit-stroke-save');
      await settleSheet(tester);
      expect(key('oncourse-edit-stroke-sheet'), findsNothing);

      var shot = await onlyShot(tester);
      expect(shot.clubId, 'putter');
      expect(shot.lieType, 'green');
      expect(shot.puttDistanceYards, 3);
      expect(shot.penaltyStrokes, 2);
      final hole = (await tester.runAsync(
          () async => db.getHoleScore((await db.getActiveRoundId())!, 1)))!;
      expect(hole.penalties, 2);

      await openEdit(tester);
      expect(find.text('Delete stroke and its 2 penalties'), findsOneWidget);
      await tapKey(tester, 'oncourse-edit-stroke-penalty-step-down');
      await tapKey(tester, 'oncourse-edit-stroke-lie-chip-rough');
      expect(key('oncourse-edit-stroke-putt-chip-3'), findsNothing);
      await tapKey(tester, 'oncourse-edit-stroke-save');
      await settleSheet(tester);
      shot = await onlyShot(tester);
      expect(shot.penaltyStrokes, 1);
      expect(shot.puttDistanceYards, isNull);
    });
  });
}
