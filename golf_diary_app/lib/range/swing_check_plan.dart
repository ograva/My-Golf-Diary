import 'dart:convert';
import 'dart:typed_data';

/// Inline video stays under this size. Larger clips use a short-lived `gs://` object.
const int kSwingCheckInlineMaxBytes = 12 * 1024 * 1024;

/// Gallery files above this are rejected before decode, encoder or not.
const int kSwingCheckMaxSourceBytes = 80 * 1024 * 1024;

/// Encoded clip length, measured from the start of the file.
const double kSwingCheckMaxSeconds = 25;

const int kSwingCheckDailyLimit = 3;

const int kSwingCheckMaxWidth = 854;
const int kSwingCheckMaxHeight = 480;

const int kSwingCheckFps = 24;

const String kSwingCheckBreakdownSentinel = '<!--swing-check-breakdown-->';

const String kSwingCheckRejectCopy =
    "This browser can't shrink that clip. Pick a shorter clip under 12 MB.";

const String kSwingCheckPrivacyCopy =
    'This clip is processed in the cloud and not kept.';

/// Camera the golfer picked. The stored diary line never includes the video.
enum SwingCheckAngle {
  downTheLine(
    'down-the-line',
    'Down the line',
    'Swing check (down the line).',
  ),
  faceOn(
    'face-on',
    'Face on',
    'Swing check (face on).',
  );

  const SwingCheckAngle(this.id, this.label, this.diaryLine);

  final String id;
  final String label;
  final String diaryLine;
}

enum SwingCheckRoute { hardware, software, passthrough, reject }

/// Even frame size inside 854×480. Does not upscale.
({int width, int height}) fitSwingCheckFrame(int srcWidth, int srcHeight) {
  if (srcWidth < 2 || srcHeight < 2) {
    return (width: 2, height: 2);
  }
  final scaleW = kSwingCheckMaxWidth / srcWidth;
  final scaleH = kSwingCheckMaxHeight / srcHeight;
  var scale = scaleW < scaleH ? scaleW : scaleH;
  if (scale > 1) scale = 1;
  var width = (srcWidth * scale).floor();
  var height = (srcHeight * scale).floor();
  if (width.isOdd) width -= 1;
  if (height.isOdd) height -= 1;
  if (width < 2) width = 2;
  if (height < 2) height = 2;
  return (width: width, height: height);
}

/// True when the bytes look like an H.264 MP4 (`ftyp` plus `avc1` / `avc3`).
bool looksLikeAvcMp4(Uint8List bytes) {
  if (bytes.length < 12) return false;
  final head = bytes.length < 512 * 1024 ? bytes : bytes.sublist(0, 512 * 1024);
  final text = String.fromCharCodes(head);
  if (!text.contains('ftyp')) return false;
  return text.contains('avc1') || text.contains('avc3');
}

/// Device-local day, same shape as the diary's today key.
String swingCheckDay(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

/// Encoder ladder. Audio is never part of the choice: the muxer writes video only.
SwingCheckRoute chooseSwingCheckRoute({
  required bool hardwareSupported,
  required bool softwareSupported,
  required int sourceBytes,
  required double? durationSeconds,
  required bool avcMp4,
}) {
  if (sourceBytes > kSwingCheckMaxSourceBytes) {
    return SwingCheckRoute.reject;
  }
  if (hardwareSupported) return SwingCheckRoute.hardware;
  if (softwareSupported) return SwingCheckRoute.software;
  final durationOk =
      durationSeconds == null || durationSeconds <= kSwingCheckMaxSeconds;
  if (avcMp4 && sourceBytes <= kSwingCheckInlineMaxBytes && durationOk) {
    return SwingCheckRoute.passthrough;
  }
  return SwingCheckRoute.reject;
}

bool swingCheckNeedsStorage(int byteLength) =>
    byteLength > kSwingCheckInlineMaxBytes;

class SwingCheckPostView {
  const SwingCheckPostView({required this.lead, this.breakdown});

  final String lead;
  final String? breakdown;
}

String composeSwingCheckPost({
  required String feelCue,
  required String summary,
  required String breakdown,
}) {
  final cue = feelCue.trim();
  final short = summary.trim();
  final deep = breakdown.trim();
  final buffer = StringBuffer()
    ..writeln('**$cue**')
    ..writeln()
    ..write(short);
  if (deep.isNotEmpty) {
    buffer
      ..writeln()
      ..writeln()
      ..writeln(kSwingCheckBreakdownSentinel)
      ..write(deep);
  }
  return buffer.toString().trim();
}

SwingCheckPostView splitSwingCheckPost(String content) {
  final index = content.indexOf(kSwingCheckBreakdownSentinel);
  if (index < 0) {
    return SwingCheckPostView(lead: content.trim());
  }
  final lead = content.substring(0, index).trim();
  final rest =
      content.substring(index + kSwingCheckBreakdownSentinel.length).trim();
  return SwingCheckPostView(
    lead: lead,
    breakdown: rest.isEmpty ? null : rest,
  );
}

class SwingCheckFields {
  const SwingCheckFields({
    required this.feelCue,
    required this.summary,
    required this.breakdown,
  });

  final String feelCue;
  final String summary;
  final String breakdown;
}

/// Pulls the three JSON fields. Strips a markdown fence when the model adds one.
SwingCheckFields parseSwingCheckJson(String raw) {
  var text = raw.trim();
  if (text.startsWith('```')) {
    text = text
        .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
        .replaceFirst(RegExp(r'\s*```$'), '')
        .trim();
  }
  final decoded = jsonDecode(text);
  if (decoded is! Map) {
    throw const FormatException('Swing check reply was not an object');
  }
  String field(String key) => (decoded[key] as String? ?? '').trim();
  final cue = field('feelCue');
  final summary = field('summary');
  if (cue.isEmpty || summary.isEmpty) {
    throw const FormatException('Swing check reply missed the cue or summary');
  }
  return SwingCheckFields(
    feelCue: cue,
    summary: summary,
    breakdown: field('breakdown'),
  );
}

class SwingCheckSourceFile {
  const SwingCheckSourceFile({required this.bytes, required this.mimeType});

  final Uint8List bytes;
  final String mimeType;
}

class SwingCheckPrepared {
  const SwingCheckPrepared({required this.bytes, required this.shrunk});

  /// Working copy. The caller drops this after the model call.
  final Uint8List bytes;

  /// True when WebCodecs (or a later native encoder) produced the bytes.
  final bool shrunk;
}

class SwingCheckRejected implements Exception {
  const SwingCheckRejected(this.message);

  final String message;

  @override
  String toString() => message;
}

/// `gs://bucket/swing_checks/...` → object path. Null when the URI is not `gs`.
String? swingCheckStoragePath(String gsUri) {
  if (!gsUri.startsWith('gs://')) return null;
  final rest = gsUri.substring('gs://'.length);
  final slash = rest.indexOf('/');
  if (slash < 0 || slash == rest.length - 1) return null;
  return rest.substring(slash + 1);
}
