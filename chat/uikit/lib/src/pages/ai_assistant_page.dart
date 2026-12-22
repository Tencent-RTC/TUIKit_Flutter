import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide IconButton;
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:atomic_x_core/atomicxcore.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:tuikit_atomic_x/base_component/utils/tui_event_bus.dart';

import '../aiassistant/agent_welcome_inserter.dart';
import '../aiassistant/ai_assistant_agent.dart';
import '../aiassistant/ai_assistant_control_messages.dart';
import '../aiassistant/ai_assistant_usage_reporter.dart';
import '../aiassistant/call/ai_call_controller.dart';
import '../aiassistant/call/ai_call_page.dart';
import '../aiassistant/call/ai_call_ui_options.dart';
import '../common/language/gen/chat_localizations.dart';
import '../common/utils/uikit_util.dart';
import '../message_input/message_input.dart';
import '../message_list/listen/listen_playback_bar.dart';
import '../message_list/message_list.dart';

/// Optional first-run hint for the experience demo. Omitted hosts see no prompt
/// and no extra red dots.
class AIAssistantTrialPrompt {
  const AIAssistantTrialPrompt({
    this.initialInputText,
    this.shouldShowSendRedDot,
    this.onSendRedDotTap,
    this.shouldShowCallRedDot,
    this.onCallRedDotTap,
    this.backLabel,
    this.onBack,
    this.quickQuestions = const [],
    this.quickQuestionsForAgent,
    this.headerBanner,
    this.callUiOptions,
    this.callUiOptionsForAgent,
    this.showCallButton = true,
    this.onTitleTap,
  });

  final String? initialInputText;
  final bool Function()? shouldShowSendRedDot;
  final VoidCallback? onSendRedDotTap;
  final bool Function()? shouldShowCallRedDot;
  final VoidCallback? onCallRedDotTap;

  /// Back entry on the left of the header; shown only when both are given.
  final String? backLabel;
  final VoidCallback? onBack;

  /// Tappable questions beside the transfer button; a tap sends directly.
  final List<String> quickQuestions;

  /// Questions for the current assistant, refreshed on every switch. Null
  /// falls back to [quickQuestions].
  final List<String>? Function(AIAssistantAgent agent)? quickQuestionsForAgent;

  /// Inserted under the header; the host controls its own visibility.
  final Widget? headerBanner;

  /// Look and guidance of the call page. Null keeps the page as it was.
  final AICallUiOptions? callUiOptions;

  /// Call page options for the current assistant, e.g. its sample hints. Null
  /// falls back to [callUiOptions].
  final AICallUiOptions? Function(AIAssistantAgent agent)?
      callUiOptionsForAgent;
  final bool showCallButton;
  final void Function(Rect anchor)? onTitleTap;
}

/// Lets a host drive the page, e.g. start a call from its own landing view.
///
/// Notifies when voice support is known or the selected assistant changes.
class AIAssistantPageController extends ChangeNotifier {
  _AIAssistantPageState? _state;

  /// Whether the device can run AI voice calls. False until checked.
  bool get isVoiceCallSupported => _state?._isVoiceCallSupported ?? false;

  /// Whether [isVoiceCallSupported] has been determined.
  bool get isVoiceSupportChecked => _state?._voiceSupportChecked ?? false;

  AIAssistantAgent? get selectedAgent => _state?._selectedAgent;

  /// An assistant is loaded and the device supports voice calls.
  bool get canStartVoiceCall => selectedAgent != null && isVoiceCallSupported;

  /// Same as the header call button, including the human handoff check.
  /// Completes with true after an AI call page was shown and closed.
  Future<bool> startVoiceCall() async {
    final state = _state;
    if (state == null) return false;
    state._consumeCallRedDot();
    return state._onCallTap();
  }

  /// Fetches the directory again, e.g. after the host changed the selection.
  Future<void> reload() async => _state?._reloadAgents();

  void _notify() => notifyListeners();
}

@visibleForTesting
SystemUiOverlayStyle aiAssistantSystemUiOverlayStyle({
  required Color backgroundColor,
  required Brightness brightness,
}) {
  final isDark = brightness == Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: backgroundColor,
    statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
    statusBarBrightness: brightness,
    systemStatusBarContrastEnforced: false,
  );
}

/// Reusable AI assistant page. Its directory is provided by [agentLoader].
class AIAssistantPage extends StatefulWidget {
  const AIAssistantPage({
    super.key,
    required this.visible,
    required this.agentLoader,
    this.handoffStatusLoader,
    this.trialPrompt,
    this.controller,
  });

  /// Whether the tab is currently shown. The directory is fetched again every
  /// time this turns true, since the page itself stays alive across tab switches.
  final ValueListenable<bool> visible;

  /// Supplies a fresh assistant snapshot whenever this page becomes visible.
  final AIAssistantAgentLoader agentLoader;

  /// Supplies the latest human-agent handoff state before starting a call.
  ///
  /// When omitted, the call button keeps its original AI voice-call behavior.
  final AIAssistantHandoffStatusLoader? handoffStatusLoader;

  /// Demo-only composer prompt and the two entry red dots. Null keeps the page unchanged.
  final AIAssistantTrialPrompt? trialPrompt;

  /// Optional handle for hosts that start calls or reload from outside.
  final AIAssistantPageController? controller;

  @override
  State<AIAssistantPage> createState() => _AIAssistantPageState();
}

class _AIAssistantPageState extends State<AIAssistantPage> {
  static const double _headerHeight = 48;
  static const double _titleMaxWidth = 180;

  final GlobalKey _titleAnchorKey = GlobalKey();

  final AIAssistantUsageReporter _usageReporter = AIAssistantUsageReporter();

  List<AIAssistantAgent> _agents = const [];
  AIAssistantAgent? _selectedAgent;
  String? _boundConversationID;
  bool _loaded = false;
  int _fetchGeneration = 0;
  bool _isVoiceCallSupported = false;
  bool _voiceSupportChecked = false;
  int _callCheckGeneration = 0;
  bool _isCheckingHandoffStatus = false;

  GlobalKey<MessageInputState> _messageInputKey = GlobalKey();
  MultiSelectState? _multiSelectState;


  @override
  void initState() {
    super.initState();
    widget.visible.addListener(_onVisibilityChanged);
    widget.controller?._state = this;
    _checkVoiceCallSupport();
    if (widget.visible.value) {
      _reloadAgents();
    }
  }

  @override
  void didUpdateWidget(covariant AIAssistantPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final becameVisible = oldWidget.visible != widget.visible &&
        !oldWidget.visible.value &&
        widget.visible.value;
    if (oldWidget.visible != widget.visible) {
      oldWidget.visible.removeListener(_onVisibilityChanged);
      widget.visible.addListener(_onVisibilityChanged);
    }
    if (widget.visible.value &&
        (becameVisible || oldWidget.agentLoader != widget.agentLoader)) {
      _reloadAgents();
    }
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller?._state == this)
        oldWidget.controller?._state = null;
      widget.controller?._state = this;
    }
    if (oldWidget.handoffStatusLoader != widget.handoffStatusLoader) {
      _callCheckGeneration++;
      _isCheckingHandoffStatus = false;
    }
  }

  @override
  void dispose() {
    widget.visible.removeListener(_onVisibilityChanged);
    if (widget.controller?._state == this) widget.controller?._state = null;
    _fetchGeneration++;
    _callCheckGeneration++;
    _isCheckingHandoffStatus = false;
    super.dispose();
  }

  void _onVisibilityChanged() {
    if (widget.visible.value) {
      _reloadAgents();
    }
  }

  Future<void> _checkVoiceCallSupport() async {
    final supported = await AICallController.isSupported();
    if (!mounted) return;
    setState(() {
      _isVoiceCallSupported = supported;
      _voiceSupportChecked = true;
    });
    widget.controller?._notify();
  }

  Future<void> _reloadAgents() async {
    final generation = ++_fetchGeneration;
    late final List<AIAssistantAgent> agents;
    try {
      agents = await widget.agentLoader();
    } catch (error) {
      if (mounted && generation == _fetchGeneration) {
        debugPrint('AIAssistantPage: load agents failed: $error');
      }
      return;
    }
    if (!mounted || generation != _fetchGeneration) return;
    _onAgentsLoaded(agents);
  }

  void _onAgentsLoaded(List<AIAssistantAgent> agents) {
    if (agents.isEmpty) {
      setState(() {
        _loaded = true;
        _agents = const [];
        _selectedAgent = null;
        _boundConversationID = null;
        _multiSelectState = null;
      });
      widget.controller?._notify();
      return;
    }
    final currentID = _selectedAgent?.id;
    final next = agents.firstWhere((agent) => agent.id == currentID,
        orElse: () => agents.first);
    setState(() {
      _loaded = true;
      _agents = agents;
    });
    _bindAgent(next);
  }

  void _bindAgent(AIAssistantAgent agent) {
    if (_selectedAgent?.id != agent.id) {
      _callCheckGeneration++;
      _isCheckingHandoffStatus = false;
    }
    setState(() => _selectedAgent = agent);
    widget.controller?._notify();
    if (_boundConversationID == agent.conversationID) {
      AgentWelcomeInserter.insertIfConversationEmpty(agent);
      return;
    }
    setState(() {
      _boundConversationID = agent.conversationID;
      _messageInputKey = GlobalKey();
      _multiSelectState = null;
    });
    // The list must exist first: a history load issued right after a local
    // insert can come back without it, so the welcome reaches the list through
    // the insert notification instead.
    AgentWelcomeInserter.insertIfConversationEmpty(agent);
  }

  void _consumeCallRedDot() {
    if (widget.trialPrompt?.shouldShowCallRedDot?.call() != true) return;
    widget.trialPrompt?.onCallRedDotTap?.call();
    setState(() {});
  }

  /// Completes with true after an AI call page was shown and closed.
  Future<bool> _onCallTap() async {
    final agent = _selectedAgent;
    if (agent == null || !_isVoiceCallSupported) return false;
    final statusLoader = widget.handoffStatusLoader;
    if (statusLoader == null) {
      return _startAiVoiceCall(agent);
    }
    var aiCallShown = false;
    await _checkHandoffStatus(
      agent: agent,
      statusLoader: statusLoader,
      onResult: (status) async {
        if (status.isSeatCallable) {
          _startHumanCall(
            status.seatImUserId.trim(),
            CallMediaType.audio,
          );
        } else if (status.isWaitingForSeat) {
          Toast.simple(
            context,
            ChatLocalizations.of(context).aiCallHandoffWaiting,
          );
        } else {
          aiCallShown = await _startAiVoiceCall(agent);
        }
      },
    );
    return aiCallShown;
  }

  void _onCallMessageClick(String _, bool isVideoCall) {
    final agent = _selectedAgent;
    if (agent == null) return;
    final statusLoader = widget.handoffStatusLoader;
    if (statusLoader == null) {
      _showHandoffRequired();
      return;
    }
    _checkHandoffStatus(
      agent: agent,
      statusLoader: statusLoader,
      onResult: (status) {
        if (status.isSeatCallable) {
          _startHumanCall(
            status.seatImUserId.trim(),
            isVideoCall ? CallMediaType.video : CallMediaType.audio,
          );
        } else if (status.isWaitingForSeat) {
          Toast.simple(
            context,
            ChatLocalizations.of(context).aiCallHandoffWaiting,
          );
        } else {
          _showHandoffRequired();
        }
      },
    );
  }

  Future<void> _checkHandoffStatus({
    required AIAssistantAgent agent,
    required AIAssistantHandoffStatusLoader statusLoader,
    required FutureOr<void> Function(AIAssistantHandoffStatus status) onResult,
  }) async {
    if (_isCheckingHandoffStatus) return;
    _isCheckingHandoffStatus = true;
    final generation = ++_callCheckGeneration;
    AIAssistantHandoffStatus status;
    try {
      status = await statusLoader();
    } catch (error) {
      debugPrint('AIAssistantPage: load handoff status failed: $error');
      status = AIAssistantHandoffStatus.inactive;
    }
    if (!mounted || generation != _callCheckGeneration) return;
    _isCheckingHandoffStatus = false;
    if (_selectedAgent?.id != agent.id) return;
    await onResult(status);
  }

  void _startHumanCall(String userID, CallMediaType mediaType) {
    final params = PublishParams()
      ..isSticky = false
      ..data = {
        'participantIds': [userID],
        'mediaType': mediaType,
        'chatGroupId': null,
        'timeout': 30,
      };
    TUIEventBus.shared.publish('call.startCall', null, params);
    UIKitUtil.reportChatInvokeCall();
  }

  Future<bool> _startAiVoiceCall(AIAssistantAgent agent) async {
    if (!_isVoiceCallSupported) return false;
    _usageReporter.onVoiceEntered();
    final prompt = widget.trialPrompt;
    final options = prompt?.callUiOptionsForAgent?.call(agent) ??
        prompt?.callUiOptions ??
        const AICallUiOptions();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
          builder: (_) =>
              AICallPage(robotUserID: agent.imUserId, uiOptions: options)),
    );
    return true;
  }

  List<String> _quickQuestions(AIAssistantAgent? agent) {
    final prompt = widget.trialPrompt;
    if (prompt == null) return const [];
    final forAgent =
        agent == null ? null : prompt.quickQuestionsForAgent?.call(agent);
    return forAgent ?? prompt.quickQuestions;
  }

  void _showHandoffRequired() {
    Toast.simple(
      context,
      ChatLocalizations.of(context).aiCallHandoffRequired,
    );
  }

  void _onTitleTap() {
    final onTitleTap = widget.trialPrompt?.onTitleTap;
    if (onTitleTap == null) {
      _showAgentPicker();
      return;
    }
    final box =
        _titleAnchorKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    onTitleTap(box.localToGlobal(Offset.zero) & box.size);
  }

  Future<void> _showAgentPicker() async {
    final agents = _agents;
    if (agents.length <= 1) return;
    // Spec 07-02: agents are picked from the standard bottom action sheet.
    AIAssistantAgent? picked;
    await ActionSheet.show(
      context,
      title: ChatLocalizations.of(context).aiSelectAgent,
      actions: [
        for (final agent in agents)
          ActionSheetItem(title: agent.displayName, onTap: () => picked = agent),
      ],
    );
    final selected = picked;
    if (selected == null || !mounted) return;
    _bindAgent(selected);
  }

  @override
  Widget build(BuildContext context) {
    final colors = BaseThemeProvider.colorsOf(context);
    final locale = ChatLocalizations.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: aiAssistantSystemUiOverlayStyle(
        backgroundColor: colors.bgColorDefault,
        // 按头部实际底色取亮度，不依赖宿主 Theme（宿主 Theme 未随聊天主题切换时图标会反色）。
        brightness: ThemeData.estimateBrightnessForColor(colors.bgColorDefault),
      ),
      child: Scaffold(
        backgroundColor: colors.bgColorDefault,
        body: Column(
          children: [
            _buildHeader(colors, locale),
            if (widget.trialPrompt?.headerBanner != null)
              widget.trialPrompt!.headerBanner!,
            Expanded(child: _buildContent(colors, locale)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(SemanticColorScheme colors, ChatLocalizations locale) {
    final agent = _selectedAgent;
    final canSwitch = widget.trialPrompt?.onTitleTap != null ||
        (agent != null && _agents.length > 1);
    final showCall = agent != null &&
        _isVoiceCallSupported &&
        (widget.trialPrompt?.showCallButton ?? true);
    // Spec 07-01: grey nav flush with the chat, 17pt Medium title.
    return Container(
      color: colors.bgColorDefault,
      child: SafeArea(
        bottom: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: _headerHeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _buildBackButton(colors)),
                    Expanded(
                      flex: 2,
                      child: GestureDetector(
                        key: _titleAnchorKey,
                        behavior: HitTestBehavior.opaque,
                        onTap: canSwitch ? _onTitleTap : null,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                    maxWidth: _titleMaxWidth),
                                child: Text(
                                  agent?.displayName ?? locale.aiPageTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: FontScheme.fontNavTitle.copyWith(
                                    color: colors.textColorPrimary,
                                  ),
                                ),
                              ),
                            ),
                            if (canSwitch) ...[
                              const SizedBox(width: 2),
                              Semantics(
                                label: locale.aiSelectAgent,
                                child: SvgPicture.asset(
                                  'chat_assets/icon/aiassistant/ai_title_dropdown.svg',
                                  package: 'tencent_chat_uikit',
                                  width: 16,
                                  height: 16,
                                  colorFilter: ColorFilter.mode(
                                      colors.textColorPrimary, BlendMode.srcIn),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (showCall) _buildCallEntry(colors, locale),
                          ],
                        ),
                      ),
                    ),

                  ],
                ),
              ),
            ),
            Container(height: 0.5, color: colors.strokeColorPrimary),
          ],
        ),
      ),
    );
  }

  Widget _buildCallEntry(SemanticColorScheme colors, ChatLocalizations locale) {
    return Semantics(
      button: true,
      label: locale.aiCallButton,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          _consumeCallRedDot();
          _onCallTap();
        },
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: 12, top: 14, bottom: 14),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              SvgPicture.asset(
                'chat_assets/icon/aiassistant/ai_call.svg',
                package: 'tencent_chat_uikit',
                width: 20,
                height: 20,
                colorFilter:
                    ColorFilter.mode(colors.textColorPrimary, BlendMode.srcIn),
              ),
              if (widget.trialPrompt?.shouldShowCallRedDot?.call() == true)
                PositionedDirectional(
                  top: 0,
                  end: 0,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.textColorError,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBackButton(SemanticColorScheme colors) {
    final label = widget.trialPrompt?.backLabel;
    final onBack = widget.trialPrompt?.onBack;
    if (label == null || label.isEmpty || onBack == null) {
      return const SizedBox.shrink();
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onBack,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(top: 8, bottom: 8, end: 8),
          child: Text(
            label,
            maxLines: 1,
            style: TextStyle(fontSize: 15, color: colors.textColorPrimary),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(SemanticColorScheme colors, ChatLocalizations locale) {
    if (_loaded && _agents.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
          child: Text(
            locale.aiAgentsEmpty,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: colors.textColorSecondary),
          ),
        ),
      );
    }
    final conversationID = _boundConversationID;
    if (conversationID == null) {
      return const SizedBox.shrink();
    }
    return KeyedSubtree(
      key: ValueKey(conversationID),
      child: _buildChat(conversationID),
    );
  }

  Widget _buildChat(String conversationID) {
    final multiSelectState = _multiSelectState;
    final questions = _quickQuestionsForCurrentAgent();
    final showStrip =
        (multiSelectState == null || !multiSelectState.isActive) &&
            questions.isNotEmpty;
    return Stack(
      children: [
        GestureDetector(
          onTap: () {
            FocusScope.of(context).unfocus();
            _messageInputKey.currentState?.collapseAllPanels();
          },
          behavior: HitTestBehavior.translucent,
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Column(
                        children: [
                          MessageList(
                            conversationID: conversationID,
                            config: ChatMessageListConfig(
                              isShowLeftAvatar: false,
                              isShowRightAvatar: false,
                              // 回复可能来自人工客服，客户端分不清，等服务端下发「正在输入」再展示
                              enableChatbotReplyPlaceholder: false,
                              shouldHideMessage:
                                  AIAssistantControlMessages.shouldHideMessage,
                            ),
                            onCallMessageClick: _onCallMessageClick,
                            onQuoteMessage: (message) {
                              _messageInputKey.currentState
                                  ?.setQuotedMessage(message);
                            },
                            onMultiSelectStateChanged: (state) {
                              setState(() => _multiSelectState = state);
                            },

                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (showStrip)
                _QuickQuestionStrip(
                  questions: questions,
                  onSend: (question) =>
                      _sendQuickQuestion(conversationID, question),
                ),
              if (multiSelectState != null && multiSelectState.isActive)
                MultiSelectBottomBar(
                  selectedCount: multiSelectState.selectedCount,
                  onCancel: multiSelectState.onCancel,
                  onDelete: multiSelectState.onDelete,
                  onForward: () => multiSelectState.onForward(context),
                )
              else
                MessageInput(
                  key: _messageInputKey,
                  conversationID: conversationID,
                  config: ChatMessageInputConfig(
                    isShowAudioCall: false,
                    isShowVideoCall: false,
                    isShowMore: false,
                    isShowEmoji: false,
                    enableSendRecordedAudio: false,
                    initialInputText: widget.trialPrompt?.initialInputText,
                    shouldShowSendRedDot:
                        widget.trialPrompt?.shouldShowSendRedDot,
                    onSendRedDotTap: widget.trialPrompt?.onSendRedDotTap,
                  ),
                  onMessageSent: _usageReporter.onMessageSent,
                ),
            ],
          ),
        ),
        const Positioned.fill(child: ListenPlaybackBar()),
      ],
    );
  }

  /// 当前助手的快捷回复，最多三条，固定在输入框上方。
  List<String> _quickQuestionsForCurrentAgent() {
    final agent = _selectedAgent;
    if (agent == null) return const [];
    return _quickQuestions(agent).take(_QuickQuestionStrip.maxQuestions).toList();
  }

  Future<void> _sendQuickQuestion(String conversationID, String text) async {
    final result =
        await MessageInputStore.create(conversationID: conversationID)
            .sendMessage(payload: TextSendMessagePayload(text: text));
    if (result.isSuccess) {
      _usageReporter.onMessageSent();
    } else if (mounted) {
      Toast.simple(context, ChatLocalizations.of(context).aiCallSendFailed);
    }
  }

}

/// 输入框上方的一行推荐问题：纯文字、`·` 分隔。超出屏幕时横向滚动。
class _QuickQuestionStrip extends StatefulWidget {
  const _QuickQuestionStrip({required this.questions, required this.onSend});

  /// 一行最多显示几条，多了不再堆叠。
  static const int maxQuestions = 3;

  final List<String> questions;
  final void Function(String question) onSend;

  @override
  State<_QuickQuestionStrip> createState() => _QuickQuestionStripState();
}

class _QuickQuestionStripState extends State<_QuickQuestionStrip> {
  final ScrollController _scrollController = ScrollController();
  final List<ScrollHoldController> _parentHolds = [];

  @override
  void didUpdateWidget(covariant _QuickQuestionStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameQuestions(oldWidget.questions, widget.questions) &&
        _scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _releaseParentHolds();
    _scrollController.dispose();
    super.dispose();
  }

  bool _sameQuestions(List<String> a, List<String> b) {
    final left = a.take(_QuickQuestionStrip.maxQuestions).toList();
    final right = b.take(_QuickQuestionStrip.maxQuestions).toList();
    if (left.length != right.length) return false;
    for (var i = 0; i < left.length; i++) {
      if (left[i] != right[i]) return false;
    }
    return true;
  }

  bool get _canScrollHorizontally {
    if (!_scrollController.hasClients) return false;
    return _scrollController.position.maxScrollExtent > 0;
  }

  /// AI 页经常嵌在可横向翻页的容器里。内容超出时按下先按住父级，避免左右滑被当成切页。
  void _holdHorizontalAncestors() {
    _releaseParentHolds();
    if (!_canScrollHorizontally) return;
    context.visitAncestorElements((element) {
      final state = element is StatefulElement ? element.state : null;
      if (state is ScrollableState && state.position.axis == Axis.horizontal) {
        _parentHolds.add(state.position.hold(() {}));
      }
      return true;
    });
  }

  void _releaseParentHolds() {
    for (final hold in _parentHolds) {
      hold.cancel();
    }
    _parentHolds.clear();
  }

  @override
  Widget build(BuildContext context) {
    final colors = BaseThemeProvider.colorsOf(context);
    final questions =
        widget.questions.take(_QuickQuestionStrip.maxQuestions).toList();
    final children = <Widget>[];
    for (var i = 0; i < questions.length; i++) {
      if (i > 0) {
        children.add(Text(
          ' · ',
          style: TextStyle(fontSize: 13, color: colors.textColorTertiary),
        ));
      }
      final question = questions[i];
      children.add(GestureDetector(
        onTap: () => widget.onSend(question),
        child: Text(
          question,
          maxLines: 1,
          style: TextStyle(fontSize: 13, color: colors.textColorSecondary),
        ),
      ));
    }
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.bgColorBottomBar,
        border: Border(
          top: BorderSide(color: colors.strokeColorPrimary, width: 0.5),
        ),
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
      child: Listener(
        onPointerDown: (_) => _holdHorizontalAncestors(),
        onPointerUp: (_) => _releaseParentHolds(),
        onPointerCancel: (_) => _releaseParentHolds(),
        child: SingleChildScrollView(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: children,
          ),
        ),
      ),
    );
  }
}
