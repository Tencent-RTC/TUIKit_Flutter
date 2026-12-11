import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

typedef _BeautyLevels = ({double smooth, double whiteness, double ruddy});

_BeautyLevels? _suspendedBeautyLevels;
bool? _beautyEnabled;

class BeautyPC extends StatefulWidget {
  const BeautyPC({super.key});

  @override
  State<BeautyPC> createState() => _BeautyPCState();
}

class _BeautyPCState extends State<BeautyPC> {
  late final BaseBeautyStore _store;
  late final BaseBeautyState _beauty;
  late bool _enabled;
  late _BeautyLevels _levels;
  bool _restoring = false;

  @override
  void initState() {
    super.initState();
    _store = BaseBeautyStore.shared;
    _beauty = _store.baseBeautyState;
    final sdkLevels = _readSdkLevels();
    final hasSdkEffect = _hasEffect(sdkLevels);
    _enabled = hasSdkEffect || (_beautyEnabled ?? false);
    _beautyEnabled = _enabled;
    _levels = hasSdkEffect ? sdkLevels : _suspendedBeautyLevels ?? sdkLevels;
    if (hasSdkEffect) {
      _suspendedBeautyLevels = null;
    }
    _beauty.smoothLevel.addListener(_onBeautyChanged);
    _beauty.whitenessLevel.addListener(_onBeautyChanged);
    _beauty.ruddyLevel.addListener(_onBeautyChanged);
  }

  @override
  void dispose() {
    _beauty.smoothLevel.removeListener(_onBeautyChanged);
    _beauty.whitenessLevel.removeListener(_onBeautyChanged);
    _beauty.ruddyLevel.removeListener(_onBeautyChanged);
    super.dispose();
  }

  _BeautyLevels _readSdkLevels() => (
    smooth: _beauty.smoothLevel.value,
    whiteness: _beauty.whitenessLevel.value,
    ruddy: _beauty.ruddyLevel.value,
  );

  void _onBeautyChanged() {
    if (!_enabled) {
      return;
    }
    final sdkLevels = _readSdkLevels();
    if (_restoring) {
      if (_levelsMatch(sdkLevels, _levels)) {
        _restoring = false;
        _suspendedBeautyLevels = null;
      }
      return;
    }
    if (sdkLevels != _levels && mounted) {
      setState(() => _levels = sdkLevels);
    }
  }

  void _applyLevels(_BeautyLevels levels) {
    _store.setSmoothLevel(levels.smooth);
    _store.setWhitenessLevel(levels.whiteness);
    _store.setRuddyLevel(levels.ruddy);
  }

  void _setEnabled(bool value) {
    if (value == _enabled) {
      return;
    }
    _beautyEnabled = value;
    if (value) {
      final levels = _suspendedBeautyLevels ?? _levels;
      _restoring = _hasEffect(levels);
      setState(() => _enabled = true);
      if (_restoring) {
        _applyLevels(levels);
      } else {
        _suspendedBeautyLevels = null;
      }
      return;
    }

    _suspendedBeautyLevels = _levels;
    _restoring = false;
    setState(() => _enabled = false);
    _applyLevels((smooth: 0, whiteness: 0, ruddy: 0));
  }

  void _reset() {
    _suspendedBeautyLevels = null;
    _restoring = false;
    setState(() => _levels = (smooth: 0, whiteness: 0, ruddy: 0));
    _store.reset();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _BeautyHeader(
          enabled: _enabled,
          onReset: _reset,
          onEnabledChanged: _setEnabled,
        ),
        _BeautyControls(
          enabled: _enabled,
          controls: [
            _BeautyControl(
              label: l10n.beautySmooth,
              value: _toDisplayLevel(_levels.smooth),
              onChanged: (value) => _store.setSmoothLevel(_toSdkLevel(value)),
            ),
            _BeautyControl(
              label: l10n.beautyWhitening,
              value: _toDisplayLevel(_levels.whiteness),
              onChanged: (value) =>
                  _store.setWhitenessLevel(_toSdkLevel(value)),
            ),
            _BeautyControl(
              label: l10n.beautyRuddy,
              value: _toDisplayLevel(_levels.ruddy),
              onChanged: (value) => _store.setRuddyLevel(_toSdkLevel(value)),
            ),
          ],
        ),
      ],
    );
  }
}

class _BeautyHeader extends StatelessWidget {
  const _BeautyHeader({
    required this.enabled,
    required this.onReset,
    required this.onEnabledChanged,
  });

  final bool enabled;
  final VoidCallback onReset;
  final ValueChanged<bool> onEnabledChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.beautyTitle,
              style: TextStyle(
                fontSize: tokens.fontSizes.medium,
                color: tokens.colors.foregroundPrimary,
              ),
            ),
          ),
          _ResetButton(label: l10n.beautyReset, onPressed: onReset),
          const SizedBox(width: 8),
          RoomKitSwitch(
            checked: enabled,
            semanticsLabel: l10n.beautyTitle,
            onChanged: onEnabledChanged,
          ),
        ],
      ),
    );
  }
}

class _ResetButton extends StatelessWidget {
  const _ResetButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return RoomKitPressable(
      onPressed: onPressed,
      semanticsLabel: label,
      builder: (context, isHovered, _) => Container(
        width: 26,
        height: 26,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isHovered
              ? tokens.colors.backgroundSurface
              : Colors.transparent,
          borderRadius: BorderRadius.circular(tokens.radii.small),
        ),
        child: RoomKitIcon(
          name: RoomKitIconName.reset,
          size: 16,
          color: isHovered
              ? tokens.colors.foregroundPrimary
              : tokens.colors.foregroundSecondary,
        ),
      ),
    );
  }
}

class _BeautyControls extends StatelessWidget {
  const _BeautyControls({required this.enabled, required this.controls});

  final bool enabled;
  final List<_BeautyControl> controls;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = MediaQuery.sizeOf(context).width <= 520 ? 1 : 2;
        const horizontalGap = 28.0;
        final width =
            (constraints.maxWidth - horizontalGap * (columns - 1)) / columns;
        return Wrap(
          spacing: horizontalGap,
          runSpacing: 4,
          children: [
            for (final control in controls)
              SizedBox(
                width: width,
                child: _BeautyControlRow(control: control, enabled: enabled),
              ),
          ],
        );
      },
    );
  }
}

class _BeautyControlRow extends StatelessWidget {
  const _BeautyControlRow({required this.control, required this.enabled});

  final _BeautyControl control;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final isEnglish =
        Localizations.localeOf(context).languageCode.toLowerCase() == 'en';
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: IgnorePointer(
        ignoring: !enabled,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            spacing: 10,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(minWidth: isEnglish ? 72 : 36),
                child: Text(
                  control.label,
                  style: TextStyle(
                    fontSize: tokens.fontSizes.medium,
                    color: tokens.colors.foregroundSecondary,
                  ),
                ),
              ),
              Expanded(
                child: Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: RoomKitSlider(
                        value: control.value,
                        semanticsLabel: control.label,
                        onInput: enabled ? control.onChanged : null,
                      ),
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 20),
                      child: Text(
                        control.value.round().toString(),
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: tokens.fontSizes.small,
                          fontWeight: FontWeight.w500,
                          color: tokens.colors.foregroundTertiary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BeautyControl {
  const _BeautyControl({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;
}

double _toDisplayLevel(double value) =>
    (value.clamp(0, 9) / 9 * 100).roundToDouble();

double _toSdkLevel(double value) => value.clamp(0, 100) / 100 * 9;

bool _hasEffect(_BeautyLevels levels) =>
    levels.smooth > 0 || levels.whiteness > 0 || levels.ruddy > 0;

bool _levelsMatch(_BeautyLevels first, _BeautyLevels second) =>
    (first.smooth - second.smooth).abs() < 0.001 &&
    (first.whiteness - second.whiteness).abs() < 0.001 &&
    (first.ruddy - second.ruddy).abs() < 0.001;
