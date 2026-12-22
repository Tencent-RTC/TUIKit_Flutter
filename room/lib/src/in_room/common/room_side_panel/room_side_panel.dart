import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

final class RoomSidePanelTab {
  const RoomSidePanelTab({
    required this.id,
    required this.label,
    required this.icon,
    this.content,
  });

  final String id;
  final String label;
  final RoomKitIconName icon;

  final Widget? content;
}

class RoomSidePanel extends StatelessWidget {
  const RoomSidePanel({
    super.key,
    required this.tabs,
    required this.openedIds,
    required this.activeId,
    required this.onSelect,
    required this.onClose,
    required this.onCloseAll,
  });

  final List<RoomSidePanelTab> tabs;

  final List<String> openedIds;

  final String? activeId;

  final ValueChanged<String> onSelect;
  final ValueChanged<String> onClose;
  final VoidCallback onCloseAll;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final skin = tokens.skin;
    final openedTabs = [
      for (final id in openedIds)
        for (final tab in tabs)
          if (tab.id == id) tab,
    ];
    if (openedTabs.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: skin.sidebarBackground,
        border: skin.sidebarBorder,
        borderRadius: BorderRadius.circular(skin.sidebarRadius),
        boxShadow: skin.sidebarShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SidePanelHeader(
            tabs: openedTabs,
            activeId: activeId,
            onSelect: onSelect,
            onClose: onClose,
            onCloseAll: onCloseAll,
          ),
          Expanded(
            child: _SidePanelBody(tabs: openedTabs, activeId: activeId),
          ),
        ],
      ),
    );
  }
}

class _SidePanelBody extends StatelessWidget {
  const _SidePanelBody({required this.tabs, required this.activeId});

  final List<RoomSidePanelTab> tabs;
  final String? activeId;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        for (final tab in tabs)
          Offstage(
            key: ValueKey(tab.id),
            offstage: tab.id != activeId,
            child: TickerMode(
              enabled: tab.id == activeId,
              child:
                  tab.content ??
                  Center(
                    child: Text(
                      tab.label,
                      style: TextStyle(
                        fontSize: tokens.fontSizes.medium,
                        color: tokens.colors.foregroundSecondary,
                      ),
                    ),
                  ),
            ),
          ),
      ],
    );
  }
}

class _SidePanelHeader extends StatelessWidget {
  const _SidePanelHeader({
    required this.tabs,
    required this.activeId,
    required this.onSelect,
    required this.onClose,
    required this.onCloseAll,
  });

  final List<RoomSidePanelTab> tabs;
  final String? activeId;
  final ValueChanged<String> onSelect;
  final ValueChanged<String> onClose;
  final VoidCallback onCloseAll;

  @override
  Widget build(BuildContext context) {
    final colors = RoomKitTheme.of(context).colors;

    return Container(
      height: 44,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SidePanelTabs(
              tabs: tabs,
              activeId: activeId,
              onSelect: onSelect,
              onClose: onClose,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4, right: 8),
            child: _SidePanelCloseButton(onPressed: onCloseAll),
          ),
        ],
      ),
    );
  }
}

class _SidePanelTabs extends StatefulWidget {
  const _SidePanelTabs({
    required this.tabs,
    required this.activeId,
    required this.onSelect,
    required this.onClose,
  });

  final List<RoomSidePanelTab> tabs;
  final String? activeId;
  final ValueChanged<String> onSelect;
  final ValueChanged<String> onClose;

  @override
  State<_SidePanelTabs> createState() => _SidePanelTabsState();
}

class _SidePanelTabsState extends State<_SidePanelTabs> {
  final _viewportKey = GlobalKey();
  final _tabKeys = <String, GlobalKey>{};
  double _indicatorLeft = 0;
  double _indicatorWidth = 0;

  @override
  void initState() {
    super.initState();
    _scheduleIndicatorUpdate();
  }

  @override
  void didUpdateWidget(covariant _SidePanelTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    _tabKeys.removeWhere((id, _) => !widget.tabs.any((tab) => tab.id == id));
    _scheduleIndicatorUpdate();
  }

  void _scheduleIndicatorUpdate() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        return;
      }
      final activeContext = _tabKeys[widget.activeId]?.currentContext;
      if (activeContext != null) {
        await Scrollable.ensureVisible(
          activeContext,
          duration: Duration.zero,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      }
      if (!mounted) {
        return;
      }
      final viewportContext = _viewportKey.currentContext;
      final measuredActiveContext = _tabKeys[widget.activeId]?.currentContext;
      final activeBox = measuredActiveContext?.findRenderObject() as RenderBox?;
      final viewportBox = viewportContext?.findRenderObject() as RenderBox?;
      if (activeBox == null || viewportBox == null) {
        if (_indicatorWidth != 0) {
          setState(() => _indicatorWidth = 0);
        }
        return;
      }
      final left = activeBox
          .localToGlobal(Offset.zero, ancestor: viewportBox)
          .dx;
      final width = activeBox.size.width;
      if (left != _indicatorLeft || width != _indicatorWidth) {
        setState(() {
          _indicatorLeft = left;
          _indicatorWidth = width;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = RoomKitTheme.of(context).colors;

    return Stack(
      key: _viewportKey,
      children: [
        Positioned.fill(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var index = 0; index < widget.tabs.length; index++) ...[
                  if (index > 0) const SizedBox(width: 4),
                  _SidePanelTab(
                    key: _tabKeys.putIfAbsent(
                      widget.tabs[index].id,
                      GlobalKey.new,
                    ),
                    tab: widget.tabs[index],
                    isActive: widget.tabs[index].id == widget.activeId,
                    onSelect: () => widget.onSelect(widget.tabs[index].id),
                    onClose: () => widget.onClose(widget.tabs[index].id),
                  ),
                ],
              ],
            ),
          ),
        ),
        AnimatedPositioned(
          left: _indicatorLeft,
          bottom: 0,
          width: _indicatorWidth,
          height: 2,
          duration: const Duration(milliseconds: 350),
          curve: const Cubic(0.16, 1, 0.3, 1),
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.accent,
                borderRadius: BorderRadius.circular(
                  RoomKitTheme.of(context).radii.small,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SidePanelTab extends StatelessWidget {
  const _SidePanelTab({
    super.key,
    required this.tab,
    required this.isActive,
    required this.onSelect,
    required this.onClose,
  });

  final RoomSidePanelTab tab;
  final bool isActive;
  final VoidCallback onSelect;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final activeColor = tokens.isLight ? colors.accent : colors.accentHover;

    return RoomKitPressable(
      onPressed: onSelect,
      selected: isActive,
      builder: (context, isHovered, _) {
        final foreground = isActive
            ? activeColor
            : isHovered
            ? colors.foregroundPrimary
            : colors.foregroundSecondary;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: 44,
          padding: const EdgeInsets.only(left: 12),
          color: isHovered ? colors.backgroundSurface : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Opacity(
                opacity: isActive ? 1 : 0.7,
                child: RoomKitIcon(name: tab.icon, size: 14, color: foreground),
              ),
              Text(
                tab.label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: tokens.fontSizes.medium,
                  fontWeight: FontWeight.w500,
                  height: 1,
                  letterSpacing: tokens.fontSizes.medium * -0.005,
                  color: foreground,
                ),
              ),
              IgnorePointer(
                ignoring: !isHovered,
                child: RoomKitPressable(
                  onPressed: onClose,
                  semanticsLabel: AppLocalizations.of(context).roomCommonClose,
                  builder: (context, isCloseHovered, _) => SizedBox.square(
                    dimension: 12,
                    child: AnimatedOpacity(
                      opacity: isHovered
                          ? isCloseHovered
                                ? 1
                                : 0.72
                          : 0,
                      duration: const Duration(milliseconds: 120),
                      child: RoomKitIcon(
                        name: RoomKitIconName.close,
                        size: 8,
                        color: foreground,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SidePanelCloseButton extends StatelessWidget {
  const _SidePanelCloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;

    return RoomKitPressable(
      onPressed: onPressed,
      semanticsLabel: AppLocalizations.of(context).roomCommonClose,
      builder: (context, isHovered, isPressed) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 20,
        height: 20,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isPressed
              ? colors.backgroundPressed
              : isHovered
              ? colors.backgroundHoverStrong
              : null,
          borderRadius: BorderRadius.circular(tokens.radii.small),
        ),
        child: RoomKitIcon(
          name: RoomKitIconName.close,
          size: 12,
          color: isHovered
              ? colors.foregroundPrimary
              : colors.foregroundTertiary,
        ),
      ),
    );
  }
}
