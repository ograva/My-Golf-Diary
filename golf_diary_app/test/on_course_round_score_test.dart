import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_diary_app/models/scoring_format.dart';
import 'package:golf_diary_app/screens/fairway_tracker_screen.dart';
import 'package:golf_diary_app/services/local_database_service.dart';
import 'package:golf_diary_app/theme/app_theme.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'support/on_course_test_helpers.dart';

void main() {
  const dbName = 'golf_diary_on_course_round_score.db';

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

  Future<void> pumpCourse(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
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

  String textOf(WidgetTester tester, String k) {
    final widget = tester.widget(key(k));
    if (widget is Text) return widget.data!;
    return tester
        .widget<Text>(find.descendant(of: key(k), matching: find.byType(Text)))
        .data!;
  }

  testWidgets(
      'SIM: Out counts the hole in progress and the hole chip shows '
      'gross, then the score name after finishing', (tester) async {
    await pumpCourse(tester, const Size(800, 1600));
    await selectSimulator(tester);
    expect(key('oncourse-round-out'), findsNothing);
    expect(key('oncourse-hole-gross'), findsNothing);

    await simStroke(tester, '240');
    expect(textOf(tester, 'oncourse-round-out'), ' · Out 1');
    expect(textOf(tester, 'oncourse-hole-gross'), '1');
    expect(key('oncourse-round-in'), findsNothing);

    await simStroke(tester, '120');
    expect(textOf(tester, 'oncourse-round-out'), ' · Out 2');
    expect(textOf(tester, 'oncourse-hole-gross'), '2');

    // Finish adds the holing putt: 3 on a par 4.
    await simFinish(tester);
    expect(find.text('Hole 2'), findsOneWidget);
    expect(textOf(tester, 'oncourse-round-out'), ' · Out 3');
    expect(key('oncourse-hole-gross'), findsNothing);
    expect(key('oncourse-hole-result'), findsNothing);

    await tester.tap(find.byKey(const Key('on-course-hole-previous')));
    await idle(tester);
    expect(textOf(tester, 'oncourse-hole-result'), 'Birdie');
    expect(key('oncourse-hole-gross'), findsNothing);
  });

  testWidgets('points formats show hole points next to the score name',
      (tester) async {
    await pumpCourse(tester, const Size(800, 1600));
    await selectSimulator(tester);
    await simStroke(tester, '240');
    final db = LocalDatabaseService.instance;
    await tester.runAsync(() async {
      final id = (await db.getActiveRoundId())!;
      final settings = await db.getRoundFormat(id);
      await db.saveRoundFormat(settings.copyWith(format: ScoringFormat.molave));
    });
    await simStroke(tester, '120');
    await simFinish(tester);
    await tester.tap(find.byKey(const Key('on-course-hole-previous')));
    await idle(tester);
    expect(textOf(tester, 'oncourse-hole-result'), 'Birdie · 4 pts');

    await tester.runAsync(() async {
      final id = (await db.getActiveRoundId())!;
      final settings = await db.getRoundFormat(id);
      await db
          .saveRoundFormat(settings.copyWith(format: ScoringFormat.system36));
    });
    await tester.tap(find.byKey(const Key('on-course-hole-next')));
    await idle(tester);
    await tester.tap(find.byKey(const Key('on-course-hole-previous')));
    await idle(tester);
    expect(textOf(tester, 'oncourse-hole-result'), 'Birdie · 2 pts');
  });

  testWidgets('back nine adds In; Out keeps the front nine', (tester) async {
    await pumpCourse(tester, const Size(800, 1600));
    await selectSimulator(tester);
    for (var hole = 1; hole <= 9; hole++) {
      await simFinish(tester);
    }
    expect(find.text('Hole 10'), findsOneWidget);
    // Nine holes with only the holing putt: 1 each.
    expect(textOf(tester, 'oncourse-round-out'), ' · Out 9');
    expect(key('oncourse-round-in'), findsNothing);

    await simStroke(tester, '200');
    expect(textOf(tester, 'oncourse-round-in'), ' · In 1');
    expect(textOf(tester, 'oncourse-round-out'), ' · Out 9');
  });

  testWidgets(
      'FWY: header shows Out next to the course meta and a finished '
      'hole shows +/- when the name does not fit', (tester) async {
    await pumpCourse(tester, const Size(800, 2600));
    await selectSimulator(tester);
    for (var i = 1; i <= 5; i++) {
      await simStroke(tester, '50');
      expect(textOf(tester, 'oncourse-hole-gross'), '$i');
    }
    await simFinish(tester);
    await selectFairway(tester);
    tester.view.physicalSize = const Size(360, 740);
    await tester.pump();
    await idle(tester);
    expect(textOf(tester, 'oncourse-round-out'), ' · Out 6');
    expect(tester.takeException(), isNull, reason: 'hole 2');

    await tester.tap(find.byKey(const Key('on-course-hole-previous')));
    await idle(tester);
    // Double bogey does not fit beside the stand-in yards at 360 wide.
    expect(textOf(tester, 'oncourse-hole-result'), '+2');
    expect(tester.takeException(), isNull);
  });
}
