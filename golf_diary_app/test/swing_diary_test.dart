import 'dart:async';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_diary_app/app_check_config.dart';
import 'package:golf_diary_app/main.dart';
import 'package:golf_diary_app/models/golf_models.dart';
import 'package:golf_diary_app/models/golfer_profile.dart';
import 'package:golf_diary_app/models/diary_context_note.dart';
import 'package:golf_diary_app/screens/fairway_tracker_screen.dart';
import 'package:golf_diary_app/screens/range_drill_screen.dart';
import 'package:golf_diary_app/screens/scorecard_screen.dart';
import 'package:golf_diary_app/screens/home_shell.dart';
import 'package:golf_diary_app/services/diary_model.dart';
import 'package:golf_diary_app/services/local_database_service.dart';
import 'package:golf_diary_app/services/golfer_profile_store.dart';
import 'package:golf_diary_app/services/swing_diary_prompt.dart';
import 'package:golf_diary_app/services/swing_diary_service.dart';
import 'package:golf_diary_app/theme/app_theme.dart';
import 'package:golf_diary_app/widgets/golf_putt_loader.dart';
import 'package:golf_diary_app/widgets/swing_diary_sheet.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

class FakeDiaryModel implements DiaryModel {
  FakeDiaryModel({
    this.available = true,
    this.reply = 'Solid contact.',
    this.hold = false,
    this.beforeReply,
    this.error,
    this.jsonReply,
  });

  @override
  final bool available;
  final String reply;

  /// When true, [generate] waits until [DiaryCancel.cancel] runs.
  final bool hold;

  /// When set, [generate] waits for this future before the first chunk.
  final Future<void>? beforeReply;
  Object? error;
  int calls = 0;
  String? lastPrompt;
  String? lastSystemInstruction;
  String? jsonReply;

  @override
  String get modelName => 'gemini-3.8-flash';

  @override
  String get location => 'global';

  @override
  Stream<String> generate(
    String prompt, {
    String? systemInstruction,
    DiaryCancel? cancel,
  }) async* {
    calls += 1;
    lastPrompt = prompt;
    lastSystemInstruction = systemInstruction;
    if (cancel?.isCancelled == true) throw const DiaryCancelled();
    if (beforeReply != null) await beforeReply;
    if (hold) {
      final gate = Completer<void>();
      cancel?.bindAbort(() {
        if (!gate.isCompleted) gate.complete();
      });
      await gate.future;
      if (cancel?.isCancelled == true) throw const DiaryCancelled();
    }
    if (error != null) throw error!;
    yield reply;
  }

  @override
  Future<String?> generateJson({
    required String prompt,
    required String systemInstruction,
    Schema? responseSchema,
    DiaryCancel? cancel,
  }) async =>
      jsonReply;

  @override
  Future<DiaryJsonReply> generateJsonParts({
    required List<Part> parts,
    required String systemInstruction,
    Schema? responseSchema,
    DiaryCancel? cancel,
  }) async =>
      DiaryJsonReply(text: jsonReply);
}

void main() {
  test('an empty App Check site key does not activate', () {
    expect(shouldActivateAppCheck(isWeb: true, siteKey: ''), isFalse);
    expect(shouldActivateAppCheck(isWeb: true, siteKey: '   '), isFalse);
    expect(shouldActivateAppCheck(isWeb: false, siteKey: kRecaptchaSiteKey),
        isFalse);
    expect(shouldActivateAppCheck(isWeb: true, siteKey: kRecaptchaSiteKey),
        isTrue);
  });

  final db = LocalDatabaseService.instance;

  Future<void> useFreshDatabase() async {
    await LocalDatabaseService.debugClose();
    LocalDatabaseService.debugSetFileName('golf_diary_swing.db');
    await deleteDatabase(join(await getDatabasesPath(), 'golf_diary_swing.db'));
  }

  Future<void> restoreDatabase() async {
    await LocalDatabaseService.debugClose();
    LocalDatabaseService.debugSetFileName('golf_diary.db');
  }

  Future<GolferProfileStore> _storeWithSkillTier(
    WidgetTester tester,
    String tier,
  ) async {
    final store = GolferProfileStore();
    await tester.runAsync(() async {
      await store.refresh();
      await LocalDatabaseService.instance.saveGolferProfile(
        store.profile.copyWith(skillTier: tier),
      );
      await store.refresh();
    });
    return store;
  }

  Future<void> pumpRange(WidgetTester tester, FakeDiaryModel model) async {
    final store = await _storeWithSkillTier(tester, GolferSkillTier.amateur);
    await tester.pumpWidget(MaterialApp(
      theme: buildGolfTheme(),
      home: GolferProfileScope(
        store: store,
        child: RangeDrillScreen(diary: model),
      ),
    ));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
  }

  Future<void> openDiary(WidgetTester tester) async {
    final pinned = find.byKey(const ValueKey('diary-entry-range'));
    if (pinned.evaluate().isEmpty) {
      await tester.tap(find.byKey(const Key('shell-header-overflow-btn')));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.byKey(const ValueKey('diary-entry-range')));
    await tester.tap(find.byKey(const ValueKey('diary-entry-range')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
  }

  Future<void> askDiary(WidgetTester tester,
      [String text = 'Summarize today']) async {
    final field = find.byKey(const ValueKey('diary-composer-field'));
    await tester.ensureVisible(field);
    await tester.enterText(field, text);
    await tester.pump();
    final send = find.byKey(const ValueKey('diary-send-btn'));
    await tester.ensureVisible(send);
    await tester.tap(send);
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
  }

  testWidgets('opt-in dismiss does not call the model', (tester) async {
    tester.view.physicalSize = const Size(1600, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(useFreshDatabase);
    addTearDown(() => tester.runAsync(restoreDatabase));
    final model = FakeDiaryModel();
    await pumpRange(tester, model);

    expect(
        find.byKey(const ValueKey('diary-evaluation-log-btn')), findsNothing);
    await openDiary(tester);
    await tester.tap(find.byKey(const ValueKey('diary-opt-in-dismiss')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(model.calls, 0);
    expect(find.byKey(const ValueKey('diary-opt-in-dismiss')), findsNothing);
  });

  testWidgets(
      'summarize today stores the reply and a follow-up survives restart',
      (tester) async {
    tester.view.physicalSize = const Size(1600, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(useFreshDatabase);
    addTearDown(() => tester.runAsync(restoreDatabase));
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    await tester.runAsync(() async {
      await db.saveRangeDrill(RangeDrillLog(
        id: 'drill_yesterday',
        clubId: 'driver',
        shotCount: 10,
        minYards: 130,
        maxYards: 150,
        avgYards: 140,
        tempoNotes: 'YESTERDAY CUE',
        timestamp: yesterday.millisecondsSinceEpoch,
        drillId: 'rng-drl-tempo-3to1',
      ));
      await db.saveRangeDrill(RangeDrillLog(
        id: 'drill_today',
        clubId: 'driver',
        shotCount: 10,
        minYards: 150,
        maxYards: 170,
        avgYards: 160,
        tempoNotes: 'TODAY CUE',
        timestamp: DateTime.now().millisecondsSinceEpoch,
        drillId: 'rng-drl-tempo-3to1',
      ));
    });

    final model = FakeDiaryModel();
    await pumpRange(tester, model);
    await openDiary(tester);
    await tester.tap(find.byKey(const ValueKey('diary-opt-in-continue')));
    await tester.pump();
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();

    expect(
        find.byKey(const ValueKey('diary-summarize-today-btn')), findsNothing);
    expect(find.byKey(const ValueKey('diary-save-note-btn')), findsNothing);
    expect(find.byKey(const ValueKey('diary-eval-debug')), findsNothing);
    final composer = tester
        .widget<TextField>(find.byKey(const ValueKey('diary-composer-field')));
    expect(composer.minLines, 1);
    expect(composer.maxLines, greaterThan(1));
    expect(composer.keyboardType, TextInputType.multiline);

    await askDiary(tester);

    expect(model.calls, 1);
    expect(model.lastSystemInstruction, contains('Golf Biomechanics Coach'));
    expect(model.lastSystemInstruction, contains('Caddie Check-In'));
    expect(model.lastPrompt, contains('Current bag (SQLite):'));
    expect(model.lastPrompt, contains('YESTERDAY CUE'));
    expect(model.lastPrompt, contains('TODAY CUE'));
    expect(model.lastPrompt, contains('3:1 Tour Tempo Rhythm'));
    expect(find.text('Solid contact.'), findsOneWidget);
    expect(find.byKey(const ValueKey('diary-eval-debug')), findsNothing);
    final evaluations =
        await tester.runAsync(() => SwingDiaryService().listEvaluations());
    expect(evaluations!.where((row) => row.kind == 'evaluation').length, 1);
    expect(evaluations.singleWhere((row) => row.kind == 'evaluation').content,
        'Solid contact.');
    expect(evaluations.where((row) => row.kind == 'periodic_summary'), isEmpty);

    await askDiary(tester, 'How was the face?');
    expect(model.calls, 2);
    expect(find.text('How was the face?'), findsOneWidget);
    Navigator.of(tester.element(find.byType(SwingDiarySheet))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await pumpRange(tester, model);
    await openDiary(tester);
    expect(find.byKey(const ValueKey('diary-opt-in-continue')), findsNothing);
    expect(find.text('How was the face?'), findsOneWidget);
    expect(find.text('Solid contact.'), findsWidgets);
  });

  testWidgets('offline diary disables send and the log does not call the model',
      (tester) async {
    tester.view.physicalSize = const Size(1600, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(useFreshDatabase);
    addTearDown(() => tester.runAsync(restoreDatabase));
    await tester.runAsync(() async {
      await SwingDiaryService().setOptedIn(true);
      final database = await db.database;
      final now = DateTime.now().millisecondsSinceEpoch;
      await database.insert('range_evaluations', {
        'id': 'eval_seed',
        'kind': 'evaluation',
        'session_id': null,
        'session_date': '2026-11-11',
        'content': 'Saved evaluation text',
        'prompt_tokens': 12,
        'covered_through_ms': null,
        'referenced_drill_ids_json': '[]',
        'referenced_club_ids_json': '[]',
        'timestamp': now,
        'is_synced': 0,
        'updated_at_ms': now,
        'deleted': 0,
      });
      await database.insert('range_evaluations', {
        'id': 'sum_seed',
        'kind': 'periodic_summary',
        'session_id': null,
        'session_date': '2026-11-01',
        'content': 'Saved brief text',
        'prompt_tokens': 40,
        'covered_through_ms': now - 1000,
        'referenced_drill_ids_json': '[]',
        'referenced_club_ids_json': '[]',
        'timestamp': now - 1000,
        'is_synced': 0,
        'updated_at_ms': now,
        'deleted': 0,
      });
    });

    final model = FakeDiaryModel(available: false);
    await pumpRange(tester, model);
    expect(
        find.byKey(const ValueKey('diary-evaluation-log-btn')), findsNothing);

    await tester.runAsync(() async {
      await LocalDatabaseService.instance.saveGolferProfile(
        const GolferProfile(onboardingCompleted: 1),
      );
    });
    await tester.pumpWidget(
        MaterialApp(theme: buildGolfTheme(), home: const GolfDiaryApp()));
    for (var i = 0; i < 40; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      if (find.byKey(const ValueKey('shell-nav-bar')).evaluate().isNotEmpty) {
        break;
      }
    }
    expect(find.byKey(const ValueKey('shell-tab-range')), findsOneWidget);
    expect(
        find.byKey(const ValueKey('diary-evaluation-log-btn')), findsNothing);

    await pumpRange(tester, model);
    await openDiary(tester);
    expect(
      find.textContaining('stay on this phone'),
      findsOneWidget,
    );
    final send =
        tester.widget<IconButton>(find.byKey(const ValueKey('diary-send-btn')));
    expect(send.onPressed, isNull);
    expect(
        find.byKey(const ValueKey('diary-summarize-today-btn')), findsNothing);
    expect(find.byKey(const ValueKey('diary-save-note-btn')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('diary-evaluation-log-btn')));
    await tester.pump();
    expect(find.text('Saved evaluation text'), findsOneWidget);
    expect(find.text('Progress brief'), findsOneWidget);
    expect(find.text('Saved brief text'), findsOneWidget);
    expect(model.calls, 0);
  });

  testWidgets('an empty evaluation log says so', (tester) async {
    tester.view.physicalSize = const Size(1600, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(useFreshDatabase);
    addTearDown(() => tester.runAsync(restoreDatabase));
    await tester.runAsync(() => SwingDiaryService().setOptedIn(true));
    final model = FakeDiaryModel();
    await pumpRange(tester, model);
    await openDiary(tester);
    await tester.tap(find.byKey(const ValueKey('diary-evaluation-log-btn')));
    await tester.pump();
    expect(find.text('No evaluations yet.'), findsOneWidget);
    expect(model.calls, 0);
  });

  Future<void> seedTodayDrill() async {
    await SwingDiaryService().setOptedIn(true);
    await db.saveRangeDrill(RangeDrillLog(
      id: 'drill_today',
      clubId: 'driver',
      shotCount: 10,
      minYards: 150,
      maxYards: 170,
      avgYards: 160,
      tempoNotes: 'TODAY CUE',
      timestamp: DateTime.now().millisecondsSinceEpoch,
    ));
  }

  testWidgets(
      'cancel leaves no evaluation while the send button shows a loader',
      (tester) async {
    tester.view.physicalSize = const Size(1600, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(useFreshDatabase);
    addTearDown(() => tester.runAsync(restoreDatabase));
    await tester.runAsync(seedTodayDrill);
    final model = FakeDiaryModel(hold: true);
    await pumpRange(tester, model);
    await openDiary(tester);

    await askDiary(tester);
    expect(find.byKey(const ValueKey('diary-send-busy')), findsOneWidget);
    expect(find.byKey(const ValueKey('diary-golf-loader')), findsOneWidget);
    expect(find.byType(GolfPuttLoader), findsNWidgets(2));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byKey(const ValueKey('diary-eval-debug')), findsNothing);
    expect(find.text('Waiting for Vertex'), findsNothing);
    expect(find.byKey(const ValueKey('diary-eval-cancel')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('diary-eval-cancel')));
    await tester.pump();
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();

    expect(find.byKey(const ValueKey('diary-send-busy')), findsNothing);
    expect(find.byKey(const ValueKey('diary-golf-loader')), findsNothing);
    expect(find.textContaining('phase='), findsNothing);
    final evaluations =
        await tester.runAsync(() => SwingDiaryService().listEvaluations());
    expect(evaluations!.where((row) => row.kind == 'evaluation'), isEmpty);
    final send =
        tester.widget<IconButton>(find.byKey(const ValueKey('diary-send-btn')));
    expect(send.onPressed, isNotNull);
  });

  testWidgets('send uses the coach persona saved in Settings', (tester) async {
    tester.view.physicalSize = const Size(1600, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues(
        {'swing_diary_coach_persona': 'golf-buddy'});
    addTearDown(() => SharedPreferences.setMockInitialValues({}));
    await tester.runAsync(useFreshDatabase);
    addTearDown(() => tester.runAsync(restoreDatabase));
    await tester.runAsync(seedTodayDrill);
    final model = FakeDiaryModel();
    await pumpRange(tester, model);
    await openDiary(tester);

    await askDiary(tester);

    expect(model.calls, 1);
    expect(model.lastSystemInstruction, contains('playing partner'));
    expect(model.lastSystemInstruction, contains(kCoachCorePrompt.trim()));
    expect(model.lastSystemInstruction,
        isNot(contains('like a trusted Tour caddie combined')));
  });

  testWidgets('a failed evaluation can be tried again', (tester) async {
    tester.view.physicalSize = const Size(1600, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(useFreshDatabase);
    addTearDown(() => tester.runAsync(restoreDatabase));
    await tester.runAsync(seedTodayDrill);
    final model = FakeDiaryModel(error: StateError('vertex down'));
    await pumpRange(tester, model);
    await openDiary(tester);

    await askDiary(tester);

    expect(find.text("Couldn't get a reply."), findsOneWidget);
    expect(find.textContaining('phase='), findsNothing);
    expect(find.byKey(const ValueKey('diary-eval-retry')), findsOneWidget);
    final evaluations =
        await tester.runAsync(() => SwingDiaryService().listEvaluations());
    expect(evaluations!.where((row) => row.kind == 'evaluation'), isEmpty);

    model.error = null;
    await tester.tap(find.byKey(const ValueKey('diary-eval-retry')));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();

    expect(model.calls, 2);
    expect(find.text('Solid contact.'), findsOneWidget);
    expect(find.textContaining('phase='), findsNothing);
    final saved =
        await tester.runAsync(() => SwingDiaryService().listEvaluations());
    expect(saved!.where((row) => row.kind == 'evaluation').length, 1);
    expect(find.byKey(const ValueKey('diary-send-busy')), findsNothing);
    expect(find.byKey(const ValueKey('diary-eval-retry')), findsNothing);
  });

  testWidgets('renders structured Markdown tables, headings, and flow diagrams',
      (tester) async {
    tester.view.physicalSize = const Size(1600, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(useFreshDatabase);
    addTearDown(() => tester.runAsync(restoreDatabase));
    await tester.runAsync(seedTodayDrill);

    const structuredReply = '''
## Diary Anchor Blueprint
1-2-3 Backswing ──► Left-Foot Bump ──► Passive Drop

| Club | Fault | Fix |
| --- | --- | --- |
| 5-Wood | Scooped upward | Sternum centered, turf brush |

- Soft grip 3/10 to protect thoracic spine
''';
    final model = FakeDiaryModel(reply: structuredReply);
    await pumpRange(tester, model);
    await openDiary(tester);

    await askDiary(tester);

    expect(find.text('Diary Anchor Blueprint'), findsOneWidget);
    expect(find.textContaining('──►'), findsOneWidget);
    expect(find.byType(Table), findsOneWidget);
    expect(find.text('Sternum centered, turf brush'), findsOneWidget);
  });

  testWidgets(
      'a lead-in chip fills the composer and a saved baseline reaches the model',
      (tester) async {
    tester.view.physicalSize = const Size(1600, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(useFreshDatabase);
    addTearDown(() => tester.runAsync(restoreDatabase));
    await tester.runAsync(seedTodayDrill);
    final model = FakeDiaryModel();
    await pumpRange(tester, model);
    await openDiary(tester);

    final chip = find.byKey(const ValueKey('diary-lead-in-chip-physical'));
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pump();
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('diary-composer-field')))
          .controller!
          .text,
      contains('Body / physio watchout: '),
    );

    await tester
        .ensureVisible(find.byKey(const ValueKey('diary-baseline-btn')));
    await tester.tap(find.byKey(const ValueKey('diary-baseline-btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(
      find.byKey(const ValueKey('baseline-physical-field')),
      'Heel pain on hard turf',
    );
    await tester.tap(find.byKey(const ValueKey('baseline-save-btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();

    await askDiary(tester);
    expect(model.lastSystemInstruction, contains('Heel pain on hard turf'));
    expect(
        model.lastSystemInstruction, isNot(contains('physical constraints')));
  });

  testWidgets('a saved evaluation distills new golfer notes into the baseline',
      (tester) async {
    tester.view.physicalSize = const Size(1600, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(useFreshDatabase);
    addTearDown(() => tester.runAsync(restoreDatabase));
    await tester.runAsync(seedTodayDrill);
    final model = FakeDiaryModel(
      jsonReply:
          '{"equipmentNotes":"","swingAnchors":"3:1 tempo from the cue","physicalConstraints":"","trainingEnvironment":"","changedSummary":"Kept the tempo cue"}',
    );
    await pumpRange(tester, model);
    await openDiary(tester);
    await askDiary(tester);

    expect(
        find.byKey(const ValueKey('diary-baseline-updated')), findsOneWidget);
    expect(find.text('Kept the tempo cue'), findsOneWidget);
    final profile = await tester
        .runAsync(() => LocalDatabaseService.instance.getGolferProfile());
    expect(profile!.swingAnchors, '3:1 tempo from the cue');
    expect(profile.distilledThroughMs, greaterThan(0));
  });

  testWidgets('on-course entry shows the same thread as range', (tester) async {
    tester.view.physicalSize = const Size(1600, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(useFreshDatabase);
    addTearDown(() => tester.runAsync(restoreDatabase));
    final diaryStore = SwingDiaryService();
    await tester.runAsync(() => diaryStore.appendContextNote(
          content: 'Range legs felt heavy.',
          source: DiaryContextSource.range,
        ));
    final model = FakeDiaryModel();
    final profileStore =
        await _storeWithSkillTier(tester, GolferSkillTier.amateur);
    await tester.pumpWidget(MaterialApp(
      theme: buildGolfTheme(),
      home: GolferProfileScope(
        store: profileStore,
        child: FairwayTrackerScreen(diary: model),
      ),
    ));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('diary-entry-on-course')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Range legs felt heavy.'), findsOneWidget);
    Navigator.of(tester.element(find.byType(SwingDiarySheet))).pop();
    await tester.pump();
  });

  testWidgets('opt-in dismiss on scorecard entry never calls the model',
      (tester) async {
    tester.view.physicalSize = const Size(1600, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(useFreshDatabase);
    addTearDown(() => tester.runAsync(restoreDatabase));
    final model = FakeDiaryModel();
    final profileStore =
        await _storeWithSkillTier(tester, GolferSkillTier.amateur);
    await tester.pumpWidget(MaterialApp(
      theme: buildGolfTheme(),
      home: GolferProfileScope(
        store: profileStore,
        child: ScorecardScreen(diary: model),
      ),
    ));
    await tester.pump();
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('diary-entry-scorecard')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    await tester
        .ensureVisible(find.byKey(const ValueKey('diary-opt-in-dismiss')));
    await tester.tap(find.byKey(const ValueKey('diary-opt-in-dismiss')));
    await tester.pump();
    expect(model.calls, 0);
  });

  testWidgets('on-course note is included when Vertex is asked from range',
      (tester) async {
    tester.view.physicalSize = const Size(1600, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(useFreshDatabase);
    addTearDown(() => tester.runAsync(restoreDatabase));
    await tester.runAsync(seedTodayDrill);
    final store = SwingDiaryService();
    await tester.runAsync(() => store.appendContextNote(
          content: 'Back nine felt loose.',
          source: DiaryContextSource.onCourse,
        ));
    final model = FakeDiaryModel();
    await pumpRange(tester, model);
    await openDiary(tester);
    await askDiary(tester);
    expect(model.lastPrompt, contains('Back nine felt loose.'));
  });

  Future<void> seedThread(int count) async {
    final database = await db.database;
    final batch = database.batch();
    for (var i = 0; i < count; i++) {
      batch.insert('swing_diary_messages', {
        'id': 'm${i.toString().padLeft(3, '0')}',
        'role': i.isEven ? 'user' : 'model',
        'content': 'msg-$i',
        'timestamp': 1700000000000 + i,
        'is_synced': 0,
        'updated_at_ms': 1,
        'deleted': 0,
      });
    }
    await batch.commit(noResult: true);
  }

  ScrollableState threadScroll(WidgetTester tester) {
    return tester.state<ScrollableState>(find.descendant(
      of: find.byType(SingleChildScrollView),
      matching: find.byType(Scrollable),
    ));
  }

  Future<void> pumpDiarySheet(WidgetTester tester, FakeDiaryModel model) async {
    await tester.pumpWidget(MaterialApp(
      theme: buildGolfTheme(),
      home: Scaffold(
        body: SwingDiarySheet(diary: model, store: SwingDiaryService()),
      ),
    ));
    await tester.pump();
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('diary pages stay chronological and move older from the cursor',
      (tester) async {
    await tester.runAsync(useFreshDatabase);
    addTearDown(() => tester.runAsync(restoreDatabase));
    final store = SwingDiaryService();
    final database = await tester.runAsync(() => db.database);
    await tester.runAsync(() async {
      await database!.insert('swing_diary_messages', {
        'id': 'b',
        'role': 'user',
        'content': 'second',
        'timestamp': 5,
        'is_synced': 0,
        'updated_at_ms': 1,
        'deleted': 0,
      });
      await database.insert('swing_diary_messages', {
        'id': 'a',
        'role': 'user',
        'content': 'first-tied',
        'timestamp': 5,
        'is_synced': 0,
        'updated_at_ms': 1,
        'deleted': 0,
      });
      await database.insert('swing_diary_messages', {
        'id': 'c',
        'role': 'model',
        'content': 'newest',
        'timestamp': 6,
        'is_synced': 0,
        'updated_at_ms': 1,
        'deleted': 0,
      });
    });

    final latest = await tester.runAsync(() => store.listMessagePage(limit: 2));
    expect(latest!.hasOlder, isTrue);
    expect(latest.messages.map((m) => m.id).toList(), ['b', 'c']);

    final older = await tester.runAsync(() => store.listMessagePage(
          limit: 2,
          beforeTimestamp: latest.messages.first.timestamp,
          beforeId: latest.messages.first.id,
        ));
    expect(older!.hasOlder, isFalse);
    expect(older.messages.map((m) => m.id).toList(), ['a']);

    final after = await tester
        .runAsync(() => store.listMessagesAfter(timestamp: 5, id: 'b'));
    expect(after!.map((m) => m.id).toList(), ['c']);
    final all = await tester.runAsync(() => store.listMessages());
    expect(all!.map((m) => m.id).toList(), ['a', 'b', 'c']);
  });

  testWidgets('diary opens on the latest post and prepends older pages',
      (tester) async {
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(useFreshDatabase);
    addTearDown(() => tester.runAsync(restoreDatabase));
    await tester.runAsync(() async {
      await SwingDiaryService().setOptedIn(true);
      await seedThread(45);
    });

    await pumpDiarySheet(tester, FakeDiaryModel());
    final scroll = threadScroll(tester);
    expect(scroll.position.pixels, closeTo(scroll.position.maxScrollExtent, 1));
    expect(find.text('msg-44'), findsOneWidget);
    expect(find.text('msg-0'), findsNothing);
    expect(find.byKey(const ValueKey('diary-history-loader')), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('msg-20')).dy,
      lessThan(tester.getTopLeft(find.text('msg-44')).dy),
    );

    final viewportTop =
        tester.getTopLeft(find.byType(SingleChildScrollView)).dy;
    scroll.position.jumpTo(0);
    await tester.pump();
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    await tester.pump();

    expect(find.text('msg-0'), findsOneWidget);
    expect(find.byKey(const ValueKey('diary-history-loader')), findsNothing);
    // Prepend keeps the previous top row (msg-15) on screen instead of
    // jumping to the newly loaded first post. The value is the text inside
    // the tile, so it sits a little below the scroll view's top edge.
    expect(
      tester.getTopLeft(find.text('msg-15')).dy - viewportTop,
      lessThan(140),
    );
    expect(scroll.position.pixels, greaterThan(200));
    expect(
      tester.getTopLeft(find.text('msg-0')).dy,
      lessThan(tester.getTopLeft(find.text('msg-15')).dy),
    );
    expect(
        scroll.position.pixels, lessThan(scroll.position.maxScrollExtent - 80));
  });

  testWidgets('a reply pins to the bottom only when the latest post is visible',
      (tester) async {
    tester.view.physicalSize = const Size(400, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(useFreshDatabase);
    addTearDown(() => tester.runAsync(restoreDatabase));
    await tester.runAsync(() async {
      await SwingDiaryService().setOptedIn(true);
      await seedThread(kDiaryThreadPageSize);
    });

    final gate = Completer<void>();
    final model = FakeDiaryModel(beforeReply: gate.future);
    await pumpDiarySheet(tester, model);
    final scroll = threadScroll(tester);
    expect(scroll.position.pixels, closeTo(scroll.position.maxScrollExtent, 1));

    scroll.position.jumpTo(120);
    await tester.pump();
    final parked = scroll.position.pixels;

    await tester.enterText(
      find.byKey(const ValueKey('diary-composer-field')),
      'Keep my place',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('diary-send-btn')));
    await tester.pump();
    expect(scroll.position.pixels, closeTo(parked, 1));

    gate.complete();
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    await tester.pump();
    await tester.pump();
    expect(find.text('Keep my place'), findsOneWidget);
    expect(find.text('Solid contact.'), findsOneWidget);
    expect(scroll.position.pixels, closeTo(parked, 1));
    expect(
        scroll.position.pixels, lessThan(scroll.position.maxScrollExtent - 80));

    scroll.position.jumpTo(scroll.position.maxScrollExtent);
    await tester.pump();
    await tester.enterText(
      find.byKey(const ValueKey('diary-composer-field')),
      'Follow me',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('diary-send-btn')));
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
    await tester.pump();
    await tester.pump();
    expect(find.text('Follow me'), findsOneWidget);
    expect(
      scroll.position.pixels,
      closeTo(scroll.position.maxScrollExtent, 1),
    );
  });

  testWidgets('save and evaluate posts the range session into the diary once',
      (tester) async {
    tester.view.physicalSize = const Size(1600, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues(
        {'swing_diary_coach_persona': 'golf-buddy'});
    addTearDown(() => SharedPreferences.setMockInitialValues({}));
    await tester.runAsync(useFreshDatabase);
    addTearDown(() => tester.runAsync(restoreDatabase));
    await tester.runAsync(() => SwingDiaryService().setOptedIn(true));
    final release = Completer<void>();
    final model = FakeDiaryModel(beforeReply: release.future);
    await pumpRange(tester, model);

    await tester.enterText(
        find.byKey(const ValueKey('range-usual-yards-field')), '220');
    final save = find.text('Save Drill Session');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();

    final note = find.byKey(const ValueKey('range-session-note-field'));
    await tester.ensureVisible(note);
    await tester.enterText(note, 'Felt smooth');
    final evaluate =
        find.byKey(const ValueKey('range-save-evaluate-session-btn'));
    await tester.ensureVisible(evaluate);
    await tester.tap(evaluate);

    var sawLoader = false;
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      if (find.byKey(const ValueKey('diary-golf-loader')).evaluate().isNotEmpty) {
        sawLoader = true;
        break;
      }
    }
    if (!release.isCompleted) release.complete();
    expect(sawLoader, isTrue);
    expect(find.text(kLastRangeSessionQuestion), findsOneWidget);
    expect(find.byKey(const ValueKey('diary-send-busy')), findsOneWidget);
    expect(find.text('Swing diary'), findsOneWidget);

    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      if (find.text('Solid contact.').evaluate().isNotEmpty) break;
    }
    expect(find.text('Solid contact.'), findsOneWidget);
    expect(model.calls, 1);
    expect(model.lastSystemInstruction, contains('fellow-amateur'));
    expect(model.lastPrompt, contains('Felt smooth'));
    expect(model.lastPrompt, contains('Saved range session to review:'));
    expect(
      model.lastPrompt!.split(kLastRangeSessionQuestion).length - 1,
      1,
    );

    final sessions = await tester.runAsync(() => db.listRangeSessions());
    final evaluations =
        await tester.runAsync(() => SwingDiaryService().listEvaluations());
    final evaluation =
        evaluations!.singleWhere((row) => row.kind == 'evaluation');
    expect(evaluation.sessionId, sessions!.single.id);
    expect(evaluation.content, 'Solid contact.');
    expect(
      await tester.runAsync(() =>
          SwingDiaryService().postRangeSessionQuestion(sessions.single.id)),
      isFalse,
    );
    final messages =
        await tester.runAsync(() => SwingDiaryService().listMessages());
    expect(
      messages!.where((message) => message.content == kLastRangeSessionQuestion),
      hasLength(1),
    );

    Navigator.of(tester.element(find.text('Swing diary')), rootNavigator: true)
        .pop();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)));
    expect(find.text('Swing diary'), findsNothing);
    for (final messenger in tester.stateList<ScaffoldMessengerState>(
        find.byType(ScaffoldMessenger))) {
      messenger.hideCurrentSnackBar();
      messenger.clearSnackBars();
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));

    await tester.ensureVisible(evaluate);
    await tester.tap(evaluate);
    await tester.pump();
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.pump();
    expect(find.text(kEmptyRangeSessionMessage), findsOneWidget);
    expect(model.calls, 1);
    expect(find.text('Swing diary'), findsNothing);
  });

  testWidgets('home shell keeps four tabs without a diary tab', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: buildGolfTheme(),
      home: const HomeShell(),
    ));
    await tester.pump();
    expect(find.byKey(const ValueKey('shell-nav-bar')), findsOneWidget);
    expect(find.byKey(const ValueKey('shell-tab-bag')), findsOneWidget);
    expect(find.byKey(const ValueKey('shell-tab-range')), findsOneWidget);
    expect(find.byKey(const ValueKey('shell-tab-oncourse')), findsOneWidget);
    expect(find.byKey(const ValueKey('shell-tab-scorecard')), findsOneWidget);
    expect(find.text('Diary'), findsNothing);
  });
}
