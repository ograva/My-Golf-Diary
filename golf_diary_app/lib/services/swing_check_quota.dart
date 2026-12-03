import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../range/swing_check_plan.dart';
import 'sync_constants.dart';

class SwingCheckUnavailable implements Exception {
  const SwingCheckUnavailable();

  @override
  String toString() => 'Swing check needs a connection';
}

/// A reserved daily slot. [commit] keeps it. [giveBack] returns it.
class SwingCheckHold {
  SwingCheckHold({required this.keep, required this.release});

  final Future<void> Function() keep;
  final Future<void> Function() release;
  bool _settled = false;

  Future<void> commit() async {
    if (_settled) return;
    _settled = true;
    await keep();
  }

  Future<void> giveBack() async {
    if (_settled) return;
    _settled = true;
    await release();
  }
}

abstract class SwingCheckQuota {
  Future<int> used({required String uid, required DateTime now});

  /// Null when today's cap is already full.
  Future<SwingCheckHold?> reserve({required String uid, required DateTime now});
}

class MemorySwingCheckQuota implements SwingCheckQuota {
  final Map<String, int> counts = {};

  String _key(String uid, DateTime now) => '$uid/${swingCheckDay(now)}';

  @override
  Future<int> used({required String uid, required DateTime now}) async =>
      counts[_key(uid, now)] ?? 0;

  @override
  Future<SwingCheckHold?> reserve({
    required String uid,
    required DateTime now,
  }) async {
    final key = _key(uid, now);
    final count = counts[key] ?? 0;
    if (count >= kSwingCheckDailyLimit) return null;
    counts[key] = count + 1;
    return SwingCheckHold(
      keep: () async {},
      release: () async {
        final current = counts[key] ?? 0;
        counts[key] = current > 0 ? current - 1 : 0;
      },
    );
  }
}

class FirestoreSwingCheckQuota implements SwingCheckQuota {
  FirebaseFirestore? get _firestore {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseFirestore.instanceFor(
      app: Firebase.app(),
      databaseId: kFirestoreDatabaseId,
    );
  }

  DocumentReference<Map<String, dynamic>> _doc(
    FirebaseFirestore firestore,
    String uid,
    DateTime now,
  ) {
    return firestore
        .collection('users')
        .doc(uid)
        .collection('swing_check_quota')
        .doc(swingCheckDay(now));
  }

  @override
  Future<int> used({required String uid, required DateTime now}) async {
    final firestore = _firestore;
    if (firestore == null) return 0;
    final snap = await _doc(firestore, uid, now).get();
    return (snap.data()?['count'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<SwingCheckHold?> reserve({
    required String uid,
    required DateTime now,
  }) async {
    final firestore = _firestore;
    if (firestore == null) throw const SwingCheckUnavailable();
    final ref = _doc(firestore, uid, now);
    final granted = await firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final count = (snap.data()?['count'] as num?)?.toInt() ?? 0;
      if (count >= kSwingCheckDailyLimit) return false;
      tx.set(ref, {
        'count': count + 1,
        'updatedAtMs': now.millisecondsSinceEpoch,
      }, SetOptions(merge: true));
      return true;
    });
    if (!granted) return null;
    return SwingCheckHold(
      keep: () async {},
      release: () async {
        await firestore.runTransaction((tx) async {
          final snap = await tx.get(ref);
          final count = (snap.data()?['count'] as num?)?.toInt() ?? 0;
          tx.set(ref, {
            'count': count > 0 ? count - 1 : 0,
            'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
          }, SetOptions(merge: true));
        });
      },
    );
  }
}
