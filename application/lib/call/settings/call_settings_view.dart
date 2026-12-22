import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tencent_calls_uikit/tencent_calls_uikit.dart' show TUICallKit;

import '../../common/app_strings.dart';

class CallSettingsView extends StatefulWidget {
  const CallSettingsView({super.key});

  static const _bannerKey = 'callkit.access.incomingBanner';
  static const _ringtoneKey = 'callkit.access.ringtone';
  static const _muteModeKey = 'callkit.access.muteMode';
  static const _rain = 'rain.mp3';
  static bool _floatButtonOn = true;
  static bool _blurBackgroundOn = true;

  static Future<void> applyRingtone(String ringtone) async {
    final path = ringtone == _rain
        ? await AudioCache.instance.loadPath('call/$_rain')
        : '';
    await TUICallKit.instance.setCallingBell(path);
  }

  static Future<void> restoreSettings() async {
    final preferences = await SharedPreferences.getInstance();
    final kit = TUICallKit.instance;
    kit.enableIncomingBanner(preferences.getBool(_bannerKey) ?? true);
    await kit.enableFloatWindow(_floatButtonOn);
    await kit.enableVirtualBackground(_blurBackgroundOn);
    await applyRingtone(preferences.getString(_ringtoneKey) ?? '');
  }

  @override
  State<CallSettingsView> createState() => _CallSettingsViewState();
}

class _CallSettingsViewState extends State<CallSettingsView> {
  static const _brand = Color(0xff1c66e6);
  final _preferences = SharedPreferences.getInstance();
  bool? _muted;
  bool? _bannerOn;
  String? _ringtone;

  Future<void> _selectRingtone(String current) async {
    var picked = current;
    String text(String key) => AppStrings.of(context, key);
    final selection = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (context) => StatefulBuilder(
        builder: (context, select) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 54,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(text('callChooseRingtone'),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.pop(
                            context, picked == current ? null : picked),
                        child: Text(
                            text(picked == current ? 'cancel' : 'callConfirm')),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xffeef0f2)),
              for (final option in ['', CallSettingsView._rain])
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  minTileHeight: 52,
                  title: Text(
                      option.isEmpty ? text('callSystemRingtone') : text('callRainRingtone'),
                      style: TextStyle(
                          fontSize: 15,
                          color: picked == option
                              ? _brand
                              : const Color(0xff18191c))),
                  trailing: picked == option
                      ? const Icon(Icons.check, color: _brand, size: 19)
                      : null,
                  onTap: () => select(() => picked = option),
                ),
            ],
          ),
        ),
      ),
    );
    if (selection == null) return;
    await CallSettingsView.applyRingtone(selection);
    await (await _preferences)
        .setString(CallSettingsView._ringtoneKey, selection);
    if (mounted) setState(() => _ringtone = selection);
  }

  @override
  Widget build(BuildContext context) {
    String text(String key) => AppStrings.of(context, key);
    const divider = Divider(height: 1, color: Color(0xffeef0f2));
    return Scaffold(
      backgroundColor: const Color(0xfff2f3f5),
      appBar: AppBar(
          title: Text(text('callMoreSettings')),
          centerTitle: true,
          backgroundColor: const Color(0xfff2f3f5)),
      body: FutureBuilder<SharedPreferences>(
        future: _preferences,
        builder: (context, snapshot) {
          final prefs = snapshot.data;
          if (prefs == null) return const SizedBox.shrink();
          final muted =
              _muted ?? prefs.getBool(CallSettingsView._muteModeKey) ?? false;
          final bannerOn =
              _bannerOn ?? prefs.getBool(CallSettingsView._bannerKey) ?? true;
          final ringtone =
              _ringtone ?? prefs.getString(CallSettingsView._ringtoneKey) ?? '';
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    ListTile(
                      minTileHeight: 52,
                      title: Text(text('callRingtone'),
                          style: const TextStyle(fontSize: 15)),
                      trailing: Text(
                          ringtone.isEmpty
                              ? text('callSystemRingtone')
                              : text('callRainRingtone'),
                          style: const TextStyle(
                              fontSize: 15, color: Color(0xff8f959e))),
                      onTap: () => _selectRingtone(ringtone),
                    ),
                    divider,
                    ListTile(
                      minTileHeight: 52,
                      title: Text(text('callMuted'),
                          style: const TextStyle(fontSize: 15)),
                      trailing: _toggle(text('callMuted'), muted, () async {
                        setState(() => _muted = !muted);
                        await TUICallKit.instance.enableMuteMode(!muted);
                        await prefs.setBool(
                            CallSettingsView._muteModeKey, !muted);
                      }),
                    ),
                    divider,
                    ListTile(
                      minTileHeight: 62,
                      title: Text(text('callIncomingBanner'),
                          style: const TextStyle(fontSize: 15)),
                      subtitle: Text(text('callIncomingBannerDescription'),
                          style: const TextStyle(
                              fontSize: 11, color: Color(0xffb7bdc2))),
                      trailing: _toggle(text('callIncomingBanner'), bannerOn,
                          () async {
                        setState(() => _bannerOn = !bannerOn);
                        TUICallKit.instance.enableIncomingBanner(!bannerOn);
                        await prefs.setBool(
                            CallSettingsView._bannerKey, !bannerOn);
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    ListTile(
                      minTileHeight: 52,
                      title: Text(text('callFloatButton'),
                          style: const TextStyle(fontSize: 15)),
                      trailing: _toggle(text('callFloatButton'),
                          CallSettingsView._floatButtonOn, () async {
                        final enable = !CallSettingsView._floatButtonOn;
                        setState(
                            () => CallSettingsView._floatButtonOn = enable);
                        await TUICallKit.instance.enableFloatWindow(enable);
                      }),
                    ),
                    divider,
                    ListTile(
                      minTileHeight: 52,
                      title: Text(text('callBlurBackground'),
                          style: const TextStyle(fontSize: 15)),
                      trailing: _toggle(text('callBlurBackground'),
                          CallSettingsView._blurBackgroundOn, () async {
                        final enable = !CallSettingsView._blurBackgroundOn;
                        setState(
                            () => CallSettingsView._blurBackgroundOn = enable);
                        await TUICallKit.instance.enableVirtualBackground(enable);
                      }),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _toggle(String label, bool isOn, VoidCallback onTap) => Semantics(
        toggled: isOn,
        label: label,
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: 46,
            height: 44,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 46,
                height: 28,
                alignment: isOn ? Alignment.centerRight : Alignment.centerLeft,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: isOn ? _brand : const Color(0xffe3e5e9),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                          color: Color(0x26000000),
                          blurRadius: 3,
                          offset: Offset(0, 1))
                    ],
                  ),
                  child: SizedBox.square(dimension: 24),
                ),
              ),
            ),
          ),
        ),
      );
}
