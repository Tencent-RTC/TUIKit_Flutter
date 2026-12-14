library;

import '../living/confirm/voice_lounge_confirmation.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../pusher/prepare/pusher_cover_picker_view.dart';
import '../settings/theme/voice_lounge_theme_select_panel.dart';
import '../settings/topic/voice_lounge_topic_panel.dart';
import '../settings/theme/voice_lounge_background_view.dart';
import '../settings/voice_lounge_settings.dart';
import '../../common/live_kit_resources.dart';
import '../voice_lounge_session.dart';
import '../settings/theme/voice_lounge_theme.dart';
import 'voice_lounge_seat_preview_view.dart';
import 'voice_lounge_info_editor_view.dart';
import 'voice_lounge_host_hero_view.dart';
import 'voice_lounge_prepare_more_panel.dart';

class VoiceLoungePrepareView extends StatefulWidget {
  const VoiceLoungePrepareView({
    super.key,
    this.title,
    this.accessoryView,
    this.onExit,
    this.onStart,
    this.active = true,
  });

  final String? title;
  final Widget? accessoryView;
  final VoidCallback? onExit;
  final ValueChanged<VoiceLoungeConfig>? onStart;
  final bool active;

  @override
  VoiceLoungePrepareViewState createState() => VoiceLoungePrepareViewState();
}

class VoiceLoungePrepareViewState extends State<VoiceLoungePrepareView> {
  final TextEditingController _nameController = TextEditingController();
  final FocusNode _nameFocus = FocusNode();
  final GlobalKey<VoiceLoungeInfoEditorViewState> _infoEditorKey = GlobalKey<VoiceLoungeInfoEditorViewState>();
  final GlobalKey<VoiceLoungeHostHeroViewState> _heroKey = GlobalKey<VoiceLoungeHostHeroViewState>();
  bool _didLoadDefaults = false;
  bool _showCover = false;

  String get title => _nameController.text;

  void setTitle(String title) {
    _infoEditorKey.currentState?.setRoomName(title);
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    session.updateConfig(session.config.copyWith(roomName: this.title));
  }

  @override
  void deactivate() {
    _nameFocus.unfocus();
    super.deactivate();
  }

  void setActive(bool active) => _heroKey.currentState?.setActive(active);

  @override
  void didUpdateWidget(VoiceLoungePrepareView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.title != widget.title && widget.title != null) {
      _infoEditorKey.currentState?.setRoomName(widget.title!);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didLoadDefaults) return;
    _didLoadDefaults = true;
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    _nameController.text = widget.title ?? session.config.displayRoomName(session.hostName);
    unawaited(_loadSavedDefaults(session));
  }

  Future<void> _loadSavedDefaults(VoiceLoungeSession session) async {
    final VoiceLoungeSeatLayout? layout = await VoiceLoungePreferences.loadDefaultLayout(session.identity);
    final VoiceLoungeTranscriberDefaults? transcriber =
        await VoiceLoungePreferences.loadTranscriberDefaults(session.identity);
    if (!mounted) return;
    VoiceLoungeConfig config = session.config;
    if (layout != null) config = config.copyWith(seatLayout: layout);
    if (transcriber != null) {
      config = config.copyWith(
        isTranscriberEnabled: transcriber.isEnabled,
        transcriberShowOriginal: transcriber.showOriginal,
        transcriberScale: transcriber.scale,
        transcriberLanguage: transcriber.language,
      );
    }
    if (layout != null || transcriber != null) session.updateConfig(config);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _commitName(VoiceLoungeSession session) {
    _nameFocus.unfocus();
    session.updateConfig(session.config.copyWith(roomName: _nameController.text));
  }

  void _openSheet(WidgetBuilder builder) {
    _nameFocus.unfocus();
    unawaited(showVoiceLoungeSheet<void>(context: context, builder: builder));
  }

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final VoiceLoungeConfig config = session.config;
    return VoiceLoungeBackgroundView(
      background: config.background,
      dimColor: const Color(0x6B0D0E14),
      child: Material(
        color: Colors.transparent,
        child: Stack(fit: StackFit.expand, children: <Widget>[
          CustomMultiChildLayout(
            delegate: _PrepareLayout(
                layout: config.seatLayout,
                padding: MediaQuery.paddingOf(context),
                hasAccessory: widget.accessoryView != null),
            children: <Widget>[
              LayoutId(id: _PrepareSlot.seats, child: VoiceLoungeSeatPreviewView(layout: config.seatLayout)),
              LayoutId(
                  id: _PrepareSlot.hero,
                  child: VoiceLoungeHostHeroView(
                      key: _heroKey,
                      hostName: session.hostName,
                      avatarURL: session.hostAvatarURL,
                      skin: config.skin,
                      layout: config.seatLayout,
                      active: widget.active)),
              LayoutId(
                id: _PrepareSlot.info,
                child: VoiceLoungeInfoEditorView(
                  key: _infoEditorKey,
                  config: config,
                  hostName: session.hostName,
                  title: widget.title,
                  controller: _nameController,
                  focusNode: _nameFocus,
                  onRoomNameChanged: (String name) => session.updateConfig(session.config.copyWith(roomName: name)),
                  onChangeCover: () {
                    deactivate();
                    setState(() => _showCover = true);
                  },
                  onSelectTopic: () => _openSheet((context) => const VoiceLoungeTopicPanel()),
                ),
              ),
              LayoutId(
                id: _PrepareSlot.close,
                child: Semantics(
                  button: true,
                  label: vl('tuilivekit.voicelounge.common.close'),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      deactivate();
                      if (widget.onExit != null) {
                        widget.onExit!();
                      } else {
                        unawaited(Navigator.of(context).maybePop());
                      }
                    },
                    child: Center(child: _nativeIcon('close', 24)),
                  ),
                ),
              ),
              if (widget.accessoryView != null) LayoutId(id: _PrepareSlot.accessory, child: widget.accessoryView!),
              LayoutId(
                id: _PrepareSlot.actions,
                child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _PrepareAction(
                          label: vl('tuilivekit.voicelounge.prepare.background'),
                          icon: 'background',
                          onTap: () => _openSheet((context) => const VoiceLoungeThemeSelectPanel())),
                      const SizedBox(width: 30),
                      _PrepareAction(
                          label: vl('tuilivekit.voicelounge.common.more'),
                          icon: 'more',
                          onTap: () => _openSheet((context) => const VoiceLoungePrepareMorePanel())),
                    ]),
              ),
              LayoutId(
                id: _PrepareSlot.start,
                child: _StartLiveButton(
                    skin: config.skin,
                    onTap: () {
                      _commitName(session);
                      if (widget.onStart != null) {
                        widget.onStart!(session.config);
                      } else {
                        session.start();
                      }
                    }),
              ),
            ],
          ),
          if (_showCover)
            PusherCoverPickerView(
                selectedCoverURL: config.coverURL,
                onSelect: (String url) => session.updateConfig(session.config.copyWith(coverURL: url)),
                onDismiss: () => setState(() => _showCover = false)),
        ]),
      ),
    );
  }
}

enum _PrepareSlot { info, hero, seats, close, accessory, actions, start }

class _PrepareLayout extends MultiChildLayoutDelegate {
  _PrepareLayout({required this.layout, required this.padding, required this.hasAccessory});
  final VoiceLoungeSeatLayout layout;
  final EdgeInsets padding;
  final bool hasAccessory;

  @override
  void performLayout(Size size) {
    final double contentWidth = math.max(0, size.width - 40);
    final Size start = layoutChild(_PrepareSlot.start, BoxConstraints.tight(Size(contentWidth, 52)));
    final double startTop = size.height - padding.bottom - 7 - start.height;
    positionChild(_PrepareSlot.start, Offset(20, startTop));
    final Size actions = layoutChild(_PrepareSlot.actions, BoxConstraints.loose(Size(contentWidth, size.height)));
    final double actionsTop = startTop - 41 - actions.height;
    positionChild(_PrepareSlot.actions, Offset((size.width - actions.width) / 2, actionsTop));
    final double infoTop = padding.top + (hasAccessory ? 85 : 49);
    final Size info = layoutChild(
        _PrepareSlot.info,
        BoxConstraints(
            minWidth: math.max(0, size.width - 48), maxWidth: math.max(0, size.width - 48), maxHeight: size.height));
    positionChild(_PrepareSlot.info, Offset(24, infoTop));
    final Size hero = layoutChild(
        _PrepareSlot.hero, BoxConstraints(minWidth: size.width, maxWidth: size.width, maxHeight: size.height));
    final double infoBottom = infoTop + info.height;
    double heroTop;
    if (layout == VoiceLoungeSeatLayout.oneV8x) {
      final double seatsTop = infoBottom + 16;
      final Size seats = layoutChild(
          _PrepareSlot.seats,
          BoxConstraints.loose(
              Size(math.max(0, math.min(75, size.width / 2 - 56)), math.max(0, actionsTop - 16 - seatsTop))));
      positionChild(_PrepareSlot.seats, Offset(size.width - 24 - seats.width, seatsTop));
      heroTop = math.max(infoBottom + 36, seatsTop + (seats.height - hero.height) / 2);
    } else {
      final Size seats = layoutChild(
          _PrepareSlot.seats,
          BoxConstraints.loose(
              Size(math.min(300, contentWidth), math.max(0, actionsTop - 16 - (infoBottom + 36 + hero.height + 16)))));
      final double maximumHeroTop = actionsTop - 16 - seats.height - 16 - hero.height;
      heroTop = math.max(infoBottom + 36, math.min(infoTop + 210, maximumHeroTop));
      final double seatsTop =
          math.max(heroTop + hero.height + 16, math.min(heroTop + hero.height + 20, actionsTop - 16 - seats.height));
      positionChild(_PrepareSlot.seats, Offset((size.width - seats.width) / 2, seatsTop));
    }
    positionChild(_PrepareSlot.hero, Offset(0, heroTop));
    layoutChild(_PrepareSlot.close, BoxConstraints.tight(const Size(44, 44)));
    positionChild(_PrepareSlot.close, Offset(padding.left + 8, padding.top + 4));
    if (hasChild(_PrepareSlot.accessory)) {
      layoutChild(
          _PrepareSlot.accessory, BoxConstraints.tight(Size(math.max(0, size.width - padding.horizontal - 120), 48)));
      positionChild(_PrepareSlot.accessory, Offset(padding.left + 60, padding.top + 4));
    }
  }

  @override
  bool shouldRelayout(_PrepareLayout oldDelegate) =>
      oldDelegate.layout != layout || oldDelegate.padding != padding || oldDelegate.hasAccessory != hasAccessory;
}

class _StartLiveButton extends StatelessWidget {
  const _StartLiveButton({required this.skin, required this.onTap});
  final VoiceLoungeSkin skin;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeTheme theme = VoiceLoungeTheme(skin);
    return Semantics(
      button: true,
      label: vl('tuilivekit.voicelounge.prepare.start'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: LinearGradient(
                  begin: Alignment.bottomLeft, end: Alignment.topRight, colors: <Color>[theme.deep, theme.mid]),
              boxShadow: <BoxShadow>[
                BoxShadow(color: theme.deep.withAlpha(102), offset: const Offset(0, 8), blurRadius: 14),
              ]),
          padding: const EdgeInsets.all(1),
          child: Container(
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                gradient: LinearGradient(
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                    colors: <Color>[theme.deep, theme.mid, theme.light],
                    stops: const <double>[0, 0.55, 1])),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
              Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: <BoxShadow>[BoxShadow(color: Color(0xD9FFFFFF), blurRadius: 4)])),
              const SizedBox(width: 8),
              Flexible(
                  child: Text(vl('tuilivekit.voicelounge.prepare.start'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600))),
            ]),
          ),
        ),
      ),
    );
  }
}

Widget _nativeIcon(String name, double size) => Image.asset('assets/livekit_voiceprepare_$name.png',
    package: 'tencent_live_uikit', width: size, height: size, color: const Color(0xEBFFFFFF));

class _PrepareAction extends StatelessWidget {
  const _PrepareAction({required this.label, required this.icon, required this.onTap});

  final String label;
  final String icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 30, maxWidth: 72),
            child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
              SizedBox(width: 30, height: 30, child: Center(child: _nativeIcon(icon, 26))),
              const SizedBox(height: 7),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xBFFFFFFF), fontSize: 13, fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      );
}
