import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

import 'share_picker_models.dart';
import 'share_picker_parts.dart';

abstract final class _SharePickerDialogMetrics {
  static const sidePadding = 20.0;
  static const gridGap = 14.0;
  static const barWidth = 8.0;
}

class SharePickerDialog extends StatefulWidget {
  const SharePickerDialog({
    super.key,
    required this.sources,
    required this.apps,
    required this.windows,
    this.selectedId,
    this.appId,
    this.onClose,
    this.onStart,
  });

  final List<SharePickerItem> sources;
  final List<SharePickerApp> apps;
  final List<SharePickerItem> windows;

  final String? selectedId;

  final String? appId;

  final VoidCallback? onClose;
  final ValueChanged<SharePickerResult>? onStart;

  static Future<SharePickerResult?> show(
    BuildContext context, {
    required List<SharePickerItem> sources,
    required List<SharePickerApp> apps,
    required List<SharePickerItem> windows,
    String? selectedId,
    String? appId,
  }) {
    final tokens = RoomKitTheme.of(context);
    final callerThemes = InheritedTheme.capture(
      from: context,
      to: Navigator.of(context, rootNavigator: true).context,
    );
    return showGeneralDialog<SharePickerResult>(
      context: context,
      barrierDismissible: true,
      barrierLabel: AppLocalizations.of(context).roomCommonClose,
      barrierColor: tokens.colors.backgroundOverlay,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, _, _) {
        return callerThemes.wrap(
          Stack(
            children: [
              Positioned.fill(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                  child: const SizedBox.expand(),
                ),
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: SharePickerDialog(
                    sources: sources,
                    apps: apps,
                    windows: windows,
                    selectedId: selectedId,
                    appId: appId,
                    onClose: () => Navigator.of(dialogContext).pop(),
                    onStart: (result) =>
                        Navigator.of(dialogContext).pop(result),
                  ),
                ),
              ),
            ],
          ),
        );
      },
      transitionBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: const Cubic(0.16, 1, 0.3, 1),
        );
        return AnimatedBuilder(
          animation: curved,
          child: child,
          builder: (_, child) {
            final t = curved.value;
            return Opacity(
              opacity: t.clamp(0, 1),
              child: Transform.translate(
                offset: Offset(0, (1 - t) * 8),
                child: Transform.scale(scale: 0.96 + 0.04 * t, child: child),
              ),
            );
          },
        );
      },
    );
  }

  @override
  State<SharePickerDialog> createState() => _SharePickerDialogState();
}

class _SharePickerDialogState extends State<SharePickerDialog> {
  late String? _selectedId = widget.selectedId;
  late String? _appId = widget.appId;

  void _select(String id) => setState(() => _selectedId = id);

  void _start() {
    final id = _selectedId;
    final item = [
      ...widget.sources,
      ...widget.windows,
    ].where((item) => item.id == id).firstOrNull;
    if (item == null) {
      return;
    }
    widget.onStart?.call(SharePickerResult(item: item));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final l10n = AppLocalizations.of(context);
    final appId = _appId;
    final radius = tokens.radii.panel;

    return DefaultTextStyle.merge(
      style: TextStyle(
        fontSize: tokens.fontSizes.medium,
        height: 1.45,
        color: colors.foregroundPrimary,
        decoration: TextDecoration.none,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Container(
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: colors.backgroundSurface,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: colors.border),
            boxShadow: tokens.elevation.large,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHead(tokens, l10n),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    _SharePickerDialogMetrics.sidePadding,
                    0,
                    _SharePickerDialogMetrics.sidePadding,
                    16,
                  ),
                  child: _Grid(
                    columns: 3,
                    children: [
                      for (final item in widget.sources)
                        SharePickerCard(
                          item: item,
                          selected: item.id == _selectedId,
                          onTap: () => _select(item.id),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: _SharePickerDialogMetrics.sidePadding,
                  ),
                  child: SharePickerApps(
                    apps: widget.apps,
                    allLabel: l10n.screenShareAll,
                    selectedId: appId,
                    onSelect: (id) => setState(() => _appId = id),
                  ),
                ),
                SizedBox(
                  height: 272,
                  child: _WindowGrid(
                    windows: appId == null
                        ? widget.windows
                        : widget.windows
                              .where((w) => w.appId == appId)
                              .toList(),
                    apps: widget.apps,
                    selectedId: _selectedId,
                    onSelect: _select,
                  ),
                ),
                _buildFoot(tokens, l10n),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHead(RoomKitTokens tokens, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        _SharePickerDialogMetrics.sidePadding,
        18,
        _SharePickerDialogMetrics.sidePadding - 6,
        14,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.screenSharePickTitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: tokens.colors.foregroundPrimary,
                fontSize: tokens.fontSizes.large,
                fontWeight: FontWeight.w700,
                letterSpacing: tokens.fontSizes.large * -0.01,
                height: 1.45,
                decoration: TextDecoration.none,
              ),
            ),
          ),
          SharePickerClose(label: l10n.roomCommonClose, onTap: widget.onClose),
        ],
      ),
    );
  }

  Widget _buildFoot(RoomKitTokens tokens, AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        _SharePickerDialogMetrics.sidePadding,
        14,
        _SharePickerDialogMetrics.sidePadding,
        18,
      ),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: tokens.colors.border)),
      ),
      child: Row(
        children: [
          const Spacer(),
          RoomKitButton(
            variant: RoomKitButtonVariant.secondary,
            onPressed: widget.onClose,
            child: Text(l10n.roomCommonCancel),
          ),
          const SizedBox(width: 8),
          RoomKitButton(
            variant: RoomKitButtonVariant.primary,
            disabled: _selectedId == null,
            onPressed: _start,
            child: Text(l10n.screenShareStartConfirm),
          ),
        ],
      ),
    );
  }
}

class _WindowGrid extends StatefulWidget {
  const _WindowGrid({
    required this.windows,
    required this.apps,
    required this.selectedId,
    required this.onSelect,
  });

  final List<SharePickerItem> windows;
  final List<SharePickerApp> apps;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  @override
  State<_WindowGrid> createState() => _WindowGridState();
}

class _WindowGridState extends State<_WindowGrid> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final pill = Radius.circular(tokens.radii.pill);
    final apps = {for (final app in widget.apps) app.id: app};

    return Stack(
      children: [
        Positioned(
          top: 0,
          right: 0,
          bottom: 0,
          width: _SharePickerDialogMetrics.barWidth,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.backgroundHover,
              borderRadius: BorderRadius.all(pill),
            ),
          ),
        ),
        RawScrollbar(
          controller: _scroll,
          thumbVisibility: true,
          thickness: _SharePickerDialogMetrics.barWidth,
          radius: pill,
          thumbColor: colors.scrollbarThumb,
          crossAxisMargin: 0,
          mainAxisMargin: 0,
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(
              context,
            ).copyWith(scrollbars: false),
            child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(
                _SharePickerDialogMetrics.sidePadding,
                12,
                8 + _SharePickerDialogMetrics.barWidth,
                12,
              ),
              child: _Grid(
                columns: widget.windows.length <= 2 ? 2 : 3,
                children: [
                  for (final item in widget.windows)
                    SharePickerWindow(
                      item: item,
                      app: apps[item.appId],
                      selected: item.id == widget.selectedId,
                      onTap: () => widget.onSelect(item.id),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({required this.columns, required this.children});

  final int columns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: _SharePickerDialogMetrics.gridGap,
      children: [
        for (var start = 0; start < children.length; start += columns)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < columns; i++) ...[
                if (i > 0)
                  const SizedBox(width: _SharePickerDialogMetrics.gridGap),
                Expanded(
                  child: start + i < children.length
                      ? children[start + i]
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
      ],
    );
  }
}
