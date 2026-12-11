import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/popup/popup.dart';
import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

class RoomKitWheelColumn {
  const RoomKitWheelColumn({
    required this.labels,
    required this.initialIndex,
    this.flex = 1,
    this.unit = '',
  });

  final List<String> labels;
  final int initialIndex;
  final double flex;
  final String unit;
}

class RoomKitWheelPicker extends StatefulWidget {
  const RoomKitWheelPicker({
    super.key,
    required this.open,
    required this.title,
    required this.columns,
    required this.onConfirm,
    required this.onClose,
  });

  final bool open;
  final String title;
  final List<RoomKitWheelColumn> columns;
  final ValueChanged<List<int>> onConfirm;
  final VoidCallback onClose;

  @override
  State<RoomKitWheelPicker> createState() => _RoomKitWheelPickerState();
}

class _RoomKitWheelPickerState extends State<RoomKitWheelPicker> {
  static const _rowHeight = 48.0;

  List<FixedExtentScrollController> _controllers = [];

  @override
  void initState() {
    super.initState();
    _resetControllers();
  }

  @override
  void didUpdateWidget(covariant RoomKitWheelPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open && !oldWidget.open) {
      _resetControllers();
    }
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  void _disposeControllers() {
    for (final controller in _controllers) {
      controller.dispose();
    }
  }

  void _resetControllers() {
    _disposeControllers();
    _controllers = [
      for (final column in widget.columns)
        FixedExtentScrollController(initialItem: column.initialIndex),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = RoomKitTheme.of(context).colors;
    final l10n = AppLocalizations.of(context);
    return RoomKitPopup(
      open: widget.open,
      title: widget.title,
      onClose: (_) => widget.onClose(),
      start: RoomKitPopupButton(
        label: l10n.roomCommonCancel,
        onPressed: widget.onClose,
      ),
      end: RoomKitPopupButton(
        label: l10n.roomCommonConfirm,
        isPrimary: true,
        onPressed: () => widget.onConfirm([
          for (final controller in _controllers) controller.selectedItem,
        ]),
      ),
      child: Container(
        height: 240,
        margin: const EdgeInsets.only(top: 4, bottom: 12),
        child: Stack(
          children: [
            Positioned(
              left: 12,
              right: 12,
              top: 96,
              height: _rowHeight,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.backgroundCanvas,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x00000000),
                  Color(0xFF000000),
                  Color(0xFF000000),
                  Color(0x00000000),
                ],
                stops: [0, 0.18, 0.82, 1],
              ).createShader(bounds),
              child: Row(
                children: [
                  for (var i = 0; i < widget.columns.length; i++)
                    Expanded(
                      flex: (widget.columns[i].flex * 100).round(),
                      child: _WheelColumn(
                        column: widget.columns[i],
                        controller: _controllers[i],
                        rowHeight: _rowHeight,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WheelColumn extends StatelessWidget {
  const _WheelColumn({
    required this.column,
    required this.controller,
    required this.rowHeight,
  });

  final RoomKitWheelColumn column;
  final FixedExtentScrollController controller;
  final double rowHeight;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    return ListWheelScrollView.useDelegate(
      controller: controller,
      itemExtent: rowHeight,
      diameterRatio: 1000,
      physics: const FixedExtentScrollPhysics(),
      childDelegate: ListWheelChildBuilderDelegate(
        childCount: column.labels.length,
        builder: (context, index) => ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final isSelected =
                (controller.hasClients
                    ? controller.selectedItem
                    : column.initialIndex) ==
                index;
            return Center(
              child: Text.rich(
                TextSpan(
                  text: column.labels[index],
                  children: [
                    if (isSelected && column.unit.isNotEmpty)
                      TextSpan(
                        text: column.unit,
                        style: TextStyle(fontSize: tokens.fontSizes.medium),
                      ),
                  ],
                ),
                maxLines: 1,
                style: TextStyle(
                  fontSize: tokens.fontSizes.large,
                  fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                  color: isSelected
                      ? colors.foregroundPrimary
                      : colors.foregroundPrimary.withValues(alpha: 0.38),
                  decoration: TextDecoration.none,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
