import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';

import '../range/swing_check_plan.dart';
import 'diary_model.dart';
import 'swing_check_quota.dart';
import 'swing_check_store.dart';
import 'swing_diary_prompt.dart';
import 'swing_diary_service.dart';

class SwingCheckQuotaFull implements Exception {
  const SwingCheckQuotaFull();

  @override
  String toString() => '3 swing checks used today';
}

class SwingCheckRunResult {
  const SwingCheckRunResult({
    required this.feelCue,
    required this.summary,
    required this.post,
    required this.usedStorage,
  });

  final String feelCue;
  final String summary;
  final String post;
  final bool usedStorage;
}

final Schema kSwingCheckSchema = Schema.object(
  description: 'One swing-check diary post.',
  properties: {
    'feelCue': Schema.string(
      description: 'One short feel or tempo cue. Not a list.',
    ),
    'summary': Schema.string(
      description: 'At most three sentences.',
    ),
    'breakdown': Schema.string(
      description: 'Fuller notes, shown only behind a disclosure.',
    ),
  },
  propertyOrdering: ['feelCue', 'summary', 'breakdown'],
);

/// Sends the clip, writes one diary post, then deletes any cloud object.
/// The caller drops the local bytes. Audio is not part of [mp4].
Future<SwingCheckRunResult> runSwingCheck({
  required Uint8List mp4,
  required SwingCheckAngle angle,
  required DiaryModel model,
  required SwingDiaryService diary,
  required SwingCheckQuota quota,
  required SwingCheckClipStore clips,
  required String uid,
  required String systemInstruction,
  required String userText,
  required bool linkSession,
  String? todaySessionId,
  DiaryCancel? cancel,
  DateTime? now,
  int inlineMaxBytes = kSwingCheckInlineMaxBytes,
}) async {
  final clock = now ?? DateTime.now();
  final hold = await quota.reserve(uid: uid, now: clock);
  if (hold == null) throw const SwingCheckQuotaFull();
  String? gsUri;
  var saved = false;
  try {
    if (cancel?.isCancelled == true) throw const DiaryCancelled();
    final Part video;
    if (!swingCheckNeedsStorage(mp4.length) && mp4.length <= inlineMaxBytes) {
      video = InlineDataPart(
        'video/mp4',
        mp4,
        mediaResolution: MediaResolution.low,
      );
    } else {
      gsUri = await clips.put(uid: uid, bytes: mp4);
      video = FileData(
        'video/mp4',
        gsUri,
        mediaResolution: MediaResolution.low,
      );
    }
    final reply = await model.generateJsonParts(
      parts: [video, TextPart(userText)],
      systemInstruction: systemInstruction,
      responseSchema: kSwingCheckSchema,
      cancel: cancel,
    );
    final raw = reply.text?.trim();
    if (raw == null || raw.isEmpty) {
      throw const FormatException('Swing check returned nothing');
    }
    final fields = parseSwingCheckJson(raw);
    final post = composeSwingCheckPost(
      feelCue: fields.feelCue,
      summary: fields.summary,
      breakdown: fields.breakdown,
    );
    await diary.ask(
      prompt: userText,
      reply: post,
      userText: angle.diaryLine,
      promptTokens: reply.promptTokens ??
          estimateDiaryTokens('$systemInstruction\n$userText'),
      sessionId: linkSession ? todaySessionId : null,
      now: clock,
    );
    saved = true;
    await hold.commit();
    return SwingCheckRunResult(
      feelCue: fields.feelCue,
      summary: fields.summary,
      post: post,
      usedStorage: gsUri != null,
    );
  } catch (error) {
    if (!saved) await hold.giveBack();
    rethrow;
  } finally {
    final uploaded = gsUri;
    if (uploaded != null) {
      await clips.delete(uploaded);
    }
  }
}
