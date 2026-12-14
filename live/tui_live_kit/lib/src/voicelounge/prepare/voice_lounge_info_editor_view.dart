library;

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../common/theme/live_toast_view.dart';
import '../settings/voice_lounge_settings.dart';
import '../../common/live_kit_resources.dart';

class VoiceLoungeInfoEditorView extends StatefulWidget {
  const VoiceLoungeInfoEditorView({
    super.key,
    required this.config,
    required this.hostName,
    this.controller,
    this.focusNode,
    this.title,
    this.onRoomNameChanged,
    this.onSelectTopic,
    this.onChangeCover,
  });

  final VoiceLoungeConfig config;
  final String hostName;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? title;
  final ValueChanged<String>? onRoomNameChanged;
  final VoidCallback? onSelectTopic;
  final VoidCallback? onChangeCover;

  @override
  VoiceLoungeInfoEditorViewState createState() =>
      VoiceLoungeInfoEditorViewState();
}

class VoiceLoungeInfoEditorViewState extends State<VoiceLoungeInfoEditorView> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();
  late final FocusNode _focus = widget.focusNode ?? FocusNode();
  final LiveToastController _toast = LiveToastController();
  late VoiceLoungeConfig _config;
  late String _hostName;
  late final _PrepareNameFormatter _formatter = _PrepareNameFormatter(() {
    _toast.show(vlFormat('tuilivekit.voicelounge.prepare.room_name_byte_limit',
        const <String>['100']));
  });

  String get roomName => _controller.text;

  @override
  void initState() {
    super.initState();
    _config = widget.config;
    _hostName = widget.hostName;
    _setContent(widget.title ??
        (_controller.text.isEmpty
            ? _config.displayRoomName(_hostName)
            : _controller.text));
  }

  @override
  void didUpdateWidget(VoiceLoungeInfoEditorView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _config = widget.config;
    _hostName = widget.hostName;
    if (oldWidget.title != widget.title && widget.title != null) {
      setRoomName(widget.title!);
    } else if (!_focus.hasFocus &&
        (oldWidget.config.roomName != _config.roomName ||
            oldWidget.hostName != _hostName)) {
      _setContent(_config.displayRoomName(_hostName));
    }
  }

  void bind(VoiceLoungeConfig config, {required String hostName}) {
    setState(() {
      _config = config;
      _hostName = hostName;
      if (!_focus.hasFocus) _setContent(config.displayRoomName(hostName));
    });
  }

  void endRoomNameEditing() => _focus.unfocus();

  void setRoomName(String name) {
    endRoomNameEditing();
    _setContent(name);
  }

  void _setContent(String name) {
    final String text = _PrepareNameFormatter.prefix(name, 100);
    if (_controller.text == text) return;
    _controller.value = TextEditingValue(
        text: text, selection: TextSelection.collapsed(offset: text.length));
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    if (widget.focusNode == null) _focus.dispose();
    _toast.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String topic = _config.topic.trim();
    final String topicLabel = topic.isEmpty
        ? vl('tuilivekit.voicelounge.prepare.topic_placeholder')
        : vlFormat(
            'tuilivekit.voicelounge.prepare.topic_picked', <String>[topic]);
    return Stack(children: <Widget>[
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: <Widget>[
        Semantics(
          button: true,
          label: vl('tuilivekit.voicelounge.prepare.change_cover'),
          child: GestureDetector(
            key: const ValueKey<String>('voice_lounge_change_cover'),
            onTap: widget.onChangeCover,
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                        color: Color(0x66000000),
                        offset: Offset(0, 6),
                        blurRadius: 9),
                  ]),
              child: Container(
                decoration: BoxDecoration(
                    color: const Color(0xFF2A2F45),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0x29FFFFFF))),
                clipBehavior: Clip.antiAlias,
                child: Stack(fit: StackFit.expand, children: <Widget>[
                  if (_config.coverURL.isNotEmpty)
                    Image.network(_config.coverURL,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox.shrink()),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      height: 20,
                      color: const Color(0x8C000000),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                              vl('tuilivekit.voicelounge.prepare.change_cover'),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.5))),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
            child: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                            child: TextField(
                          controller: _controller,
                          focusNode: _focus,
                          maxLines: 2,
                          minLines: 1,
                          keyboardType: TextInputType.multiline,
                          textInputAction: TextInputAction.done,
                          inputFormatters: <TextInputFormatter>[_formatter],
                          onChanged: widget.onRoomNameChanged,
                          onSubmitted: (_) => endRoomNameEditing(),
                          cursorColor: Colors.white,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              height: 1.2,
                              fontWeight: FontWeight.w600),
                          decoration: const InputDecoration(
                              isCollapsed: true,
                              contentPadding: EdgeInsets.zero,
                              border: InputBorder.none),
                        )),
                        Semantics(
                          button: true,
                          label: vl(
                              'tuilivekit.voicelounge.prepare.edit_room_name'),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _focus.requestFocus,
                            child: SizedBox(
                                width: 23,
                                height: 23,
                                child: Align(
                                    alignment: Alignment.centerRight,
                                    child: _infoIcon(
                                        'edit', 15, const Color(0xB3FFFFFF)))),
                          ),
                        ),
                      ]),
                ),
                Container(
                    height: 1,
                    margin: const EdgeInsets.only(top: 10),
                    color: const Color(0x38FFFFFF)),
                const SizedBox(height: 8),
                Semantics(
                  button: true,
                  label: topicLabel,
                  child: GestureDetector(
                    onTap: widget.onSelectTopic,
                    child: Container(
                      height: 28,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                          color: const Color(0x0FFFFFFF),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0x2EFFFFFF))),
                      child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            _infoIcon('topic', 17, const Color(0xC7FFFFFF)),
                            const SizedBox(width: 6),
                            Flexible(
                                child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 160),
                              child: Text(topicLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: Color(0xC7FFFFFF),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500)),
                            )),
                            const SizedBox(width: 6),
                            _infoIcon('arrow', 13, const Color(0xC7FFFFFF)),
                          ]),
                    ),
                  ),
                ),
              ]),
        )),
      ]),
      Positioned.fill(child: LiveToastView(controller: _toast)),
    ]);
  }
}

Widget _infoIcon(String name, double size, Color color) =>
    Image.asset('assets/livekit_voiceprepare_$name.png',
        package: 'tencent_live_uikit', width: size, height: size, color: color);

class _PrepareNameFormatter extends TextInputFormatter {
  _PrepareNameFormatter(this.onLimitExceeded);
  final VoidCallback onLimitExceeded;
  String _committed = '';

  static String prefix(String text, int budget) {
    final StringBuffer result = StringBuffer();
    for (final String character in text.characters) {
      final int length = utf8.encode(character).length;
      if (length > budget) break;
      result.write(character);
      budget -= length;
    }
    return result.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    if (oldValue.composing.isCollapsed &&
        utf8.encode(oldValue.text).length <= 100) {
      _committed = oldValue.text;
    }
    if (!newValue.composing.isCollapsed) return newValue;
    if (utf8.encode(newValue.text).length <= 100) {
      _committed = newValue.text;
      return newValue;
    }
    onLimitExceeded();
    if (oldValue.composing.isCollapsed && oldValue.selection.isValid) {
      final int start = oldValue.selection.start;
      final String before = oldValue.text.substring(0, start);
      final String after = oldValue.text.substring(oldValue.selection.end);
      final int end = newValue.text.length - after.length;
      if (end >= start &&
          newValue.text.startsWith(before) &&
          newValue.text.endsWith(after)) {
        return _limited(before, newValue.text.substring(start, end), after);
      }
    }
    final List<String> previous = _committed.characters.toList();
    final List<String> updated = newValue.text.characters.toList();
    int leading = 0;
    while (leading < previous.length &&
        leading < updated.length &&
        previous[leading] == updated[leading]) {
      leading++;
    }
    int trailing = 0;
    while (trailing < previous.length - leading &&
        trailing < updated.length - leading &&
        previous[previous.length - 1 - trailing] ==
            updated[updated.length - 1 - trailing]) {
      trailing++;
    }
    return _limited(
        updated.take(leading).join(),
        updated.sublist(leading, updated.length - trailing).join(),
        updated.skip(updated.length - trailing).join());
  }

  TextEditingValue _limited(String before, String insertion, String after) {
    final int budget =
        (100 - utf8.encode(before).length - utf8.encode(after).length)
            .clamp(0, 100);
    final String accepted = prefix(insertion, budget);
    _committed = before + accepted + after;
    return TextEditingValue(
        text: _committed,
        selection:
            TextSelection.collapsed(offset: before.length + accepted.length));
  }
}
