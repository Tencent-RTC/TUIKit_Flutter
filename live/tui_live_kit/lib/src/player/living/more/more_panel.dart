import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../../common/live_kit_resources.dart';
import '../../../common/theme/bottom_sheet_view.dart';
import 'quality_panel.dart';

/// Portrait "more" panel: the resolution entry opens the portrait QualityPanel.
/// The mini-player entry stays hidden, matching Android's MorePanel.
class MorePanel extends StatefulWidget {
  const MorePanel({
    super.key,
    required this.player,
    required this.liveID,
  });

  final AtomicPlayer player;
  final String liveID;

  @override
  State<MorePanel> createState() => MorePanelState();
}

class MorePanelState extends State<MorePanel> {
  bool _visible = false;
  bool _qualityPresented = false;

  bool get isPresented => _visible || _qualityPresented;

  void show() {
    if (isPresented) return;
    setState(() => _visible = true);
  }

  void dismissAll() {
    if (!isPresented) return;
    setState(() {
      _visible = false;
      _qualityPresented = false;
    });
  }

  void _dismissSheet() {
    if (!_visible) return;
    setState(() => _visible = false);
  }

  void _openQualityPanel() {
    setState(() {
      _visible = false;
      _qualityPresented = true;
    });
  }

  void _dismissQuality() {
    if (!_qualityPresented) return;
    setState(() => _qualityPresented = false);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        if (_visible)
          Positioned.fill(
            child: BottomSheetView(
              sheetHeight: 135 + MediaQuery.paddingOf(context).bottom,
              onDismiss: _dismissSheet,
              child: Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 16, top: 37),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[_moreItem()],
                  ),
                ),
              ),
            ),
          ),
        if (_qualityPresented)
          Positioned.fill(
            child: QualityPanel(
              player: widget.player,
              liveID: widget.liveID,
              onDismiss: _dismissQuality,
            ),
          ),
      ],
    );
  }

  Widget _moreItem() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _openQualityPanel,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0x14FFFFFF),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Image(
                image: LiveKitResources.image('more_quality'),
                width: 22,
                height: 22,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              LiveKitResources.localizedString('tuilivekit.player.more.resolution'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xBFFFFFFF), fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}
