library;

import 'package:flutter/material.dart';

import '../settings/voice_lounge_settings.dart';
import '../../common/live_kit_resources.dart';

class VoiceLoungeSeatPreviewView extends StatelessWidget {
  const VoiceLoungeSeatPreviewView({
    super.key,
    this.layout = VoiceLoungeSeatLayout.oneV8,
  });

  final VoiceLoungeSeatLayout layout;

  @override
  Widget build(BuildContext context) {
    if (layout == VoiceLoungeSeatLayout.duo) return const SizedBox.shrink();
    final bool column = layout == VoiceLoungeSeatLayout.oneV8x;
    final int start = layout == VoiceLoungeSeatLayout.twoV8 ? 2 : 1;
    final Widget seats = column
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (int offset = 0; offset < 8; offset++) ...<Widget>[
                if (offset > 0) const SizedBox(height: 4),
                _SeatPreviewCell(index: start + offset, column: true),
              ],
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (int row = 0; row < 2; row++) ...<Widget>[
                if (row > 0) const SizedBox(height: 14),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    for (int cell = 0; cell < 4; cell++)
                      _SeatPreviewCell(index: start + row * 4 + cell),
                  ],
                ),
              ],
            ],
          );
    return ExcludeSemantics(
      child: IgnorePointer(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.topCenter,
          child: seats,
        ),
      ),
    );
  }
}

class _SeatPreviewCell extends StatelessWidget {
  const _SeatPreviewCell({required this.index, this.column = false});

  final int index;
  final bool column;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 75,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x09FFFFFF),
                border: Border.all(color: const Color(0x13FFFFFF)),
              ),
              alignment: Alignment.center,
              child: Image.asset(
                'assets/livekit_voiceprepare_seat_mic.png',
                package: 'tencent_live_uikit',
                width: 16,
                height: 16,
                color: const Color(0x66FFFFFF),
              ),
            ),
            SizedBox(height: column ? 2 : 6),
            Text(
              vlFormat('tuilivekit.voicelounge.prepare.seat_label',
                  <String>['$index']),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0x70FFFFFF),
                fontSize: 12,
                height: 1.2,
              ),
            ),
          ],
        ),
      );
}
