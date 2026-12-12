import 'package:flutter_test/flutter_test.dart';
import 'package:golf_diary_app/models/scoring_format.dart';
import 'package:golf_diary_app/services/cloud_sync_service.dart';
import 'package:golf_diary_app/services/diary_remote.dart';
import 'package:golf_diary_app/services/local_database_service.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// SYNC-007: round settings and custom drills reach a second device.
void main() {
  final db = LocalDatabaseService.instance;
  const deviceA = 'golf_diary_sync007_a.db';
  const deviceB = 'golf_diary_sync007_b.db';

  Future<void> useDevice(String file) async {
    await LocalDatabaseService.debugClose();
    LocalDatabaseService.debugSetFileName(file);
  }

  CloudSyncService sync(DiaryRemote remote) =>
      CloudSyncService(userId: 'uid', database: db, remote: remote);

  setUp(() async {
    for (final file in [deviceA, deviceB]) {
      await deleteDatabase(join(await getDatabasesPath(), file));
    }
    await useDevice(deviceA);
  });

  tearDown(() async {
    await useDevice('golf_diary.db');
  });

  Future<String> molaveRound() async {
    final roundId = await db.startNewRound(courseName: 'Intramuros');
    await db.incrementStrokes(
      roundId: roundId,
      courseName: 'Intramuros',
      holeNumber: 1,
    );
    await db.saveRoundFormat(RoundFormatSettings(
      roundId: roundId,
      format: ScoringFormat.molave,
      paidMulliganFeePhp: 100,
      courseRating: 70.1,
      slopeRating: 125,
    ));
    return roundId;
  }

  test('round settings reach a second device', () async {
    final remote = MemoryDiaryRemote();
    final roundId = await molaveRound();
    await sync(remote).syncFull();
    expect(remote.docs['uid/golf_rounds/$roundId']?['id'], roundId);

    await useDevice(deviceB);
    await sync(remote).downloadAndSync();
    final format = await db.getRoundFormat(roundId);
    expect(format.format, ScoringFormat.molave);
    expect(format.paidMulliganFeePhp, 100);
    expect(format.courseRating, 70.1);
    expect(format.slopeRating, 125);
  });

  test('a pulled hole row does not overwrite the cloud round settings',
      () async {
    final remote = MemoryDiaryRemote();
    final roundId = await molaveRound();
    await sync(remote).syncFull();

    await useDevice(deviceB);
    await sync(remote).syncFull();
    await sync(remote).syncFull();
    expect(remote.docs['uid/golf_rounds/$roundId']?['scoring_format'],
        'molave');
  });

  test('device-only attestation paths and flight link are not uploaded '
      'and survive a pull', () async {
    final remote = MemoryDiaryRemote();
    final roundId = await molaveRound();
    await db.linkRoundToFlight(roundId, 'flight_abc');
    await sync(remote).syncFull();
    final doc = remote.docs['uid/golf_rounds/$roundId']!;
    expect(doc.containsKey('flight_id'), isFalse);
    expect(doc.containsKey('attest_pdf_path'), isFalse);

    await remote.setDocument('uid', 'golf_rounds', roundId, {
      ...doc,
      'slope_rating': 131,
      'updatedAtMs': 9000000000000,
      'updated_at_ms': 9000000000000,
    });
    await sync(remote).pullAll();
    expect(await db.roundHasFlight(roundId), isTrue);
    expect((await db.getRoundFormat(roundId)).slopeRating, 131);
  });

  test('custom drills and deleted seeded drills reach a second device',
      () async {
    final remote = MemoryDiaryRemote();
    final custom = await db.insertPracticeDrill(
      title: 'Gate putts',
      category: 'Putting',
      shortDescription: 'Two tees, one ball width.',
      steps: const ['Set the gate', 'Roll ten'],
    );
    final seeded = (await db.listPracticeDrills())
        .firstWhere((drill) => !drill.isCustom);
    await db.deletePracticeDrill(seeded.id);
    await sync(remote).syncFull();

    await useDevice(deviceB);
    await sync(remote).downloadAndSync();
    final ids = (await db.listPracticeDrills()).map((d) => d.id).toList();
    expect(ids, contains(custom.id));
    expect(ids, isNot(contains(seeded.id)));
  });

  test('SYNC-009 erase removes the diary on this device', () async {
    final roundId = await molaveRound();
    expect(await db.getScoresForRound(roundId), isNotEmpty);
    await db.eraseDeviceDiary();
    expect(await db.getScoresForRound(roundId), isEmpty);
    expect(await db.listRecentRounds(), isEmpty);
  });
}
