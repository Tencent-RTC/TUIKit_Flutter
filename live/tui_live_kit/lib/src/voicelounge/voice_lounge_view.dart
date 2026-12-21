library;

import 'package:flutter/material.dart';

import '../common/theme/live_toast_view.dart';
import 'living/end/voice_lounge_audience_end_view.dart';
import 'living/voice_lounge_living_view.dart';
import 'prepare/voice_lounge_prepare_view.dart';
import 'summary/voice_lounge_summary_view.dart';
import 'voice_lounge_session.dart';

class VoiceLoungeView extends StatefulWidget {
  const VoiceLoungeView({
    super.key,
    required this.liveID,
    required this.role,
    this.onClose,
    this.onSwitchLive,
    this.onError,
    this.prepareTitle,
    this.prepareAccessoryView,
    this.session,
  });

  final String liveID;
  final VoiceLoungeRole role;
  final VoidCallback? onClose;
  final void Function(String liveID)? onSwitchLive;
  final void Function(String message)? onError;
  final String? prepareTitle;
  final Widget? prepareAccessoryView;
  final VoiceLoungeSession? session;

  @override
  State<VoiceLoungeView> createState() => _VoiceLoungeViewState();
}

class _VoiceLoungeViewState extends State<VoiceLoungeView> {
  late final VoiceLoungeSession _session;
  final LiveToastController _toast = LiveToastController();
  int _toastToken = 0;
  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    _session = widget.session ??
        VoiceLoungeSession(
          liveID: widget.liveID,
          role: widget.role,
          onClose: widget.onClose,
          onSwitchLive: widget.onSwitchLive,
          onError: widget.onError,
        );
    if (widget.role != VoiceLoungeRole.host) {
      _session.start();
      _hasStarted = true;
    }
  }

  @override
  void dispose() {
    _toast.dispose();
    if (widget.session == null) {
      _session.dispose();
    }
    super.dispose();
  }

  bool _handleBack() {
    switch (_session.stage) {
      case VoiceLoungeStage.prepare:
        return false;
      case VoiceLoungeStage.living:
        return true;
      case VoiceLoungeStage.summary:
        _session.closeSummary();
        return true;
      case VoiceLoungeStage.audienceEnd:
        _session.leave();
        return true;
      case VoiceLoungeStage.closed:
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return VoiceLoungeScope(
      session: _session,
      child: ListenableBuilder(
        listenable: _session,
        builder: (BuildContext context, Widget? child) {
          if (!_hasStarted &&
              widget.role == VoiceLoungeRole.host &&
              _session.stage != VoiceLoungeStage.prepare) {
            _hasStarted = true;
          }
          _syncToast();
          return PopScope<Object?>(
            canPop: _session.stage == VoiceLoungeStage.prepare || _session.stage == VoiceLoungeStage.closed,
            onPopInvokedWithResult: (bool didPop, Object? result) {
              if (!didPop) {
                _handleBack();
              }
            },
            child: Stack(fit: StackFit.expand, children: <Widget>[
              Positioned.fill(child: _stageWidget()),
              Positioned.fill(child: LiveToastView(controller: _toast)),
            ]),
          );
        },
      ),
    );
  }

  void _syncToast() {
    if (_session.toastToken == _toastToken) return;
    _toastToken = _session.toastToken;
    final String? message = _session.toastMessage;
    if (message != null) _toast.show(message);
  }

  Widget _stageWidget() {
    switch (_session.stage) {
      case VoiceLoungeStage.prepare:
        return VoiceLoungePrepareView(
          title: widget.prepareTitle,
          accessoryView: widget.prepareAccessoryView,
        );
      case VoiceLoungeStage.living:
        return const VoiceLoungeLivingView();
      case VoiceLoungeStage.summary:
        return const VoiceLoungeSummaryView();
      case VoiceLoungeStage.audienceEnd:
        return const VoiceLoungeAudienceEndView();
      case VoiceLoungeStage.closed:
        return const SizedBox.shrink();
    }
  }
}
