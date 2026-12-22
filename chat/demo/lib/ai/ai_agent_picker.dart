import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tencent_chat_uikit/tencent_chat_uikit.dart';

import '../common/language/gen/demo_localizations.dart';
import 'custom_bot_dialog.dart';
import 'support_agent_catalog.dart';

class AIAgentPicker {
  AIAgentPicker._();

  /// 快速体验引导、自定义助手弹窗共用的品牌色（这两个弹窗还是原来的紫色系）。
  static const Color brandPurple = Color(0xFF7B5CFF);
  static const Color brandBlue = Color(0xFF2EC5FF);

  /// 头像/加号底色的主色透明度（约 12%），浅到不抢文本。
  static Color _primaryTile(Color primary) => primary.withAlpha(31);

  static Future<bool> show(BuildContext context, Rect anchor) async {
    final colors = BaseThemeProvider.colorsOf(context);
    final l10n = DemoLocalizations.of(context);
    final action = await showGeneralDialog<_MenuAction>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 150),
      pageBuilder: (dialogContext, _, __) => CustomSingleChildLayout(
        delegate: _BelowAnchorLayout(anchor),
        child: _AgentMenu(
          colors: colors,
          l10n: l10n,
          onAction: (action) => Navigator.of(dialogContext).pop(action),
        ),
      ),
      transitionBuilder: (_, animation, __, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      ),
    );
    if (action == null || !context.mounted) return false;
    switch (action.kind) {
      case _MenuKind.builtIn:
        await SupportAgentCatalog.setSelectedBotUserID(action.agent!.imUserId);
        return true;
      case _MenuKind.custom:
        final customID = SupportAgentCatalog.customBotUserID;
        if (customID.isEmpty) return CustomBotDialog.show(context);
        await SupportAgentCatalog.setSelectedBotUserID(customID);
        return true;
      case _MenuKind.editCustom:
        return CustomBotDialog.show(context);
    }
  }
}

enum _MenuKind { builtIn, custom, editCustom }

class _MenuAction {
  const _MenuAction(this.kind, [this.agent]);

  final _MenuKind kind;
  final AIAssistantAgent? agent;
}

class _AgentMenu extends StatelessWidget {
  const _AgentMenu({
    required this.colors,
    required this.l10n,
    required this.onAction,
  });

  final SemanticColorScheme colors;
  final DemoLocalizations l10n;
  final ValueChanged<_MenuAction> onAction;

  @override
  Widget build(BuildContext context) {
    final customSelected = SupportAgentCatalog.isCustomSelected;
    final boundID = SupportAgentCatalog.agents.isEmpty
        ? null
        : SupportAgentCatalog.agents.first.imUserId;
    final customID = SupportAgentCatalog.customBotUserID;
    final configured = customID.isNotEmpty;
    return Material(
      color: colors.bgColorDialog,
      elevation: 12,
      shadowColor: Colors.black38,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.strokeColorSecondary),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 280,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                child: Text(l10n.aiAgentPickerTitle,
                    style: TextStyle(
                        fontSize: 12, color: colors.textColorSecondary)),
              ),
              for (final agent in SupportAgentCatalog.directory)
                _row(
                  icon: _builtInIcon(agent),
                  title: agent.displayName,
                  selected: !customSelected && agent.imUserId == boundID,
                  onTap: () => onAction(_MenuAction(_MenuKind.builtIn, agent)),
                ),
              Container(
                height: 1,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                color: colors.strokeColorSecondary,
              ),
              _row(
                icon: const _CustomIcon(),
                title: l10n.aiAgentCustomTitle,
                subtitle: configured
                    ? (SupportAgentCatalog.customAgent?.displayName ?? customID)
                    : l10n.aiAgentCustomDesc,
                selected: customSelected,
                trailing: GestureDetector(
                  onTap: () =>
                      onAction(const _MenuAction(_MenuKind.editCustom)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 6),
                    child: Text(
                      configured
                          ? l10n.aiAgentCustomEdit
                          : l10n.aiAgentCustomGo,
                      style: TextStyle(
                          fontSize: 13,
                          color: colors.buttonColorPrimaryDefault),
                    ),
                  ),
                ),
                onTap: () => onAction(const _MenuAction(_MenuKind.custom)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row({
    required Widget icon,
    required String title,
    String? subtitle,
    required bool selected,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        color: selected ? colors.listColorHover : null,
        padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 12, 10),
        child: Row(
          children: [
            SizedBox.square(dimension: 32, child: icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      color: colors.textColorPrimary,
                    ),
                  ),
                  if (subtitle != null && subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12, color: colors.textColorSecondary),
                    ),
                ],
              ),
            ),
            if (selected)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 8),
                child: Text('✓',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: colors.buttonColorPrimaryDefault)),
              ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing],
          ],
        ),
      ),
    );
  }

  /// Built-in assistant: primary-tinted circle with the first character.
  Widget _builtInIcon(AIAssistantAgent agent) {
    final name = agent.displayName.trim();
    final primary = colors.buttonColorPrimaryDefault;
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AIAgentPicker._primaryTile(primary),
      ),
      child: Text(
        name.isEmpty ? '' : name.characters.first,
        style: TextStyle(
            fontSize: 14, fontWeight: FontWeight.bold, color: primary),
      ),
    );
  }
}

/// Custom assistant: dashed circle with a plus, set apart from built-ins.
class _CustomIcon extends StatelessWidget {
  const _CustomIcon();

  @override
  Widget build(BuildContext context) {
    final primary = BaseThemeProvider.colorsOf(context).buttonColorPrimaryDefault;
    return CustomPaint(
      painter: _DashedCirclePainter(primary),
      child: Center(
        child: Text('+', style: TextStyle(fontSize: 18, color: primary)),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  _DashedCirclePainter(this.primary);

  final Color primary;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 0.5;
    final stroke = Paint()
      ..color = primary.withAlpha(90)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    const dash = 3.0, gap = 2.0;
    final count = (2 * math.pi * radius / (dash + gap)).floor();
    final sweep = 2 * math.pi / count;
    final rect = Rect.fromCircle(center: center, radius: radius);
    for (var i = 0; i < count; i++) {
      canvas.drawArc(
          rect, i * sweep, sweep * dash / (dash + gap), false, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BelowAnchorLayout extends SingleChildLayoutDelegate {
  _BelowAnchorLayout(this.anchor);

  static const double _margin = 8;
  static const double _gap = 4;

  final Rect anchor;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(Size(constraints.maxWidth - _margin * 2,
          constraints.maxHeight - anchor.bottom - _gap - _margin));

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final maxX = math.max(_margin, size.width - childSize.width - _margin);
    final x = (anchor.center.dx - childSize.width / 2).clamp(_margin, maxX);
    return Offset(x, anchor.bottom + _gap);
  }

  @override
  bool shouldRelayout(_BelowAnchorLayout oldDelegate) =>
      anchor != oldDelegate.anchor;
}
