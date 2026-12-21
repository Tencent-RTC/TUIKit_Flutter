library;

import 'package:flutter/material.dart';

import '../../../common/live_kit_resources.dart';
import '../../voice_lounge_session.dart';
import '../../../common/ui/voice_lounge_ui.dart';
import '../theme/voice_lounge_theme.dart';

const int _topicMaxLength = 40;

const List<String> _presetIds = <String>[
  'tea',
  'icebreak',
  'awkward',
  'whatif',
  'latenight',
  'happy',
];

class VoiceLoungeTopicPanel extends StatefulWidget {
  const VoiceLoungeTopicPanel({super.key});

  @override
  State<VoiceLoungeTopicPanel> createState() => _VoiceLoungeTopicPanelState();
}

class _VoiceLoungeTopicPanelState extends State<VoiceLoungeTopicPanel> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  String _selectedText = '';

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _focusNode = FocusNode();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.text.isEmpty && _selectedText.isEmpty) {
      final String current = VoiceLoungeScope.of(context).config.topic;
      _selectedText = current;
      _controller.text = current;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String get _currentTopic => _controller.text.trim();

  int get _count => _currentTopic.characters.length;

  bool get _isOverLimit => _count > _topicMaxLength;

  void _syncSelection() {
    setState(() => _selectedText = _controller.text);
  }

  void _selectTopic(String text) {
    _controller.value = TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
    _syncSelection();
  }

  void _hideKeyboard() => _focusNode.unfocus();

  void _commit() {
    if (_isOverLimit) return;
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    session.updateConfig(session.config.copyWith(topic: _currentTopic));
    _hideKeyboard();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final VoiceLoungeTheme theme = VoiceLoungeTheme(session.config.skin);
    final Color accent = theme.mid;
    final bool over = _isOverLimit;
    final int count = _count;
    return SizedBox(
      key: const ValueKey<String>('voice_lounge_topic_fixed_height'),
      height: 560,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          top: false,
          child: Column(children: <Widget>[
            VoiceLoungeSheetHeader(title: vl('tuilivekit.voicelounge.topic.title')),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0x12FFFFFF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: count > 0 ? accent : Colors.transparent),
                ),
                child: Stack(children: <Widget>[
                  Positioned.fill(
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      maxLines: 1,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _hideKeyboard(),
                      onChanged: (_) => _syncSelection(),
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                      decoration: InputDecoration(
                        hintText: vl('tuilivekit.voicelounge.topic.placeholder'),
                        hintStyle: const TextStyle(color: Color(0x66FFFFFF), fontSize: 16),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.only(left: 14, right: 64),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 14,
                    top: 0,
                    bottom: 0,
                    width: 50,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        count > 0 ? '$count/$_topicMaxLength' : '',
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          color: over ? VoiceLoungeTheme.rose : const Color(0x66FFFFFF),
                          fontSize: 14,
                          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false, overscroll: false),
                  child: ListView.separated(
                    key: const ValueKey<String>('voice_lounge_topic_list'),
                    padding: EdgeInsets.zero,
                    itemCount: _presetIds.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final String id = _presetIds[index];
                      final String text = vl('tuilivekit.voicelounge.topic.preset_$id');
                      return _TopicRow(
                        key: ValueKey<String>('voice_lounge_topic_row_$id'),
                        tag: vl('tuilivekit.voicelounge.topic.preset_${id}_tag'),
                        text: text,
                        selected: _selectedText == text,
                        theme: theme,
                        onTap: () => _selectTopic(text),
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                over
                    ? vlFormat('tuilivekit.voicelounge.topic.over_limit_hint', <String>['$_topicMaxLength'])
                    : vl('tuilivekit.voicelounge.topic.footer'),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: over ? VoiceLoungeTheme.rose : const Color(0x7AFFFFFF),
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GestureDetector(
                key: const ValueKey<String>('voice_lounge_topic_confirm'),
                onTap: over ? null : _commit,
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: over ? VoiceLoungeTheme.rose.withAlpha(38) : accent,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text(
                    vl(over
                        ? 'tuilivekit.voicelounge.topic.over_limit'
                        : 'tuilivekit.voicelounge.topic.confirm'),
                    style: TextStyle(
                      color: over ? VoiceLoungeTheme.rose.withAlpha(153) : Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 34),
          ]),
        ),
      ),
    );
  }
}

class _TopicRow extends StatelessWidget {
  const _TopicRow({
    super.key,
    required this.tag,
    required this.text,
    required this.selected,
    required this.theme,
    required this.onTap,
  });

  final String tag;
  final String text;
  final bool selected;
  final VoiceLoungeTheme theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 56,
          padding: const EdgeInsets.only(left: 12, right: 14),
          decoration: BoxDecoration(
            color: selected ? theme.mid.withAlpha(31) : const Color(0x0DFFFFFF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? theme.mid : Colors.transparent),
          ),
          child: Row(children: <Widget>[
            Container(
              height: 22,
              constraints: const BoxConstraints(minWidth: 44),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: theme.mid.withAlpha(46),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                tag,
                style: TextStyle(color: theme.light, fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? theme.light : const Color(0xE6FFFFFF),
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 18,
              height: 18,
              child: selected
                  ? Image.asset('assets/livekit_summary_done.png',
                      package: 'tencent_live_uikit', width: 18, height: 18, color: theme.light)
                  : null,
            ),
          ]),
        ),
      );
}
