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
  const dbName = 'golf_diary_on_course_stroke_penalty.db';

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

  testWidgets('penalties go on the last stroke and show on its row',
      (tester) async {
    await pumpCourse(tester);
    await selectSimulator(tester);
    await simStroke(tester, '220');
    expect(find.text('Penalty · stroke 1'), findsOneWidget);
    final up = key('oncourse-penalty-step-up');
    await tester.ensureVisible(up);
    await tester.pump();
    await tester.tap(up);
    await idle(tester);
    await tester.tap(up);
    await idle(tester);
    expect(tester.widget<Text>(key('oncourse-penalty-count')).data, '2');
    expect(find.textContaining('+2 pen'), findsOneWidget);

    final db = LocalDatabaseService.instance;
    final shot = (await tester.runAsync(
            () async => db.getShotsForHole((await db.getActiveRoundId())!, 1)))!
        .single;
    expect(shot.penaltyStrokes, 2);

    await selectFairway(tester);
    await idle(tester);
    expect(tester.widget<FwyRailTile>(key('oncourse-rail-penalty')).label,
        'Pen · S1');
    expect(key('oncourse-track-penalty-1'), findsOneWidget);
    expect(key('oncourse-lie-chip-penalty'), findsNothing);
  });
}
