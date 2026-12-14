library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../common/live_kit_resources.dart';
import '../../voice_lounge_session.dart';
import '../../../common/ui/voice_lounge_ui.dart';

const int _topicMaxLength = 40;

const List<String> _presetKeys = <String>[
  'tuilivekit.voicelounge.topic.preset_tea',
  'tuilivekit.voicelounge.topic.preset_icebreak',
  'tuilivekit.voicelounge.topic.preset_awkward',
  'tuilivekit.voicelounge.topic.preset_whatif',
  'tuilivekit.voicelounge.topic.preset_latenight',
  'tuilivekit.voicelounge.topic.preset_happy',
];

class VoiceLoungeTopicPanel extends StatefulWidget {
  const VoiceLoungeTopicPanel({super.key});

  @override
  State<VoiceLoungeTopicPanel> createState() => _VoiceLoungeTopicPanelState();
}

class _VoiceLoungeTopicPanelState extends State<VoiceLoungeTopicPanel> {
  late final TextEditingController _controller;
  bool _isOverLimit = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.text.isEmpty) {
      _controller.text = VoiceLoungeScope.of(context).config.topic;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _commit() async {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final String topic = _controller.text.trim();
    if (topic.length > _topicMaxLength) {
      setState(() {
        _isOverLimit = true;
      });
      return;
    }
    session.updateConfig(session.config.copyWith(topic: topic));
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, MediaQuery.of(context).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            VoiceLoungeSheetHeader(title: vl('tuilivekit.voicelounge.topic.title')),
            TextField(
              controller: _controller,
              maxLines: 3,
              autofocus: true,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: vl('tuilivekit.voicelounge.topic.placeholder'),
                hintStyle: const TextStyle(color: Colors.white54),
                filled: true,
                fillColor: const Color(0x1AFFFFFF),
                border: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (String value) {
                final bool overLimit = value.length > _topicMaxLength;
                if (overLimit != _isOverLimit) {
                  setState(() {
                    _isOverLimit = overLimit;
                  });
                }
              },
            ),
            if (_isOverLimit)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  vl('tuilivekit.voicelounge.topic.over_limit'),
                  style: const TextStyle(color: Color(0xFFFF536F), fontSize: 12),
                ),
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final String key in _presetKeys)
                  GestureDetector(
                    onTap: () {
                      _controller.text = vl(key);
                      setState(() {
                        _isOverLimit = false;
                      });
                    },
                    child: Chip(
                      label: Text(vl('${key}_tag')),
                      labelStyle: const TextStyle(color: Colors.white, fontSize: 12),
                      backgroundColor: const Color(0x1AFFFFFF),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              vl('tuilivekit.voicelounge.topic.footer'),
              style: const TextStyle(color: Colors.white54, fontSize: 11),
            ),
            const SizedBox(height: 16),
            VoiceLoungePrimaryButton(
              label: vl('tuilivekit.voicelounge.topic.confirm'),
              onTap: () => unawaited(_commit()),
            ),
          ],
        ),
      ),
    );
  }
}
