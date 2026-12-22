import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:tencent_chat_uikit/tencent_chat_uikit.dart';

import '../common/language/gen/demo_localizations.dart';
import 'ai_agent_picker.dart';
import 'ai_agent_profile.dart';
import 'quick_start_guide_dialog.dart';
import 'support_agent_catalog.dart';

class AIChatHome extends StatefulWidget {
  const AIChatHome({super.key, required this.visible});

  final ValueListenable<bool> visible;

  @override
  State<AIChatHome> createState() => _AIChatHomeState();
}

class _AIChatHomeState extends State<AIChatHome> {
  static bool _quickStartGuideShown = false;

  final AIAssistantPageController _pageController = AIAssistantPageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<List<AIAssistantAgent>> _loadAgents() async {
    final agents = await SupportAgentCatalog.fetch();
    if (mounted && widget.visible.value && !_quickStartGuideShown) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_quickStartGuideShown) {
          _quickStartGuideShown = QuickStartGuideDialog.showIfNeeded(context);
        }
      });
    }
    return agents;
  }

  Future<void> _onTitleTap(Rect anchor) async {
    if (await AIAgentPicker.show(context, anchor)) {
      await _pageController.reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = DemoLocalizations.of(context);
    return AIAssistantPage(
      visible: widget.visible,
      controller: _pageController,
      agentLoader: _loadAgents,
      handoffStatusLoader: SupportAgentCatalog.fetchHandoffStatus,
      trialPrompt: AIAssistantTrialPrompt(
        quickQuestions: AIAgentProfile.of(l10n, null).quickQuestions,
        quickQuestionsForAgent: (agent) =>
            AIAgentProfile.of(l10n, agent).quickQuestions,
        showCallButton: false,
        onTitleTap: _onTitleTap,
      ),
    );
  }
}
