import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart';

import '../services/diary_model.dart';
import 'swing_check_mp4.dart';
import 'swing_check_plan.dart';

/// On-device shrink. No audio track. No ffmpeg. Firefox that cannot encode
/// falls through to [chooseSwingCheckRoute] and rejects an oversized file.
Future<SwingCheckPrepared> prepareSwingCheckClip(
  SwingCheckSourceFile source, {
  DiaryCancel? cancel,
  void Function(String status)? onStatus,
}) async {
  onStatus?.call('Preparing your clip');
  if (cancel?.isCancelled == true) throw const DiaryCancelled();
  if (source.bytes.length > kSwingCheckMaxSourceBytes) {
    throw const SwingCheckRejected(kSwingCheckRejectCopy);
  }
  final probed = await _probe(source, cancel);
  final avc = looksLikeAvcMp4(source.bytes);
  if (probed.width < 2 || probed.height < 2) {
    final route = chooseSwingCheckRoute(
      hardwareSupported: false,
      softwareSupported: false,
      sourceBytes: source.bytes.length,
      durationSeconds: probed.durationSeconds,
      avcMp4: avc,
    );
    if (route == SwingCheckRoute.passthrough) {
      return SwingCheckPrepared(bytes: source.bytes, shrunk: false);
    }
    throw const SwingCheckRejected(kSwingCheckRejectCopy);
  }
  final fitted = fitSwingCheckFrame(probed.width, probed.height);
  final hardware = await _encoderSupported(fitted, 'prefer-hardware');
  final software =
      hardware ? false : await _encoderSupported(fitted, 'prefer-software');
  final route = chooseSwingCheckRoute(
    hardwareSupported: hardware,
    softwareSupported: software,
    sourceBytes: source.bytes.length,
    durationSeconds: probed.durationSeconds,
    avcMp4: avc,
  );
  if (route == SwingCheckRoute.passthrough) {
    return SwingCheckPrepared(bytes: source.bytes, shrunk: false);
  }
  if (route == SwingCheckRoute.reject) {
    throw const SwingCheckRejected(kSwingCheckRejectCopy);
  }
  final accel = route == SwingCheckRoute.hardware
      ? 'prefer-hardware'
      : 'prefer-software';
  final bytes = await _encode(
    source: source,
    width: fitted.width,
    height: fitted.height,
    acceleration: accel,
    cancel: cancel,
    onStatus: onStatus,
  );
  return SwingCheckPrepared(bytes: bytes, shrunk: true);
}

bool swingCheckBrowserOnline() => window.navigator.onLine;

class _Probe {
  const _Probe({this.durationSeconds, required this.width, required this.height});

  final double? durationSeconds;
  final int width;
  final int height;
}

Future<_Probe> _probe(SwingCheckSourceFile source, DiaryCancel? cancel) async {
  final url = _blobUrl(source);
  final video = HTMLVideoElement()
    ..muted = true
    ..src = url
    ..preload = 'auto';
  video.setAttribute('playsinline', '');
  try {
    final loaded = Completer<void>();
    video.onloadedmetadata = ((Event _) {
      if (!loaded.isCompleted) loaded.complete();
    }).toJS;
    video.onerror = ((Event _) {
      if (!loaded.isCompleted) {
        loaded.completeError(const SwingCheckRejected(kSwingCheckRejectCopy));
      }
    }).toJS;
    await loaded.future.timeout(const Duration(seconds: 8));
    if (cancel?.isCancelled == true) throw const DiaryCancelled();
    final duration = video.duration;
    final seconds = duration.isFinite && duration > 0 ? duration.toDouble() : null;
    return _Probe(
      durationSeconds: seconds,
      width: video.videoWidth,
      height: video.videoHeight,
    );
  } on SwingCheckRejected {
    return const _Probe(width: 0, height: 0);
  } on TimeoutException {
    return const _Probe(width: 0, height: 0);
  } finally {
    video.removeAttribute('src');
    video.load();
    URL.revokeObjectURL(url);
  }
}

Future<bool> _encoderSupported(({int width, int height}) size, String acceleration) async {
  for (final codec in const ['avc1.4D001E', 'avc1.42E01E']) {
    try {
      final support = await VideoEncoder.isConfigSupported(
        _config(size, codec, acceleration),
      ).toDart;
      if (support.supported) return true;
    } catch (_) {
      return false;
    }
  }
  return false;
}

VideoEncoderConfig _config(
  ({int width, int height}) size,
  String codec,
  String acceleration,
) {
  return VideoEncoderConfig(
    codec: codec,
    width: size.width,
    height: size.height,
    bitrate: 2000000,
    framerate: kSwingCheckFps,
    hardwareAcceleration: acceleration,
    bitrateMode: 'variable',
    latencyMode: 'quality',
    avc: AvcEncoderConfig(format: 'avc'),
  );
}

Future<Uint8List> _encode({
  required SwingCheckSourceFile source,
  required int width,
  required int height,
  required String acceleration,
  required DiaryCancel? cancel,
  required void Function(String status)? onStatus,
}) async {
  final url = _blobUrl(source);
  final video = HTMLVideoElement()
    ..muted = true
    ..src = url
    ..preload = 'auto';
  video.setAttribute('playsinline', '');
  video.style.position = 'fixed';
  video.style.left = '-9999px';
  video.style.width = '2px';
  video.style.height = '2px';
  document.body?.appendChild(video);
  VideoEncoder? encoder;
  final samples = <AvcMp4Sample>[];
  Uint8List? avcC;
  Object? encodeError;
  try {
    final loaded = Completer<void>();
    video.onloadeddata = ((Event _) {
      if (!loaded.isCompleted) loaded.complete();
    }).toJS;
    video.onerror = ((Event _) {
      if (!loaded.isCompleted) {
        loaded.completeError(const SwingCheckRejected(kSwingCheckRejectCopy));
      }
    }).toJS;
    await loaded.future.timeout(const Duration(seconds: 8));
    if (cancel?.isCancelled == true) throw const DiaryCancelled();
    var codec = 'avc1.4D001E';
    final main = await VideoEncoder.isConfigSupported(
      _config((width: width, height: height), codec, acceleration),
    ).toDart;
    if (!main.supported) codec = 'avc1.42E01E';
    final canvas = HTMLCanvasElement()
      ..width = width
      ..height = height;
    final context = canvas.getContext('2d')! as CanvasRenderingContext2D;
    final stepUs = kAvcMp4Timescale ~/ kSwingCheckFps;
    encoder = VideoEncoder(
      VideoEncoderInit(
        output: ((JSObject chunkObj, JSAny meta) {
          final chunk = chunkObj as EncodedVideoChunk;
          final dest = JSUint8Array.withLength(chunk.byteLength);
          chunk.copyTo(dest);
          final bytes = dest.toDart;
          final key = chunk.type == 'key';
          avcC ??= _description(meta) ??
              (key ? avcDecoderConfigFromAccessUnit(bytes) : null);
          final duration = chunk.duration ?? stepUs;
          samples.add(AvcMp4Sample(
            bytes: Uint8List.fromList(bytes),
            keyframe: key,
            durationTicks: duration <= 0 ? stepUs : duration,
          ));
        }).toJS,
        error: ((JSObject error) {
          encodeError = error;
        }).toJS,
      ),
    );
    encoder.configure(_config((width: width, height: height), codec, acceleration));
    await video.play().toDart;
    var next = 0.0;
    const step = 1 / kSwingCheckFps;
    var index = 0;
    final deadline = DateTime.now().add(const Duration(seconds: 40));
    while (DateTime.now().isBefore(deadline)) {
      if (cancel?.isCancelled == true) throw const DiaryCancelled();
      if (encodeError != null) {
        throw const SwingCheckRejected(kSwingCheckRejectCopy);
      }
      final t = video.currentTime.toDouble();
      if (video.ended || t >= kSwingCheckMaxSeconds) break;
      if (t + 0.0001 >= next) {
        context.drawImage(video, 0, 0, width.toDouble(), height.toDouble());
        final frame = VideoFrame(
          canvas,
          VideoFrameInit(
            timestamp: (next * kAvcMp4Timescale).round(),
            duration: stepUs,
          ),
        );
        encoder.encode(
          frame,
          VideoEncoderEncodeOptions(keyFrame: index % (kSwingCheckFps * 2) == 0),
        );
        frame.close();
        index += 1;
        next = t + step;
        if (encoder.encodeQueueSize > 8) {
          await Future<void>.delayed(const Duration(milliseconds: 12));
        }
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 8));
      }
    }
    await encoder.flush().toDart;
    if (encodeError != null || samples.isEmpty) {
      throw const SwingCheckRejected(kSwingCheckRejectCopy);
    }
    final record = avcC ?? avcDecoderConfigFromAccessUnit(samples.first.bytes);
    if (record == null) {
      throw const SwingCheckRejected(kSwingCheckRejectCopy);
    }
    return muxAvcMp4(
      width: width,
      height: height,
      avcC: record,
      samples: samples,
    );
  } finally {
    encoder?.close();
    video.pause();
    video.remove();
    video.removeAttribute('src');
    URL.revokeObjectURL(url);
  }
}

String _blobUrl(SwingCheckSourceFile source) {
  final mime = source.mimeType.trim().isEmpty ? 'video/mp4' : source.mimeType;
  final blob = Blob(
    <BlobPart>[source.bytes.toJS].toJS,
    BlobPropertyBag(type: mime),
  );
  return URL.createObjectURL(blob);
}

Uint8List? _description(JSAny meta) {
  try {
    if (meta.typeofEquals('undefined') || meta.typeofEquals('null')) return null;
    final config = (meta as JSObject).getProperty<JSObject?>('decoderConfig'.toJS);
    final desc = config?.getProperty<JSAny?>('description'.toJS);
    if (desc == null) return null;
    return _copyBufferSource(desc);
  } catch (_) {
    return null;
  }
}

/// Copies an `ArrayBuffer` or `Uint8Array` without `JSAny.isA` (SDK 3.4).
Uint8List? _copyBufferSource(JSAny desc) {
  try {
    final object = desc as JSObject;
    final byteOffset = object.getProperty<JSAny?>('byteOffset'.toJS);
    if (byteOffset != null && !byteOffset.typeofEquals('undefined')) {
      return (desc as JSUint8Array).toDart;
    }
    return (desc as JSArrayBuffer).toDart.asUint8List();
  } catch (_) {
    return null;
  }
}
