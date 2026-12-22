import 'package:tencent_chat_uikit/tencent_chat_uikit.dart';
import 'package:flutter/material.dart' hide AlertDialog;
import '../widgets/conversation_setting_mixin.dart';

typedef OnSendMessageClick = void Function({String? userID, String? groupID});

class C2CChatSetting extends StatefulWidget {
  final String userID;

  final VoidCallback? onContactDelete;
  final OnSendMessageClick? onSendMessageClick;
  final List<ActionSheetItem>? extraActions;

  const C2CChatSetting({
    super.key,
    required this.userID,
    this.onContactDelete,
    this.onSendMessageClick,
    this.extraActions,
  });

  @override
  State<C2CChatSetting> createState() => _C2CChatSettingState();
}

class _C2CChatSettingState extends State<C2CChatSetting> with ConversationSettingMixin {
  final ContactStore _contactStore = ContactStore.shared;
  late ConversationListStore _conversationListStore;
  late SemanticColorScheme colorsTheme;
  late ChatLocalizations chatLocale;
  @override
  late String conversationID;

  @override
  ConversationListStore get conversationListStore => _conversationListStore;

  ContactInfo? _contactInfo;
  bool _isInBlacklist = false;

  @override
  void initState() {
    super.initState();
    conversationID = c2cConversationIDPrefix + widget.userID;
    _conversationListStore = ConversationListStore.create();
    _loadData();
    loadChatBackground();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorsTheme = BaseThemeProvider.colorsOf(context);
    chatLocale = ChatLocalizations.of(context);
  }

  Future<void> _loadData() async {
    await Future.wait([
      _loadContactInfo(),
      loadConversationInfo(),
      _loadBlacklistStatus(),
    ]);
  }

  Future<void> _loadContactInfo() async {
    final handler = await _contactStore.getContactInfo(userIDList: [widget.userID]);
    if (handler.isSuccess && handler.contactInfoList.isNotEmpty && mounted) {
      setState(() {
        _contactInfo = handler.contactInfoList.first;
      });
    }
  }

  Future<void> _loadBlacklistStatus() async {
    await _contactStore.loadBlackList();
    if (mounted) {
      final blackList = _contactStore.state.blackList.value;
      setState(() {
        _isInBlacklist = blackList.any((c) => c.userID == widget.userID);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: colorsTheme.bgColorDefault,
      appBar: SettingWidgets.buildAppBar(
        context: context,
        title: chatLocale.contactInfo,
      ),
      body: _contactInfo == null
          ? Center(child: CircularProgressIndicator(color: colorsTheme.textColorSecondary))
          : SingleChildScrollView(
              child: Column(
                children: withSectionGaps([
                  _buildUserProfile(),
                  _buildRemarkSection(),
                  _buildSettingsSection(),
                  buildChatBackground(),
                  _buildBlacklistSection(),
                  _buildBottomActions(),
                ]),
              ),
            ),
    );
  }

  Widget _buildUserProfile() {
    final nickname = _contactInfo?.nickname ?? '';
    final avatarURL = _contactInfo?.avatarURL ?? '';
    return Container(
      color: colorsTheme.listColorDefault,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 24, 16, 28),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Avatar(
            content: AvatarImageContent(url: avatarURL, name: nickname),
            size: AvatarSize.l,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  nickname.isNotEmpty ? nickname : widget.userID,
                  style: FontScheme.fontProfileName.copyWith(
                    color: colorsTheme.textColorPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  '${chatLocale.userIDLabel}: ${widget.userID}',
                  style: FontScheme.fontSummary.copyWith(
                    color: colorsTheme.textColorSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRemarkSection() {
    return SettingWidgets.buildSettingGroup(
      context: context,
      children: [
        SettingWidgets.buildNavigationRow(
          context: context,
          title: chatLocale.profileRemark,
          value: _contactInfo?.friendRemark ?? '',
          useEditIcon: true,
          onTap: _showRemarkEditDialog,
        ),
      ],
    );
  }

  Widget _buildSettingsSection() {
    return SettingWidgets.buildSettingGroup(
      context: context,
      children: [
        buildDoNotDisturbRow(),
        buildPinRow(),
      ],
    );
  }

  Widget _buildBlacklistSection() {
    return SettingWidgets.buildSettingGroup(
      context: context,
      children: [
        SettingWidgets.buildSettingRow(
          context: context,
          title: chatLocale.profileBlack,
          value: _isInBlacklist,
          onChanged: (value) async {
            CompletionHandler result;
            if (value) {
              result = await _contactStore.addToBlacklist(userID: widget.userID);
            } else {
              result = await _contactStore.removeFromBlacklist(userID: widget.userID);
            }
            if (result.errorCode == 0) {
              setState(() { _isInBlacklist = value; });
            }
          },
        ),
      ],
    );
  }

  Widget _buildBottomActions() {
    final actions = <Widget>[
      SettingWidgets.buildCenteredActionRow(
        context: context,
        title: chatLocale.sendMessage,
        onTap: _navigateToMessageList,
      ),
      SettingWidgets.buildDangerousActionRow(
        context: context,
        title: chatLocale.clearMessage,
        onTap: () {
          showConfirmDialog(
            content: chatLocale.clearMsgTip,
            confirmText: chatLocale.clearAction,
            onConfirm: () async {
              await _conversationListStore.clearConversationMessages(conversationID: conversationID);
            },
          );
        },
      ),
      if (!_isInBlacklist)
        SettingWidgets.buildDangerousActionRow(
          context: context,
          title: chatLocale.deleteFriend,
          onTap: () {
            showConfirmDialog(
              content: chatLocale.deleteFriendTip,
              onConfirm: () async {
                final result = await _contactStore.deleteFriend(userID: widget.userID);
                if (result.errorCode == 0) {
                  _conversationListStore.deleteConversation(conversationID: conversationID);
                  if (mounted) Navigator.of(context).pop();
                  widget.onContactDelete?.call();
                }
              },
            );
          },
        ),
      ...?widget.extraActions?.map((item) => SettingWidgets.buildCenteredActionRow(
            context: context,
            title: item.title,
            onTap: item.onTap,
            color: item.isDestructive ? colorsTheme.textColorError : null,
          )),
    ];

    return SettingWidgets.buildSettingGroup(context: context, children: actions);
  }

  Future<void> _showRemarkEditDialog() async {
    final newRemark = await BottomInputSheet.show(
      context,
      title: chatLocale.remarkEdit,
      initialText: _contactInfo?.friendRemark,
    );
    if (!mounted || newRemark == null) return;

    final result = await _contactStore.setFriendRemark(
      userID: widget.userID,
      remark: newRemark,
    );
    if (mounted && result.errorCode == 0) {
      _loadContactInfo();
    }
  }

  void _navigateToMessageList() {
    widget.onSendMessageClick?.call(userID: widget.userID);
  }
}