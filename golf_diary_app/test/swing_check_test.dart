import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golf_diary_app/range/swing_check_art.dart';
import 'package:golf_diary_app/range/swing_check_mp4.dart';
import 'package:golf_diary_app/range/swing_check_plan.dart';
import 'package:golf_diary_app/screens/range_drill_screen.dart';
import 'package:golf_diary_app/screens/swing_check_screen.dart';
import 'package:golf_diary_app/services/account_session.dart';
import 'package:golf_diary_app/services/diary_model.dart';
import 'package:golf_diary_app/services/local_database_service.dart';
import 'package:golf_diary_app/services/swing_check_prompt.dart';
import 'package:golf_diary_app/services/swing_check_quota.dart';
import 'package:golf_diary_app/services/swing_check_run.dart';
import 'package:golf_diary_app/services/swing_check_store.dart';
import 'package:golf_diary_app/services/swing_diary_service.dart';
import 'package:golf_diary_app/theme/app_theme.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class _PartsModel implements DiaryModel {
  _PartsModel(this.json);

  final String json;
  List<Part>? parts;
  int calls = 0;
  Object? error;

  @override
  bool get available => true;

  @override
  String get modelName => 'gemini-3.8-flash';

  @override
  String get location => 'global';

  @override
  Stream<String> generate(
    String prompt, {
    String? systemInstruction,
    DiaryCancel? cancel,
  }) =>
      const Stream.empty();

  @override
  Future<String?> generateJson({
    required String prompt,
    required String systemInstruction,
    Schema? responseSchema,
    DiaryCancel? cancel,
  }) async =>
      null;

  @override
  Future<DiaryJsonReply> generateJsonParts({
    required List<Part> parts,
    required String systemInstruction,
    Schema? responseSchema,
    DiaryCancel? cancel,
  }) async {
    calls += 1;
    this.parts = parts;
    if (cancel?.isCancelled == true) throw const DiaryCancelled();
    if (error != null) throw error!;
    return DiaryJsonReply(text: json, promptTokens: 40);
  }
}

void main() {
  const dbName = 'golf_diary_swing_check.db';

  Future<void> freshDb() async {
    await LocalDatabaseService.debugClose();
    LocalDatabaseService.debugSetFileName(dbName);
    await deleteDatabase(join(await getDatabasesPath(), dbName));
  }

  Future<void> restoreDb() async {
    await LocalDatabaseService.debugClose();
    LocalDatabaseService.debugSetFileName('golf_diary.db');
  }

  // Sqflite work in a widget test has to run in tester.runAsync. A shared
  // setUp would sit on the fake async zone and never finish.
  group('swing check logic', () {
    setUp(freshDb);
    tearDown(restoreDb);

  test('guide art slots keep the drop-in file names', () {
    expect(
      kSwingCheckDownTheLineAsset,
      'assets/images/swing_check_down_the_line.png',
    );
    expect(
      kSwingCheckFaceOnAsset,
      'assets/images/swing_check_face_on.png',
    );
  });

  test('frame fit stays inside 854×480 and does not upscale', () {
    final hd = fitSwingCheckFrame(1920, 1080);
    expect(hd.width, lessThanOrEqualTo(854));
    expect(hd.height, lessThanOrEqualTo(480));
    expect(hd.width.isEven, isTrue);
    expect(hd.height.isEven, isTrue);
    expect(fitSwingCheckFrame(320, 240), (width: 320, height: 240));
  });

  test('encode route prefers hardware, then software, then a short mp4', () {
    expect(
      chooseSwingCheckRoute(
        hardwareSupported: true,
        softwareSupported: true,
        sourceBytes: 100,
        durationSeconds: 10,
        avcMp4: true,
      ),
      SwingCheckRoute.hardware,
    );
    expect(
      chooseSwingCheckRoute(
        hardwareSupported: false,
        softwareSupported: true,
        sourceBytes: 100,
        durationSeconds: 40,
        avcMp4: false,
      ),
      SwingCheckRoute.software,
    );
    expect(
      chooseSwingCheckRoute(
        hardwareSupported: false,
        softwareSupported: false,
        sourceBytes: 1000,
        durationSeconds: 20,
        avcMp4: true,
      ),
      SwingCheckRoute.passthrough,
    );
    expect(
      chooseSwingCheckRoute(
        hardwareSupported: false,
        softwareSupported: false,
        sourceBytes: kSwingCheckInlineMaxBytes + 1,
        durationSeconds: 10,
        avcMp4: true,
      ),
      SwingCheckRoute.reject,
    );
    expect(
      chooseSwingCheckRoute(
        hardwareSupported: true,
        softwareSupported: true,
        sourceBytes: kSwingCheckMaxSourceBytes + 1,
        durationSeconds: 5,
        avcMp4: true,
      ),
      SwingCheckRoute.reject,
    );
  });

  test('muxer writes one video track and no audio', () {
    final sps = Uint8List.fromList([0x67, 0x42, 0x00, 0x1E, 0xAB]);
    final pps = Uint8List.fromList([0x68, 0xCE, 0x06, 0xE2]);
    final sample = Uint8List.fromList([
      0,
      0,
      0,
      5,
      0x67,
      0x42,
      0x00,
      0x1E,
      0xAB,
      0,
      0,
      0,
      4,
      0x68,
      0xCE,
      0x06,
      0xE2,
      0,
      0,
      0,
      2,
      0x65,
      0x88,
    ]);
    final mp4 = muxAvcMp4(
      width: 320,
      height: 240,
      avcC: avcDecoderConfigurationRecord(sps: sps, pps: pps),
      samples: [
        AvcMp4Sample(bytes: sample, keyframe: true, durationTicks: 41667),
      ],
    );
    final text = String.fromCharCodes(mp4);
    expect(text.contains('ftyp'), isTrue);
    expect(text.contains('mdat'), isTrue);
    expect(text.contains('moov'), isTrue);
    expect(text.contains('avc1'), isTrue);
    expect(text.contains('vide'), isTrue);
    expect(text.contains('soun'), isFalse);
    expect(text.contains('mp4a'), isFalse);
    expect(avcDecoderConfigFromAccessUnit(sample), isNotNull);
  });

  test('post keeps one cue in front of the breakdown', () {
    final post = composeSwingCheckPost(
      feelCue: 'Smooth 3:1',
      summary: 'The turn stays connected.',
      breakdown: 'Hips then chest.',
    );
    final view = splitSwingCheckPost(post);
    expect(view.lead, contains('Smooth 3:1'));
    expect(view.lead, isNot(contains('Hips then chest')));
    expect(view.breakdown, 'Hips then chest.');
    final fields = parseSwingCheckJson(
      '```json\n{"feelCue":"Soft hands","summary":"Fine.","breakdown":""}\n```',
    );
    expect(fields.feelCue, 'Soft hands');
    expect(
      swingCheckStoragePath('gs://bucket/swing_checks/uid/clip.mp4'),
      'swing_checks/uid/clip.mp4',
    );
  });

  test('oversized clip uploads then the object is deleted', () async {
    final model = _PartsModel(
      '{"feelCue":"Smooth 3:1","summary":"Connected.","breakdown":"More."}',
    );
    final quota = MemorySwingCheckQuota();
    final clips = MemorySwingCheckClipStore();
    final diary = SwingDiaryService();
    final result = await runSwingCheck(
      mp4: Uint8List.fromList([1, 2, 3, 4, 5]),
      angle: SwingCheckAngle.downTheLine,
      model: model,
      diary: diary,
      quota: quota,
      clips: clips,
      uid: 'golfer-1',
      systemInstruction: 'coach',
      userText: 'angle',
      linkSession: false,
      inlineMaxBytes: 4,
    );
    expect(result.usedStorage, isTrue);
    expect(model.parts!.first, isA<FileData>());
    expect((model.parts!.first as FileData).fileUri, startsWith('gs://'));
    expect(clips.deletes, 1);
    expect(clips.lastBytes, isNull);
    expect(await quota.used(uid: 'golfer-1', now: DateTime.now()), 1);
    final messages = await diary.listMessages();
    expect(messages.first.content, 'Swing check (down the line).');
    expect(messages.last.content, contains('Smooth 3:1'));
    expect(messages.last.content, isNot(contains('1, 2, 3')));
  });

  test('a failed check returns the daily slot and deletes the object', () async {
    final model = _PartsModel('{}')..error = StateError('nope');
    final quota = MemorySwingCheckQuota();
    final clips = MemorySwingCheckClipStore();
    final diary = SwingDiaryService();
    await expectLater(
      runSwingCheck(
        mp4: Uint8List(8),
        angle: SwingCheckAngle.faceOn,
        model: model,
        diary: diary,
        quota: quota,
        clips: clips,
        uid: 'golfer-1',
        systemInstruction: 'coach',
        userText: 'angle',
        linkSession: false,
        inlineMaxBytes: 4,
      ),
      throwsStateError,
    );
    expect(clips.deletes, 1);
    expect(await quota.used(uid: 'golfer-1', now: DateTime.now()), 0);
    expect(await diary.listMessages(), isEmpty);
  });

  test('the fourth check in a day is refused', () async {
    final quota = MemorySwingCheckQuota();
    final now = DateTime(2026, 12, 3, 9);
    for (var i = 0; i < 3; i++) {
      final hold = await quota.reserve(uid: 'golfer-1', now: now);
      expect(hold, isNotNull);
      await hold!.commit();
    }
    expect(await quota.reserve(uid: 'golfer-1', now: now), isNull);
  });
  });

  Future<void> flush(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump();
  }

  testWidgets('range keeps a swing check button and the guide uses the slots',
      (tester) async {
    await tester.runAsync(freshDb);
    addTearDown(() => tester.runAsync(restoreDb));
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final model = _PartsModel(
      '{"feelCue":"Smooth 3:1","summary":"The turn stays connected.","breakdown":"Hips then chest."}',
    );
    final diary = SwingDiaryService();
    await tester.runAsync(() => diary.setOptedIn(true));
    await tester.pumpWidget(MaterialApp(
      theme: buildGolfTheme(),
      home: RangeDrillScreen(diary: model),
    ));
    await flush(tester);
    expect(find.byKey(const ValueKey('range-swing-check-btn')), findsOneWidget);

    final quota = MemorySwingCheckQuota();
    final clips = MemorySwingCheckClipStore();
    await tester.pumpWidget(MaterialApp(
      theme: buildGolfTheme(),
      home: SwingCheckScreen(
        diary: model,
        diaryStore: diary,
        quota: quota,
        clips: clips,
        session: const AccountSession(
          uid: 'golfer-1',
          email: 'a@b.c',
          displayName: 'A',
          photoUrl: null,
          isAnonymous: false,
          isEmailVerified: true,
          primaryProviderId: 'google.com',
        ),
        online: () => true,
        loadContext: (angle) async => SwingCheckBundle(
          systemInstruction: 'coach ${angle.label}',
          userText: 'today',
        ),
        pickClip: () async => SwingCheckSourceFile(
          bytes: Uint8List.fromList(const [1, 2, 3, 4]),
          mimeType: 'video/mp4',
        ),
        prepareClip: (source, {cancel, onStatus}) async {
          onStatus?.call('Preparing your clip');
          return SwingCheckPrepared(bytes: source.bytes, shrunk: true);
        },
      ),
    ));
    await flush(tester);
    expect(find.byKey(const ValueKey('swing-check-privacy')), findsOneWidget);
    expect(find.text(kSwingCheckPrivacyCopy), findsOneWidget);
    expect(find.byKey(const ValueKey('swing-check-angle-dtl')), findsOneWidget);
    expect(find.byKey(const ValueKey('swing-check-angle-face')), findsOneWidget);
    expect(find.byType(SwingCheckArt), findsNWidgets(2));

    await tester.tap(find.byKey(const ValueKey('swing-check-angle-dtl')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const ValueKey('swing-check-pick-video')));
    await tester.tap(find.byKey(const ValueKey('swing-check-pick-video')));
    await tester.pump();
    await flush(tester);

    expect(find.byKey(const ValueKey('swing-check-feel-cue')), findsOneWidget);
    expect(find.text('Smooth 3:1'), findsWidgets);
    expect(find.text('Full breakdown'), findsOneWidget);
    expect(find.text('Hips then chest.'), findsNothing);
    await tester.ensureVisible(find.text('Full breakdown'));
    await tester.tap(find.text('Full breakdown'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Hips then chest.'), findsOneWidget);
    expect(model.parts!.first, isA<InlineDataPart>());
    expect(clips.deletes, 0);
    final saved = await diary.listMessages();
    expect(saved.last.content, contains(kSwingCheckBreakdownSentinel));
  });

  testWidgets('a full day shows the quota line and does not pick a clip',
      (tester) async {
    await tester.runAsync(freshDb);
    addTearDown(() => tester.runAsync(restoreDb));
    final diary = SwingDiaryService();
    await tester.runAsync(() => diary.setOptedIn(true));
    final quota = MemorySwingCheckQuota();
    final now = DateTime.now();
    quota.counts['golfer-1/${swingCheckDay(now)}'] = 3;
    var picks = 0;
    await tester.pumpWidget(MaterialApp(
      theme: buildGolfTheme(),
      home: SwingCheckScreen(
        diary: _PartsModel('{}'),
        diaryStore: diary,
        quota: quota,
        clips: MemorySwingCheckClipStore(),
        session: const AccountSession(
          uid: 'golfer-1',
          email: null,
          displayName: null,
          photoUrl: null,
          isAnonymous: false,
          isEmailVerified: true,
          primaryProviderId: 'google.com',
        ),
        online: () => true,
        pickClip: () async {
          picks += 1;
          return null;
        },
      ),
    ));
    await flush(tester);
    expect(find.byKey(const ValueKey('swing-check-quota')), findsOneWidget);
    expect(find.byKey(const ValueKey('swing-check-pick-video')), findsNothing);
    expect(picks, 0);
  });
}
