import '../models/diary_context_note.dart';
import '../models/golf_models.dart';
import '../models/golfer_profile.dart';
import '../models/range_session.dart';
import '../range/swing_check_plan.dart';
import 'coach_persona_store.dart';
import 'local_database_service.dart';
import 'swing_diary_prompt.dart';
import 'swing_diary_service.dart';

const String kSwingCheckSystemAddendum = '''
# Swing check
You are looking at one short silent clip of one or two swings. The golfer named the camera angle in the message.
Return JSON only.
feelCue is one simple feel or tempo cue, not a list.
summary is at most three sentences.
breakdown may go deeper and is shown only if the golfer asks.
Do not invent yardages, injuries, club-path degrees, or face angles you cannot see.
Use logged numbers only when they appear in the message.
The video is not kept.
''';

class SwingCheckBundle {
  const SwingCheckBundle({
    required this.systemInstruction,
    required this.userText,
    this.todaySessionId,
  });

  final String systemInstruction;
  final String userText;
  final String? todaySessionId;
}

/// Narrow context: skill tier and persona live in the system instruction.
/// The user text carries the angle, today, and the latest six diary posts.
Future<SwingCheckBundle> loadSwingCheckContext({
  required SwingCheckAngle angle,
  LocalDatabaseService? database,
  SwingDiaryService? diary,
  CoachPersona? persona,
  DateTime? now,
}) async {
  final db = database ?? LocalDatabaseService.instance;
  final store = diary ?? SwingDiaryService(database: db);
  final clock = now ?? DateTime.now();
  final voice = persona ?? await const CoachPersonaStore().load();
  final profile = await db.getGolferProfile();
  final clubs = await db.getAllClubs();
  final venues = await db.frequentVenueNames();
  final drills = await db.listRangeDrills();
  final sessions = await db.listRangeSessions();
  final messages = await store.listMessages();
  final notes = await store.listContextNotes();
  final today = swingCheckDay(clock);
  final todaySessions = sessions.where((session) {
    return swingCheckDay(
          DateTime.fromMillisecondsSinceEpoch(session.timestamp),
        ) ==
        today;
  }).toList();
  final todayDrills = drills.where((entry) {
    return swingCheckDay(
          DateTime.fromMillisecondsSinceEpoch(entry.drill.timestamp),
        ) ==
        today;
  }).toList();
  final todayNotes =
      notes.where((note) => note.contextDate == today).toList();
  final recent = messages.length <= 6
      ? messages
      : messages.sublist(messages.length - 6);
  return SwingCheckBundle(
    systemInstruction:
        '${buildDiarySystemInstruction(profile: profile, clubs: clubs, frequentVenues: venues, persona: voice)}\n\n$kSwingCheckSystemAddendum',
    userText: buildSwingCheckUserText(
      angle: angle,
      todaySessions: todaySessions,
      todayDrills: todayDrills,
      todayNotes: todayNotes,
      recent: recent,
      profile: profile,
    ),
    todaySessionId: await store.latestTodaySessionId(now: clock),
  );
}

String buildSwingCheckUserText({
  required SwingCheckAngle angle,
  required List<RangeSession> todaySessions,
  required List<RangeDrillSummary> todayDrills,
  required List<DiaryContextNote> todayNotes,
  required List<DiaryMessage> recent,
  required GolferProfile profile,
}) {
  final buffer = StringBuffer()
    ..writeln('Camera angle: ${angle.label}.')
    ..writeln('The clip is silent. It shows one or two swings.')
    ..writeln(
      'Skill tier: ${profile.skillTier.isEmpty ? 'Not recorded yet.' : GolferSkillTier.label(profile.skillTier)}',
    )
    ..writeln('Today:');
  if (todaySessions.isEmpty && todayDrills.isEmpty && todayNotes.isEmpty) {
    buffer.writeln('No range session or drill logged today yet.');
  }
  for (final session in todaySessions) {
    final note = session.sessionNote.trim().isEmpty
        ? 'none'
        : session.sessionNote.trim();
    buffer.writeln('- Session note: $note');
    for (final block in session.blocks) {
      final cue =
          block.tempoNotes.trim().isEmpty ? 'none' : block.tempoNotes.trim();
      buffer.writeln(
        '  ${block.clubName}: ${block.shotCount} shots, avg ${block.avgYards.round()} yd, cue: $cue',
      );
    }
  }
  for (final entry in todayDrills) {
    final cue = entry.drill.tempoNotes.trim().isEmpty
        ? 'none'
        : entry.drill.tempoNotes.trim();
    buffer.writeln(
      '- ${entry.clubName}: ${entry.drill.shotCount} shots, avg ${entry.drill.avgYards.round()} yd, cue: $cue',
    );
  }
  for (final note in todayNotes) {
    buffer.writeln('- Note: ${note.content.trim()}');
  }
  buffer.writeln('Recent diary posts:');
  if (recent.isEmpty) {
    buffer.writeln('None.');
  }
  for (final message in recent) {
    buffer.writeln('${message.role}: ${message.content}');
  }
  return buffer.toString().trim();
}
