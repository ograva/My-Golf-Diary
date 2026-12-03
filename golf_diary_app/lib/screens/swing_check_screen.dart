import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../range/swing_check_art.dart';
import '../range/swing_check_plan.dart';
import '../range/swing_check_transcode.dart';
import '../services/account_auth_controller.dart';
import '../services/account_session.dart';
import '../services/diary_model.dart';
import '../services/swing_check_prompt.dart';
import '../services/swing_check_quota.dart';
import '../services/swing_check_run.dart';
import '../services/swing_check_store.dart';
import '../services/swing_diary_service.dart';
import '../widgets/account_login_sheet.dart';
import '../widgets/swing_check_diary_body.dart';

typedef SwingCheckContextLoader = Future<SwingCheckBundle> Function(
  SwingCheckAngle angle,
);

typedef SwingCheckPicker = Future<SwingCheckSourceFile?> Function();

typedef SwingCheckPreparer = Future<SwingCheckPrepared> Function(
  SwingCheckSourceFile source, {
  DiaryCancel? cancel,
  void Function(String status)? onStatus,
});

/// Full-screen swing check. The four-tab shell stays underneath.
class SwingCheckScreen extends StatefulWidget {
  const SwingCheckScreen({
    super.key,
    required this.diary,
    required this.diaryStore,
    this.quota,
    this.clips,
    this.session,
    this.loadContext,
    this.pickClip,
    this.prepareClip,
    this.online,
  });

  final DiaryModel diary;
  final SwingDiaryService diaryStore;
  final SwingCheckQuota? quota;
  final SwingCheckClipStore? clips;
  final AccountSession? session;
  final SwingCheckContextLoader? loadContext;
  final SwingCheckPicker? pickClip;
  final SwingCheckPreparer? prepareClip;
  final bool Function()? online;

  @override
  State<SwingCheckScreen> createState() => _SwingCheckScreenState();
}

class _SwingCheckScreenState extends State<SwingCheckScreen> {
  late final SwingCheckQuota _quota =
      widget.quota ?? FirestoreSwingCheckQuota();
  late final SwingCheckClipStore _clips =
      widget.clips ?? FirebaseSwingCheckClipStore();
  bool _loading = true;
  bool _optedIn = false;
  int _used = 0;
  String? _todaySessionId;
  bool _linkSession = true;
  SwingCheckAngle? _angle;
  String? _status;
  String? _error;
  SwingCheckRunResult? _result;
  bool _busy = false;
  DiaryCancel? _cancel;

  AccountSession get _session =>
      widget.session ?? AccountAuthController.instance.session;

  bool get _online =>
      (widget.online?.call() ?? swingCheckBrowserOnline()) &&
      widget.diary.available;

  @override
  void initState() {
    super.initState();
    _loadGate();
  }

  @override
  void dispose() {
    _cancel?.cancel();
    super.dispose();
  }

  Future<void> _loadGate() async {
    final optedIn = await widget.diaryStore.isOptedIn();
    final today = await widget.diaryStore.latestTodaySessionId();
    var used = 0;
    final uid = _session.uid;
    if (_session.isDurableAccount && uid != null && _online) {
      try {
        used = await _quota.used(uid: uid, now: DateTime.now());
      } on SwingCheckUnavailable {
        used = 0;
      }
    }
    if (!mounted) return;
    setState(() {
      _optedIn = optedIn;
      _todaySessionId = today;
      _used = used;
      _loading = false;
    });
  }

  Future<void> _signIn() async {
    final signedIn = await showAccountLoginSheet(context);
    if (!mounted) return;
    if (signedIn == true) await _loadGate();
  }

  Future<void> _optIn() async {
    await widget.diaryStore.setOptedIn(true);
    if (!mounted) return;
    setState(() => _optedIn = true);
  }

  Future<SwingCheckSourceFile?> _pickDefault() async {
    final file = await ImagePicker().pickVideo(source: ImageSource.gallery);
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return SwingCheckSourceFile(
      bytes: bytes,
      mimeType: file.mimeType ?? 'video/mp4',
    );
  }

  Future<void> _choose() async {
    final angle = _angle;
    if (angle == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _status = 'Preparing your clip';
    });
    final cancel = DiaryCancel();
    _cancel = cancel;
    try {
      final picked = await (widget.pickClip ?? _pickDefault).call();
      if (picked == null) {
        if (mounted) {
          setState(() {
            _busy = false;
            _status = null;
          });
        }
        return;
      }
      final prepared = await (widget.prepareClip ?? prepareSwingCheckClip)(
        picked,
        cancel: cancel,
        onStatus: (status) {
          if (mounted) setState(() => _status = status);
        },
      );
      if (mounted) setState(() => _status = 'Checking the swing');
      final bundle = widget.loadContext == null
          ? await loadSwingCheckContext(angle: angle, diary: widget.diaryStore)
          : await widget.loadContext!(angle);
      final uid = _session.uid;
      if (uid == null) throw const SwingCheckUnavailable();
      final result = await runSwingCheck(
        mp4: prepared.bytes,
        angle: angle,
        model: widget.diary,
        diary: widget.diaryStore,
        quota: _quota,
        clips: _clips,
        uid: uid,
        systemInstruction: bundle.systemInstruction,
        userText: bundle.userText,
        linkSession: _linkSession && (_todaySessionId ?? bundle.todaySessionId) != null,
        todaySessionId: _todaySessionId ?? bundle.todaySessionId,
        cancel: cancel,
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _busy = false;
        _status = null;
        _used += 1;
      });
    } on DiaryCancelled {
      if (mounted) {
        setState(() {
          _busy = false;
          _status = null;
        });
      }
    } on SwingCheckQuotaFull {
      if (mounted) {
        setState(() {
          _busy = false;
          _status = null;
          _used = kSwingCheckDailyLimit;
        });
      }
    } on SwingCheckRejected catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _status = null;
          _error = error.message;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _status = null;
          _error = 'The swing check did not finish. The clip was not kept.';
        });
      }
    } finally {
      _cancel = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Swing check'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: Text('Loading'))
            : Padding(
                padding: const EdgeInsets.all(16),
                child: _result == null ? _guide(context) : _done(context),
              ),
      ),
    );
  }

  Widget _guide(BuildContext context) {
    if (!_online) {
      return const Text(
        'Connect to the internet to check a swing. The clip is not kept on this phone.',
        key: ValueKey('swing-check-offline'),
      );
    }
    if (!_session.isDurableAccount) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            kSwingCheckPrivacyCopy,
            key: ValueKey('swing-check-privacy'),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            key: const ValueKey('swing-check-sign-in'),
            onPressed: _signIn,
            child: const Text('Sign in'),
          ),
        ],
      );
    }
    if (_used >= kSwingCheckDailyLimit) {
      return const Text(
        '3 swing checks used today.',
        key: ValueKey('swing-check-quota'),
      );
    }
    if (!_optedIn) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            kSwingCheckPrivacyCopy,
            key: ValueKey('swing-check-privacy'),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              OutlinedButton(
                key: const ValueKey('swing-check-opt-in-dismiss'),
                onPressed: () => Navigator.pop(context),
                child: const Text('Not now'),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                key: const ValueKey('swing-check-opt-in-continue'),
                onPressed: _optIn,
                child: const Text('Continue'),
              ),
            ],
          ),
        ],
      );
    }
    if (_busy) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(_status ?? 'Checking the swing',
              key: const ValueKey('swing-check-status')),
          const SizedBox(height: 16),
          OutlinedButton(
            key: const ValueKey('swing-check-cancel'),
            onPressed: () => _cancel?.cancel(),
            child: const Text('Cancel'),
          ),
        ],
      );
    }
    return ListView(
      children: [
        const Text(
          kSwingCheckPrivacyCopy,
          key: ValueKey('swing-check-privacy'),
        ),
        const SizedBox(height: 12),
        Text('Film one or two swings.',
            style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 12),
        _angleCard(
          angle: SwingCheckAngle.downTheLine,
          asset: kSwingCheckDownTheLineAsset,
          keyName: 'swing-check-angle-dtl',
        ),
        const SizedBox(height: 12),
        _angleCard(
          angle: SwingCheckAngle.faceOn,
          asset: kSwingCheckFaceOnAsset,
          keyName: 'swing-check-angle-face',
        ),
        if (_todaySessionId != null) ...[
          const SizedBox(height: 8),
          FilterChip(
            key: const ValueKey('swing-check-link-session'),
            label: const Text("Link to today's range session"),
            selected: _linkSession,
            onSelected: (selected) => setState(() => _linkSession = selected),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, key: const ValueKey('swing-check-error')),
        ],
        const SizedBox(height: 16),
        ElevatedButton(
          key: const ValueKey('swing-check-pick-video'),
          onPressed: _angle == null ? null : _choose,
          child: const Text('Choose a clip'),
        ),
      ],
    );
  }

  Widget _angleCard({
    required SwingCheckAngle angle,
    required String asset,
    required String keyName,
  }) {
    final selected = _angle == angle;
    return InkWell(
      key: ValueKey(keyName),
      onTap: () => setState(() => _angle = angle),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            width: selected ? 2 : 1,
            color: selected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).dividerColor,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SwingCheckArt(asset: asset, label: angle.label),
              const SizedBox(height: 4),
              Text(angle.label, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }

  Widget _done(BuildContext context) {
    final result = _result!;
    return ListView(
      children: [
        Text(
          result.feelCue,
          key: const ValueKey('swing-check-feel-cue'),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        SwingCheckDiaryBody(
          data: result.post,
          breakdownKey: const ValueKey('swing-check-breakdown'),
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          key: const ValueKey('swing-check-done'),
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
