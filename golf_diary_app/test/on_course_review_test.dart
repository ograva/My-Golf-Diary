import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_diary_app/screens/fairway_tracker_screen.dart';
import 'package:golf_diary_app/services/local_database_service.dart';
import 'package:golf_diary_app/theme/app_theme.dart';
import 'package:golf_diary_app/widgets/fwy_overlays.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'support/on_course_test_helpers.dart';

void main() {
  const dbName = 'golf_diary_on_course_review.db';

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
    tester.view.physicalSize = const Size(800, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        theme: buildGolfTheme(), home: const FairwayTrackerScreen()));
    for (var i = 0; i < 20; i++) {
      await idle(tester, 100);
      if (find.text('Driver').evaluate().isNotEmpty) return;
    }
    fail('On Course did not load the bag');
  }

  Future<void> simStroke(WidgetTester tester, String yards) async {
    await tester.enterText(key('oncourse-sim-yards-field'), yards);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 300));
    final record = key('oncourse-record-shot-btn');
    await tester.ensureVisible(record);
    await tester.pump();
    await tester.tap(record);
    await idle(tester, 500);
  }

  Future<void> simFinish(WidgetTester tester) async {
    final finish = key('oncourse-finish-hole-btn');
    await tester.ensureVisible(finish);
    await tester.pump();
    await tester.tap(finish);
    await idle(tester, 600);
  }

  /// Hole 1: two strokes and the holing putt, then the round is on hole 2.
  Future<void> playHoleOne(WidgetTester tester) async {
    await pumpCourse(tester);
    await selectSimulator(tester);
    await simStroke(tester, '240');
    await simStroke(tester, '120');
    await simFinish(tester);
    expect(find.text('Hole 2'), findsOneWidget);
    await selectFairway(tester);
    await idle(tester);
  }

  testWidgets('a finished hole shows its full track and is read-only',
      (tester) async {
    await playHoleOne(tester);
    expect(key('oncourse-review-banner'), findsNothing);

    await tester.tap(find.byKey(const Key('on-course-hole-previous')));
    await idle(tester);
    expect(find.text('Hole 1'), findsOneWidget);
    for (final n in [1, 2, 3]) {
      expect(key('oncourse-track-stroke-$n'), findsOneWidget);
    }
    expect(key('oncourse-review-banner'), findsOneWidget);
    expect(key('oncourse-record-shot-btn'), findsNothing);
    expect(key('oncourse-back-to-play-btn'), findsOneWidget);
    expect(key('oncourse-standin-yards'), findsNothing);
    final club = tester.widget<FwyRailTile>(key('oncourse-club-summary'));
    expect(club.onTap, isNull);
    final pen = tester.widget<FwyRailTile>(key('oncourse-rail-penalty'));
    expect(pen.onTap, isNull);
    final par = tester.widget<ActionChip>(key('oncourse-par-summary'));
    expect(par.onPressed, isNull);

    await tester.tap(key('oncourse-back-to-play-btn'));
    await idle(tester);
    expect(find.text('Hole 2'), findsOneWidget);
    expect(key('oncourse-record-shot-btn'), findsOneWidget);
    expect(key('oncourse-review-banner'), findsNothing);
  });

  testWidgets('deleting the holing stroke reopens the hole', (tester) async {
    await playHoleOne(tester);
    await tester.tap(find.byKey(const Key('on-course-hole-previous')));
    await idle(tester);

    await tester.tap(key('oncourse-shots-peek'));
    await settleSheet(tester);
    expect(key('oncourse-shot-row-3-finish'), findsOneWidget);
    expect(tester.widget<ListTile>(key('oncourse-shot-row-1')).onTap, isNull);

    await tester.tap(key('oncourse-shot-row-3'));
    await settleSheet(tester);
    await tester.tap(key('oncourse-delete-finish-stroke'));
    await idle(tester, 600);

    expect(find.text('Hole 1'), findsOneWidget);
    expect(key('oncourse-review-banner'), findsNothing);
    expect(key('oncourse-record-shot-btn'), findsOneWidget);
    expect(key('oncourse-track-stroke-3'), findsNothing);
    final club = tester.widget<FwyRailTile>(key('oncourse-club-summary'));
    expect(club.onTap, isNotNull);
  });
}
