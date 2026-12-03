import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

import '../range/swing_check_plan.dart';

abstract class SwingCheckClipStore {
  /// Uploads the MP4 and returns a `gs://` URI.
  Future<String> put({required String uid, required Uint8List bytes});

  Future<void> delete(String gsUri);
}

class MemorySwingCheckClipStore implements SwingCheckClipStore {
  Uint8List? lastBytes;
  String? lastUri;
  int deletes = 0;

  @override
  Future<String> put({required String uid, required Uint8List bytes}) async {
    lastBytes = Uint8List.fromList(bytes);
    lastUri = 'gs://test-bucket/swing_checks/$uid/clip.mp4';
    return lastUri!;
  }

  @override
  Future<void> delete(String gsUri) async {
    deletes += 1;
    if (gsUri == lastUri) {
      lastBytes = null;
      lastUri = null;
    }
  }
}

class FirebaseSwingCheckClipStore implements SwingCheckClipStore {
  @override
  Future<String> put({required String uid, required Uint8List bytes}) async {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final ref = FirebaseStorage.instance.ref('swing_checks/$uid/$id.mp4');
    await ref.putData(
      bytes,
      SettableMetadata(contentType: 'video/mp4'),
    );
    return 'gs://${ref.bucket}/${ref.fullPath}';
  }

  @override
  Future<void> delete(String gsUri) async {
    final path = swingCheckStoragePath(gsUri);
    if (path == null) return;
    await FirebaseStorage.instance.ref(path).delete();
  }
}
