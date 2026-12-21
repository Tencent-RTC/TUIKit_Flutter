import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../../common/live_kit_resources.dart';
import '../../../common/theme/bottom_sheet_background_view.dart';
import '../../../common/theme/bottom_sheet_view.dart';
import '../../../common/theme/live_theme.dart';

class QualitySelection {
  static String? _activeKey;
  static String? _currentQuality;

  static String _key(AtomicPlayer player, String liveID) => '${player.hashCode}:$liveID';

  static String? resolve(AtomicPlayer player, String liveID, List<String> qualities) {
    final String key = _key(player, liveID);
    if (_activeKey != key) {
      _activeKey = key;
      _currentQuality = null;
    }
    final String? current = _currentQuality;
    if (current == null || !qualities.contains(current)) {
      _currentQuality = qualities.isEmpty ? null : qualities.first;
    }
    return _currentQuality;
  }

  static void select(AtomicPlayer player, String liveID, String quality) {
    _activeKey = _key(player, liveID);
    _currentQuality = quality;
  }
}

class QualityPanel extends StatefulWidget {
  const QualityPanel({
    super.key,
    required this.player,
    required this.liveID,
    required this.onDismiss,
    this.landscape = false,
  });

  final AtomicPlayer player;
  final String liveID;
  final VoidCallback onDismiss;
  final bool landscape;

  @override
  State<QualityPanel> createState() => QualityPanelState();
}

class QualityPanelState extends State<QualityPanel> {
  List<String> _qualities = <String>[];
  String? _currentQuality;

  @override
  void initState() {
    super.initState();
    refresh();
  }

  void refresh() {
    final List<String> qualities = <String>[];
    final Set<String> seen = <String>{};
    for (final VideoStream stream in widget.player.getStreamList()) {
      if (stream.quality.isNotEmpty && seen.add(stream.quality)) {
        qualities.add(stream.quality);
      }
    }
    qualities.sort((String a, String b) => _qualityValue(b) - _qualityValue(a));
    final String? current = QualitySelection.resolve(widget.player, widget.liveID, qualities);
    setState(() {
      _qualities = qualities;
      _currentQuality = current;
    });
  }

  void _select(String quality) {
    QualitySelection.select(widget.player, widget.liveID, quality);
    setState(() => _currentQuality = quality);
    widget.onDismiss();
    if (widget.liveID.isEmpty) return;
    widget.player.switchStream('livekit://liveid=${widget.liveID}?quality=$quality').ignore();
  }

  @override
  Widget build(BuildContext context) {
    return widget.landscape ? _buildLandscapePanel() : _buildPortraitPanel();
  }

  Widget _buildLandscapePanel() {
    return BottomSheetBackgroundView(
      child: Stack(
        children: <Widget>[
          Positioned(
            left: 30,
            top: 22,
            child: Text(
              LiveKitResources.localizedString('tuilivekit.player.more.quality'),
              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
          Positioned(
            left: 18,
            right: 18,
            top: 60,
            child: Column(
              children: <Widget>[
                for (int index = 0; index < _qualities.length; index++) ...<Widget>[
                  _qualityRow(_qualities[index]),
                  if (index < _qualities.length - 1) const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortraitPanel() {
    final double bottomSafe = MediaQuery.paddingOf(context).bottom;
    return BottomSheetView(
      sheetHeight: 64 + _qualities.length * (48 + 10) + 8 + bottomSafe,
      sheetTitle: LiveKitResources.localizedString('tuilivekit.player.more.quality'),
      onDismiss: widget.onDismiss,
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: 64, left: 16, right: 16),
          child: Column(
            children: <Widget>[
              for (int index = 0; index < _qualities.length; index++) ...<Widget>[
                _qualityRow(_qualities[index]),
                if (index < _qualities.length - 1) const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _qualityRow(String quality) {
    final bool selected = quality == _currentQuality;
    return GestureDetector(
      onTap: () => _select(quality),
      child: Container(
        height: 48,
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? LiveTheme.brandBlue : const Color(0x14FFFFFF),
            width: selected ? 1.5 : 1,
          ),
          color: selected ? null : const Color(0x0AFFFFFF),
          gradient: selected
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[Color(0x424A9EFF), Color(0x0F4A9EFF)],
                )
              : null,
        ),
        child: Text(
          _displayName(quality),
          style: TextStyle(
            color: selected ? const Color(0xFFFFFFFF) : const Color(0xBFFFFFFF),
            fontSize: 16,
            fontWeight: selected ? FontWeight.w500 : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  String _displayName(String quality) {
    final int value = _qualityValue(quality);
    final String key = value >= 1080
        ? 'tuilivekit.player.more.quality_fhd'
        : (value >= 720 ? 'tuilivekit.player.more.quality_hd' : 'tuilivekit.player.more.quality_sd');
    return LiveKitResources.localizedString(key);
  }

  int _qualityValue(String quality) {
    final String digits = quality.replaceAll(RegExp(r'\D'), '');
    return digits.isEmpty ? 0 : (int.tryParse(digits) ?? 0);
  }
}
