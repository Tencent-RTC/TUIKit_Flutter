library;

import '../../living/confirm/voice_lounge_confirmation.dart';
import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../voice_lounge_settings.dart';
import '../../../common/live_kit_resources.dart';
import '../../voice_lounge_session.dart';
import '../theme/voice_lounge_theme.dart';
import '../../../common/ui/voice_lounge_ui.dart';

class VoiceLoungeSeatLayoutPanel extends StatefulWidget {
  const VoiceLoungeSeatLayoutPanel({super.key});

  @override
  State<VoiceLoungeSeatLayoutPanel> createState() => _VoiceLoungeSeatLayoutPanelState();
}

class _VoiceLoungeSeatLayoutPanelState extends State<VoiceLoungeSeatLayoutPanel> {
  bool _saveAsDefault = false;
  bool _loaded = false;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    _saveAsDefault = session.stage == VoiceLoungeStage.prepare;
    unawaited(_loadDefault(session));
  }

  Future<void> _loadDefault(VoiceLoungeSession session) async {
    final VoiceLoungeSeatLayout? saved = await VoiceLoungePreferences.loadDefaultLayout(session.identity);
    if (mounted && saved != null) setState(() => _saveAsDefault = true);
  }

  Future<void> _commit(VoiceLoungeSeatLayout selected) async {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    if (_busy || selected == session.config.seatLayout) return;
    setState(() => _busy = true);
    try {
      final bool switchingToDuo = selected == VoiceLoungeSeatLayout.duo && session.stage == VoiceLoungeStage.living;
      if (switchingToDuo) {
        final bool? confirmed = await showVoiceLoungeConfirm(
            context: context,
            title: vl('tuilivekit.voicelounge.layout.duo_confirm_title'),
            message: vl('tuilivekit.voicelounge.layout.duo_confirm_message'),
            confirmLabel: vl('tuilivekit.voicelounge.layout.duo_confirm_confirm'));
        if (confirmed != true || !mounted) return;
        final LiveSeatStore? seat = session.stores?.seat;
        if (seat != null) {
          final List<SeatInfo> occupied = seat.liveSeatState.seatList.value
              .where((info) => info.userInfo.userID.isNotEmpty && info.userInfo.userID != session.hostUserID)
              .toList();
          for (final SeatInfo info in occupied) {
            await seat.kickUserOutOfSeat(info.userInfo.userID);
          }
        }
      }
      if (!mounted) return;
      session.updateConfig(session.config.copyWith(seatLayout: selected));
      await VoiceLoungePreferences.saveDefaultLayout(_saveAsDefault ? selected : null, session.identity);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final Color accent = VoiceLoungeTheme(session.config.skin).mid;
    return SafeArea(
      top: false,
      child: SizedBox(
        height: 270,
        child: Column(children: <Widget>[
          VoiceLoungeSheetHeader(title: vl('tuilivekit.voicelounge.layout.title')),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: <Widget>[
              for (final VoiceLoungeSeatLayout layout in VoiceLoungeSeatLayout.values) ...<Widget>[
                if (layout != VoiceLoungeSeatLayout.values.first) const SizedBox(width: 10),
                Expanded(
                    child: GestureDetector(
                  key: ValueKey<String>('voice_lounge_layout_${layout.rawValue}'),
                  onTap: _busy ? null : () => unawaited(_commit(layout)),
                  child: Container(
                    height: 128,
                    decoration: BoxDecoration(
                        color: const Color(0x47000000),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: session.config.seatLayout == layout ? accent : Colors.transparent, width: 1.5)),
                    child: Column(children: <Widget>[
                      const SizedBox(height: 14),
                      SizedBox(
                          width: 72,
                          height: 72,
                          child: CustomPaint(
                              painter: _LayoutPreviewPainter(
                                  layout, session.config.seatLayout == layout ? accent : Colors.white70))),
                      const SizedBox(height: 8),
                      Text(layout.displayName,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: const TextStyle(color: Colors.white70, fontSize: 10)),
                    ]),
                  ),
                )),
              ],
            ]),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            key: const ValueKey<String>('voice_lounge_layout_default'),
            onTap: _busy
                ? null
                : () {
                    setState(() => _saveAsDefault = !_saveAsDefault);
                    unawaited(VoiceLoungePreferences.saveDefaultLayout(
                        _saveAsDefault ? session.config.seatLayout : null, session.identity));
                  },
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
              Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                      color: _saveAsDefault ? accent : const Color(0x14FFFFFF), borderRadius: BorderRadius.circular(4)),
                  child: _saveAsDefault
                      ? Image.asset('assets/livekit_voicelounge_check.png',
                          package: 'tencent_live_uikit', width: 16, height: 16)
                      : null),
              const SizedBox(width: 8),
              Text(vl('tuilivekit.voicelounge.layout.default_hint'),
                  style: const TextStyle(color: Colors.white54, fontSize: 11)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _LayoutPreviewPainter extends CustomPainter {
  const _LayoutPreviewPainter(this.layout, this.accent);

  final VoiceLoungeSeatLayout layout;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint();
    void dot(double x, double y, Color color) {
      paint.color = color;
      canvas.drawCircle(Offset(x, y), 2, paint);
    }

    void grid() {
      for (int row = 0; row < 2; row++) {
        for (int col = 0; col < 4; col++) {
          dot(size.width / 2 - 18 + col * 12, 28 + row * 12, Colors.white54);
        }
      }
    }

    switch (layout) {
      case VoiceLoungeSeatLayout.oneV8:
        dot(size.width / 2, 10, accent);
        grid();
      case VoiceLoungeSeatLayout.oneV8x:
        dot(size.width * 0.25, size.height / 2, accent);
        for (int index = 0; index < 8; index++) {
          dot(size.width * 0.7, 8 + index * (size.height - 16) / 7, Colors.white54);
        }
      case VoiceLoungeSeatLayout.twoV8:
        dot(size.width / 2 - 6, 10, accent);
        dot(size.width / 2 + 6, 10, accent);
        grid();
      case VoiceLoungeSeatLayout.duo:
        final double mid = size.height / 2;
        dot(size.width * 0.22, mid, accent);
        dot(size.width * 0.78, mid, Colors.white54);
        final Path path = Path()
          ..moveTo(size.width * 0.3, mid)
          ..lineTo(size.width * 0.4, mid)
          ..lineTo(size.width * 0.45, mid - 6)
          ..lineTo(size.width * 0.5, mid + 6)
          ..lineTo(size.width * 0.55, mid - 4)
          ..lineTo(size.width * 0.6, mid)
          ..lineTo(size.width * 0.72, mid);
        canvas.drawPath(
            path,
            Paint()
              ..color = accent
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4);
    }
  }

  @override
  bool shouldRepaint(_LayoutPreviewPainter oldDelegate) => oldDelegate.layout != layout || oldDelegate.accent != accent;
}
