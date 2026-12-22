import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import '../../common/language/gen/chat_localizations.dart';

class MultiSelectBottomBar extends StatelessWidget {
  final int selectedCount;
  final VoidCallback onCancel;
  final VoidCallback onDelete;

  /// Single "Forward" action that asks for the forward type. Only shown
  /// when neither [onForwardIndividually] nor [onForwardMerged] is provided.
  final VoidCallback onForward;

  final VoidCallback? onForwardIndividually;

  final VoidCallback? onForwardMerged;
  final bool isDeleteEnabled;
  final bool isForwardEnabled;

  /// Whether to render "Cancel" inside the bar. Pass false when the host page
  /// provides its own cancel entry (e.g. ChatPage's navigation bar).
  final bool showCancelButton;

  const MultiSelectBottomBar({
    super.key,
    required this.selectedCount,
    required this.onCancel,
    required this.onDelete,
    required this.onForward,
    this.onForwardIndividually,
    this.onForwardMerged,
    this.isDeleteEnabled = true,
    this.isForwardEnabled = true,
    this.showCancelButton = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = BaseThemeProvider.colorsOf(context);
    final locale = ChatLocalizations.of(context);
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final canForward = isForwardEnabled && selectedCount > 0;
    final canDelete = isDeleteEnabled && selectedCount > 0;
    final hasSplitForward = onForwardIndividually != null || onForwardMerged != null;

    final actions = <Widget>[
      if (hasSplitForward) ...[
        if (onForwardIndividually != null)
          _buildActionButton(
            assetPath: 'chat_assets/icon/multi_select_forward.svg',
            label: locale.forwardIndividually,
            onTap: canForward ? onForwardIndividually : null,
            colors: colors,
          ),
        if (onForwardMerged != null)
          _buildActionButton(
            assetPath: 'chat_assets/icon/multi_select_forward_merged.svg',
            label: locale.forwardMerged,
            onTap: canForward ? onForwardMerged : null,
            colors: colors,
          ),
      ] else
        _buildActionButton(
          assetPath: 'chat_assets/icon/multi_select_forward.svg',
          label: locale.forward,
          onTap: canForward ? onForward : null,
          colors: colors,
        ),
      _buildActionButton(
        assetPath: 'chat_assets/icon/multi_select_delete.svg',
        label: locale.delete,
        onTap: canDelete ? onDelete : null,
        colors: colors,
      ),
    ];

    return Container(
      height: 56 + bottomPadding,
      padding: EdgeInsets.only(bottom: bottomPadding),
      decoration: BoxDecoration(
        color: colors.bgColorBottomBar,
        border: Border(
          top: BorderSide(
            color: colors.strokeColorPrimary,
            width: MetricsScheme.dividerThickness,
          ),
        ),
      ),
      child: Row(
        children: [
          for (final action in actions) Expanded(child: action),
          if (showCancelButton)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 16),
              child: TextButton(
                onPressed: onCancel,
                child: Text(
                  locale.cancel,
                  style: FontScheme.fontBody.copyWith(color: colors.textColorPrimary),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required String assetPath,
    required String label,
    required VoidCallback? onTap,
    required SemanticColorScheme colors,
  }) {
    final isEnabled = onTap != null;
    final color = isEnabled ? colors.textColorPrimary : colors.textColorDisable;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset(
            assetPath,
            package: 'tencent_chat_uikit',
            width: 28,
            height: 28,
            colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FontScheme.fontTag.copyWith(
              color: isEnabled ? colors.textColorSecondary : colors.textColorDisable,
            ),
          ),
        ],
      ),
    );
  }
}
