import 'package:flutter_test/flutter_test.dart';
import 'package:golf_diary_app/models/golf_models.dart';
import 'package:golf_diary_app/services/local_database_service.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

void main() {
  const dbName = 'golf_diary_stroke_penalties.db';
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

  Future<List<ShotRecord>> strokes(String roundId, int count) async {
    for (var i = 0; i < count; i++) {
      await db.recordFairwayHit(
        roundId: roundId,
        holeNumber: 1,
        clubId: '7iron',
        lieType: 'fairway',
        currentLat: 0,
        currentLon: 0,
        distanceYards: 100,
      );
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    return db.getShotsForHole(roundId, 1);
  }

  test('penalties on a stroke count on the hole too', () async {
    final roundId = await db.startNewRound(courseName: 'Pen', par: 4);
    final shots = await strokes(roundId, 2);
    await db.incrementPenalties(roundId, 1, 2, shotId: shots.first.id);
    await db.incrementPenalties(roundId, 1, -5, shotId: shots.last.id);

    final after = await db.getShotsForHole(roundId, 1);
    expect(after.first.penaltyStrokes, 2);
    expect(after.last.penaltyStrokes, 0);
    final hole = (await db.getHoleScore(roundId, 1))!;
    expect(hole.penalties, 2);
    expect(hole.finalScore, 4);
  });

  test('deleting a stroke deletes its penalties', () async {
    final roundId = await db.startNewRound(courseName: 'Delete', par: 4);
    final shots = await strokes(roundId, 3);
    await db.incrementPenalties(roundId, 1, 1);
    await db.incrementPenalties(roundId, 1, 2, shotId: shots[1].id);
    expect((await db.getHoleScore(roundId, 1))!.finalScore, 6);

    await db.deleteShot((await db.getShotsForHole(roundId, 1))[1]);
    final hole = (await db.getHoleScore(roundId, 1))!;
    expect(hole.strokes, 2);
    expect(hole.penalties, 1, reason: 'hole-level penalty stays');
    expect(hole.finalScore, 3);
    final left = await db.getShotsForHole(roundId, 1);
    expect(left.map((s) => s.strokeNumber), [1, 2]);
    expect(left.every((s) => s.penaltyStrokes == 0), isTrue);
  });

  test('removing penalties without a stroke takes hole-level ones first',
      () async {
    final roundId = await db.startNewRound(courseName: 'Scorecard', par: 4);
    final shots = await strokes(roundId, 2);
    await db.incrementPenalties(roundId, 1, 1);
    await db.incrementPenalties(roundId, 1, 1, shotId: shots.last.id);

    await db.incrementPenalties(roundId, 1, -1);
    expect((await db.getShotsForHole(roundId, 1)).last.penaltyStrokes, 1);
    await db.incrementPenalties(roundId, 1, -1);
    expect((await db.getShotsForHole(roundId, 1)).last.penaltyStrokes, 0);
    expect((await db.getHoleScore(roundId, 1))!.penalties, 0);
    await db.incrementPenalties(roundId, 1, -1);
    expect((await db.getHoleScore(roundId, 1))!.penalties, 0);
  });

  test('penalty_strokes round-trips through the row map', () {
    final shot = ShotRecord(
      id: 's',
      roundId: 'r',
      holeNumber: 1,
      strokeNumber: 1,
      clubId: 'd',
      lieType: 'tee',
      startLat: 0,
      startLon: 0,
      timestamp: 0,
      penaltyStrokes: 2,
    );
    expect(ShotRecord.fromMap(shot.toMap()).penaltyStrokes, 2);
    final old = shot.toMap()..remove('penalty_strokes');
    expect(ShotRecord.fromMap(old).penaltyStrokes, 0);
    expect(
        ShotRecord.fromMap({...old, 'lie_type': 'penalty'}).lieType, 'rough');
  });

  test('v21 to v22 adds penalty_strokes and retires the penalty lie', () async {
    final path = join(await getDatabasesPath(), dbName);
    final raw = await openDatabase(path, version: 21, onCreate: (d, _) async {
      await d.execute('''
        CREATE TABLE shots (
          id TEXT PRIMARY KEY, round_id TEXT NOT NULL,
          hole_number INTEGER NOT NULL, stroke_number INTEGER NOT NULL,
          club_id TEXT NOT NULL, lie_type TEXT NOT NULL,
          start_lat REAL NOT NULL, start_lon REAL NOT NULL,
          end_lat REAL, end_lon REAL, distance_yards REAL DEFAULT 0.0,
          sim_carry_yards REAL, sim_distance_to_hole_yards REAL,
          putt_distance_yards REAL, notes TEXT,
          aim_direction TEXT NOT NULL DEFAULT 'center',
          timestamp INTEGER NOT NULL, is_synced INTEGER NOT NULL DEFAULT 0,
          updated_at_ms INTEGER NOT NULL DEFAULT 0,
          deleted INTEGER NOT NULL DEFAULT 0)''');
      await d.execute('''
        CREATE TABLE round_scores (
          id TEXT PRIMARY KEY, round_id TEXT NOT NULL,
          course_name TEXT NOT NULL, hole_number INTEGER NOT NULL,
          par INTEGER NOT NULL, strokes INTEGER NOT NULL DEFAULT 0,
          penalties INTEGER NOT NULL DEFAULT 0,
          mulligans INTEGER NOT NULL DEFAULT 0,
          paid_mulligans INTEGER NOT NULL DEFAULT 0,
          conceded INTEGER NOT NULL DEFAULT 0,
          final_score INTEGER NOT NULL DEFAULT 0,
          round_finished_at_ms INTEGER,
          is_synced INTEGER NOT NULL DEFAULT 0,
          updated_at_ms INTEGER NOT NULL DEFAULT 0,
          deleted INTEGER NOT NULL DEFAULT 0)''');
    });
    Future<void> shot(String id, int hole, int n, String lie) =>
        raw.insert('shots', {
          'id': id,
          'round_id': 'r',
          'hole_number': hole,
          'stroke_number': n,
          'club_id': 'c',
          'lie_type': lie,
          'start_lat': 0,
          'start_lon': 0,
          'timestamp': n,
        });
    // Hole 1 counted the drop's penalty; hole 2 did not.
    await raw.insert('round_scores', {
      'id': 'r_h1',
      'round_id': 'r',
      'course_name': 'C',
      'hole_number': 1,
      'par': 4,
      'strokes': 3,
      'penalties': 1,
      'final_score': 4,
    });
    await raw.insert('round_scores', {
      'id': 'r_h2',
      'round_id': 'r',
      'course_name': 'C',
      'hole_number': 2,
      'par': 4,
      'strokes': 2,
      'final_score': 2,
    });
    await shot('a', 1, 1, 'tee');
    await shot('b', 1, 2, 'penalty');
    await shot('c', 1, 3, 'green');
    await shot('d', 2, 1, 'tee');
    await shot('e', 2, 2, 'penalty');
    await raw.close();

    final h1 = await db.getShotsForHole('r', 1);
    expect(h1.map((s) => s.lieType), ['tee', 'rough', 'green']);
    expect(h1.map((s) => s.penaltyStrokes), [1, 0, 0]);
    final h2 = await db.getShotsForHole('r', 2);
    expect(h2.map((s) => s.lieType), ['tee', 'rough']);
    expect(h2.every((s) => s.penaltyStrokes == 0), isTrue);
    expect((await db.getHoleScore('r', 1))!.finalScore, 4);
    expect((await db.getHoleScore('r', 2))!.finalScore, 2);
  });
}
