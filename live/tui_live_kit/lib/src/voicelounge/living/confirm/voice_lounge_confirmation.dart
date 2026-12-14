library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../common/theme/bottom_sheet_background_view.dart';
import '../../../common/theme/live_theme.dart';
import '../../../common/live_kit_resources.dart';
import '../../voice_lounge_session.dart';
import '../../settings/theme/voice_lounge_theme.dart';
import '../../../pusher/living/end_confirm/pusher_end_confirmation_view.dart';

Future<T?> showVoiceLoungeSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  VoiceLoungeSession? session,
}) {
  final VoiceLoungeSession resolved = session ?? VoiceLoungeScope.of(context);
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: LiveTheme.sheetScrim,
    elevation: 0,
    isScrollControlled: true,
    showDragHandle: false,
    clipBehavior: Clip.none,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (BuildContext sheetContext) => VoiceLoungeScope(
      session: resolved,
      child: BottomSheetTheme(
        child: Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            const Positioned.fill(
              child: BottomSheetBackgroundView(child: SizedBox.shrink()),
            ),
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
              child: Builder(builder: builder),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<bool?> showVoiceLoungeConfirm({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
}) {
  final Color confirmColor = VoiceLoungeTheme(VoiceLoungeScope.of(context).config.skin).mid;
  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: false,
    barrierLabel: '',
    barrierColor: LiveTheme.sheetScrim,
    transitionDuration: const Duration(milliseconds: 200),
    transitionBuilder: (context, animation, _, child) => FadeTransition(
      opacity: animation,
      child: ScaleTransition(scale: Tween<double>(begin: 0.92, end: 1).animate(animation), child: child),
    ),
    pageBuilder: (BuildContext dialogContext, _, __) {
      final double width = math.min(300, MediaQuery.sizeOf(dialogContext).width - 80);
      return Center(
        child: Material(
          type: MaterialType.transparency,
          child: DefaultTextStyle(
            style: const TextStyle(decoration: TextDecoration.none),
            child: Container(
              width: width,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              decoration: BoxDecoration(
                color: VoiceLoungeTheme.dialogBackground,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: VoiceLoungeTheme.overlayHair),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
                Text(title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                Text(message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xB3FFFFFF), fontSize: 14, height: 1.4)),
                const SizedBox(height: 22),
                Row(children: <Widget>[
                  Expanded(
                      child: _DialogButton(
                          label: vl('tuilivekit.voicelounge.common.cancel'),
                          color: VoiceLoungeTheme.overlayBase,
                          onTap: () => Navigator.of(dialogContext).pop(false))),
                  const SizedBox(width: 12),
                  Expanded(
                      child: _DialogButton(
                          label: confirmLabel,
                          color: confirmColor,
                          onTap: () => Navigator.of(dialogContext).pop(true))),
                ]),
              ]),
            ),
          ),
        ),
      );
    },
  );
}

Future<void> showVoiceLoungeEndConfirm({
  required BuildContext context,
  required VoidCallback onEnd,
}) {
  final int viewers = VoiceLoungeScope.of(context).stores?.audience.liveAudienceState.audienceCount.value ?? 0;
  return showGeneralDialog<void>(
    context: context,
    barrierLabel: '',
    barrierColor: Colors.transparent,
    transitionDuration: Duration.zero,
    pageBuilder: (BuildContext dialogContext, _, __) => Material(
      type: MaterialType.transparency,
      child: DefaultTextStyle(
        style: const TextStyle(decoration: TextDecoration.none),
        child: PusherEndConfirmationView(
          viewerCount: viewers,
          onDismiss: () => Navigator.of(dialogContext).pop(),
          onConfirmEnd: onEnd,
        ),
      ),
    ),
  );
}

class _DialogButton extends StatelessWidget {
  const _DialogButton({required this.label, required this.color, required this.onTap});

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
          child: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
        ),
      );
}
