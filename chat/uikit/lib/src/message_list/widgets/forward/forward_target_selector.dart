import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart' hide IconButton;
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:tencent_chat_uikit/src/message_list/widgets/message_checkbox.dart';
import '../../../common/language/gen/chat_localizations.dart';

class ForwardTargetSelectResult {
  final List<String> conversationIDs;
  final List<ConversationInfo> conversations;

  ForwardTargetSelectResult({
    required this.conversationIDs,
    required this.conversations,
  });
}

class ForwardTargetSelectorPage extends StatefulWidget {
  final bool allowMultiSelect;
  final int maxSelectCount;
  final String? excludeConversationID;

  const ForwardTargetSelectorPage({
    super.key,
    this.allowMultiSelect = true,
    this.maxSelectCount = 9,
    this.excludeConversationID,
  });

  @override
  State<ForwardTargetSelectorPage> createState() => _ForwardTargetSelectorPageState();

  static Future<ForwardTargetSelectResult?> show(
    BuildContext context, {
    bool allowMultiSelect = true,
    int maxSelectCount = 9,
    String? excludeConversationID,
  }) async {
    return Navigator.of(context).push<ForwardTargetSelectResult>(
      MaterialPageRoute(
        builder: (context) => ForwardTargetSelectorPage(
          allowMultiSelect: allowMultiSelect,
          maxSelectCount: maxSelectCount,
          excludeConversationID: excludeConversationID,
        ),
      ),
    );
  }
}

class _ForwardTargetSelectorPageState extends State<ForwardTargetSelectorPage> {
  final ConversationListStore _conversationListStore = ConversationListStore.create();
  final Set<String> _selectedConversationIDs = {};
  List<ConversationInfo> _conversations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _conversationListStore.state.conversationList.addListener(_onConversationListChanged);
    _loadConversations();
  }

  @override
  void dispose() {
    _conversationListStore.state.conversationList.removeListener(_onConversationListChanged);
    super.dispose();
  }

  void _onConversationListChanged() {
    setState(() {
      _conversations = _conversationListStore.state.conversationList.value
          .where((conv) => conv.conversationID != widget.excludeConversationID)
          .toList();
    });
  }

  Future<void> _loadConversations() async {
    setState(() {
      _isLoading = true;
    });

    await _conversationListStore.loadConversations(
      option: ConversationLoadOption(count: 100),
    );

    setState(() {
      _isLoading = false;
    });
  }

  void _toggleSelection(ConversationInfo conversation) {
    setState(() {
      final id = conversation.conversationID;
      if (_selectedConversationIDs.contains(id)) {
        _selectedConversationIDs.remove(id);
      } else {
        if (_selectedConversationIDs.length < widget.maxSelectCount) {
          _selectedConversationIDs.add(id);
        }
      }
    });
  }

  void _confirmSelection() {
    final selectedConversations = _conversations
        .where((conv) => _selectedConversationIDs.contains(conv.conversationID))
        .toList();

    Navigator.of(context).pop(ForwardTargetSelectResult(
      conversationIDs: _selectedConversationIDs.toList(),
      conversations: selectedConversations,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final colors = BaseThemeProvider.colorsOf(context);
    final locale = ChatLocalizations.of(context);

    return Scaffold(
      backgroundColor: colors.listColorDefault,
      appBar: AppBar(
        backgroundColor: colors.bgColorBottomBar,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: MetricsScheme.navBarH,
        leadingWidth: 80,
        leading: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).pop(),
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: MetricsScheme.screenPaddingH),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                locale.cancel,
                style: FontScheme.fontBody.copyWith(color: colors.textColorPrimary),
              ),
            ),
          ),
        ),
        title: Text(
          _getTitle(locale),
          style: FontScheme.fontNavTitle.copyWith(
            color: colors.textColorPrimary,
          ),
        ),
        centerTitle: true,
        actions: [
          if (widget.allowMultiSelect && _selectedConversationIDs.isNotEmpty)
            Padding(
              padding: EdgeInsetsDirectional.only(end: MetricsScheme.screenPaddingH),
              child: Center(
                child: GestureDetector(
                  onTap: _confirmSelection,
                  child: Container(
                    height: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.buttonColorPrimaryDefault,
                      borderRadius: BorderRadius.circular(MetricsScheme.smallButtonRadius),
                    ),
                    child: Text(
                      '${locale.confirm}(${_selectedConversationIDs.length})',
                      style: FontScheme.fontAction.copyWith(
                        color: colors.textColorButton,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _conversations.isEmpty
              ? Center(
                  child: Text(
                    _getEmptyText(locale),
                    style: FontScheme.fontSummary.copyWith(
                      color: colors.textColorSecondary,
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: _conversations.length,
                  itemBuilder: (context, index) {
                    final conversation = _conversations[index];
                    final isSelected = _selectedConversationIDs.contains(conversation.conversationID);

                    return _buildConversationItem(
                      conversation: conversation,
                      isSelected: isSelected,
                      colors: colors,
                    );
                  },
                ),
    );
  }

  Widget _buildConversationItem({
    required ConversationInfo conversation,
    required bool isSelected,
    required SemanticColorScheme colors,
  }) {
    return InkWell(
      onTap: () {
        if (widget.allowMultiSelect) {
          _toggleSelection(conversation);
        } else {
          Navigator.of(context).pop(ForwardTargetSelectResult(
            conversationIDs: [conversation.conversationID],
            conversations: [conversation],
          ));
        }
      },
      child: SizedBox(
        height: 64,
        child: Row(
          children: [
            SizedBox(width: MetricsScheme.screenPaddingH),
            if (widget.allowMultiSelect)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 12),
                child: MessageCheckbox(
                  isSelected: isSelected,
                  isEnabled: true,
                ),
              ),
            Avatar(
              content: AvatarImageContent(
                url: conversation.avatarURL,
                name: conversation.title ?? '',
              ),
              size: AvatarSize.m,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                height: 64,
                alignment: AlignmentDirectional.centerStart,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: colors.strokeColorSecondary, width: MetricsScheme.dividerThickness),
                  ),
                ),
                child: Text(
                  conversation.title ?? conversation.conversationID,
                  style: FontScheme.fontBody.copyWith(
                    color: colors.textColorPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getTitle(ChatLocalizations locale) {
    return locale.selectChat;
  }

  String _getEmptyText(ChatLocalizations locale) {
    final languageCode = locale.localeName;
    if (languageCode.startsWith('zh')) {
      return '暂无会话';
    } else {
      return 'No conversations';
    }
  }
}