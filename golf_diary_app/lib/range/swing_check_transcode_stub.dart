import '../services/diary_model.dart';
import 'swing_check_plan.dart';

/// Native builds do not shrink yet (`video_compress` is a later slice).
/// A clip that is already a short H.264 MP4 under the inline cap passes through.
/// Anything else is rejected. Audio is not added.
Future<SwingCheckPrepared> prepareSwingCheckClip(
  SwingCheckSourceFile source, {
  DiaryCancel? cancel,
  void Function(String status)? onStatus,
}) async {
  onStatus?.call('Preparing your clip');
  if (cancel?.isCancelled == true) throw const DiaryCancelled();
  final route = chooseSwingCheckRoute(
    hardwareSupported: false,
    softwareSupported: false,
    sourceBytes: source.bytes.length,
    durationSeconds: null,
    avcMp4: looksLikeAvcMp4(source.bytes),
  );
  if (route == SwingCheckRoute.passthrough) {
    return SwingCheckPrepared(bytes: source.bytes, shrunk: false);
  }
  throw const SwingCheckRejected(kSwingCheckRejectCopy);
}

bool swingCheckBrowserOnline() => true;
