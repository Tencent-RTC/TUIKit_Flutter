import 'dart:math';

import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:atomic_x_core/atomicxcore.dart';
import 'package:atomic_x_core/api/group/group_store.dart' as group_api;
import 'package:flutter/material.dart' hide IconButton;
import 'package:flutter_svg/svg.dart';

import '../../chat_setting/pages/choose_group_avatar.dart';
import '../../chat_setting/widgets/setting_widgets.dart';
import '../widgets/group_type_selector.dart';
import '../../common/language/gen/chat_localizations.dart';
import '../../common/utils/uikit_util.dart';

class CreateGroup extends StatefulWidget {
  final List<ContactInfo> selectedMembers;
  final Function(String groupID, String groupName, String? avatar)? onGroupCreated;

  const CreateGroup({
    super.key,
    required this.selectedMembers,
    this.onGroupCreated,
  });

  @override
  State<CreateGroup> createState() => _CreateGroupState();
}

class _CreateGroupState extends State<CreateGroup> {
  final TextEditingController _groupNameController = TextEditingController();
  final TextEditingController _groupIdController = TextEditingController();

  late SemanticColorScheme colorsTheme;
  late ChatLocalizations chatLocale;

  String _selectedAvatarURL = '';
  GroupType _selectedGroupType = GroupType.work;
  bool _isCreating = false;

  final String _groupFaceURL = "https://im.sdk.qcloud.com/download/tuikit-resource/group-avatar/group_avatar_%s.png";
  final int _groupFaceCount = 24;
  late List<String> _groupAvatars;

  @override
  void initState() {
    super.initState();
    _initGroupAvatars();
    _initGroupName();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    chatLocale = ChatLocalizations.of(context);
    colorsTheme = BaseThemeProvider.colorsOf(context);
  }

  @override
  void dispose() {
    _groupNameController.dispose();
    _groupIdController.dispose();
    super.dispose();
  }

  void _initGroupAvatars() {
    _groupAvatars = [];
    for (int i = 0; i < _groupFaceCount; i++) {
      _groupAvatars.add(_groupFaceURL.replaceAll('%s', (i + 1).toString()));
    }
    // 默认群头像：从预设头像列表随机取一个
    _selectedAvatarURL = _groupAvatars[Random().nextInt(_groupAvatars.length)];
  }

  static const double _avatarThumbSize = 36;
  static const double _memberAvatarSize = 56;

  /// Cap default group name length so it doesn't overflow the input field.
  static const int _defaultGroupNameMaxLength = 30;

  void _initGroupName() {
    if (widget.selectedMembers.isEmpty) return;

    final buffer = StringBuffer();
    for (int i = 0; i < widget.selectedMembers.length; i++) {
      final name = _getContactDisplayName(widget.selectedMembers[i]);
      if (name.isEmpty) continue;
      final segment = buffer.isEmpty ? name : '、$name';
      if (buffer.length + segment.length > _defaultGroupNameMaxLength) {
        buffer.write('...');
        break;
      }
      buffer.write(segment);
    }
    if (buffer.isNotEmpty) {
      _groupNameController.text = buffer.toString();
    }
  }

  String _getContactDisplayName(ContactInfo contact) {
    return UIKitUtil.contactDisplayName(contact);
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    String? label,
    bool readOnly = false,
  }) {
    return Container(
      constraints: BoxConstraints(minHeight: MetricsScheme.settingCellH),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          if (label != null) ...[
            Text(label, style: FontScheme.fontBody.copyWith(color: colorsTheme.textColorPrimary)),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: TextField(
              controller: controller,
              readOnly: readOnly,
              textAlign: label != null ? TextAlign.end : TextAlign.start,
              style: FontScheme.fontSubBody.copyWith(
                color: colorsTheme.textColorPrimary,
              ),
              cursorColor: colorsTheme.buttonColorPrimaryDefault,
              decoration: InputDecoration(
                isDense: true,
                hintText: hintText,
                hintStyle: FontScheme.fontSubBody.copyWith(
                  color: colorsTheme.textColorTertiary,
                ),
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupTypeSelector() {
    return SettingWidgets.buildNavigationRow(
      context: context,
      title: chatLocale.groupType,
      value: getGroupTypeName(context, _selectedGroupType),
      onTap: () async {
        final result = await Navigator.push<GroupType>(
          context,
          MaterialPageRoute(
            builder: (context) => GroupTypeSelector(
              selectedGroupType: _selectedGroupType,
            ),
          ),
        );

        if (result != null && result != _selectedGroupType) {
          setState(() {
            _selectedGroupType = result;
          });
        }
      },
    );
  }

  Widget _buildAvatarRow() {
    return SettingWidgets.buildNavigationRow(
      context: context,
      title: chatLocale.groupFaceUrl,
      valueWidget: ClipRRect(
        borderRadius: BorderRadius.circular(MetricsScheme.avatarRadius),
        child: Container(
          width: _avatarThumbSize,
          height: _avatarThumbSize,
          color: colorsTheme.bgColorAvatar,
          child: _selectedAvatarURL.isEmpty
              ? null
              : Image.network(
                  _selectedAvatarURL,
                  width: _avatarThumbSize,
                  height: _avatarThumbSize,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
        ),
      ),
      onTap: () async {
        final result = await Navigator.push<String>(
          context,
          MaterialPageRoute(
            builder: (context) => ChooseGroupAvatar(
              groupID: _groupIdController.text.trim(),
              groupType: _selectedGroupType.toString(),
              selectedAvatarURL: _selectedAvatarURL,
            ),
          ),
        );
        if (result != null && result.isNotEmpty && mounted) {
          setState(() {
            _selectedAvatarURL = result;
          });
        }
      },
    );
  }

  Widget _buildCreateButton() {
    return Center(
      child: GestureDetector(
        onTap: _isCreating ? null : _createGroup,
        child: Container(
          width: MetricsScheme.buttonW,
          height: MetricsScheme.buttonH,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _isCreating ? colorsTheme.buttonColorPrimaryDisabled : colorsTheme.buttonColorPrimaryDefault,
            borderRadius: BorderRadius.circular(MetricsScheme.buttonRadius),
          ),
          child: _isCreating
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(colorsTheme.textColorButton),
                  ),
                )
              : Text(
                  chatLocale.create,
                  style: FontScheme.fontBodySemibold.copyWith(color: colorsTheme.textColorButton),
                ),
        ),
      ),
    );
  }

  Widget _buildSelectedMemberList() {
    if (widget.selectedMembers.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 24, 16, 8),
          child: Text(
            '${chatLocale.groupMemberSelected} (${widget.selectedMembers.length})',
            style: FontScheme.fontSummary.copyWith(
              color: colorsTheme.textColorSecondary,
            ),
          ),
        ),
        Container(
          color: colorsTheme.listColorDefault,
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            height: _memberAvatarSize + 6 + 17,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: widget.selectedMembers.length,
              itemBuilder: (context, index) {
                final member = widget.selectedMembers[index];
                final displayName = _getContactDisplayName(member);
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 20),
                  child: Column(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // 56pt rounded avatar (no 56 AvatarSize; scale xl).
                          SizedBox(
                            width: _memberAvatarSize,
                            height: _memberAvatarSize,
                            child: FittedBox(
                              child: Avatar.image(
                                name: displayName,
                                url: member.avatarURL,
                                size: AvatarSize.xl,
                              ),
                            ),
                          ),
                          PositionedDirectional(
                            top: -4,
                            end: -4,
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  widget.selectedMembers.removeAt(index);
                                });
                              },
                              child: SvgPicture.asset(
                                'chat_assets/icon/close.svg',
                                width: 18,
                                height: 18,
                                package: 'tencent_chat_uikit',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: _memberAvatarSize,
                        child: Text(
                          displayName,
                          maxLines: 1,
                          style: FontScheme.fontCaption.copyWith(
                            color: colorsTheme.textColorSecondary,
                          ),
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _createGroup() async {
    if (_isCreating) return;

    final groupName = _groupNameController.text.trim();
    if (groupName.isEmpty) {
      Toast.warning(context, chatLocale.inputGroupName);
      return;
    }

    setState(() {
      _isCreating = true;
    });

    final groupStore = group_api.GroupStore.shared;
    final result = await groupStore.createGroup(
        params: group_api.GroupCreateParams(
      groupType: _selectedGroupType,
      groupName: groupName,
      groupID: _groupIdController.text.trim().isNotEmpty ? _groupIdController.text.trim() : null,
      avatarURL: _selectedAvatarURL,
      memberList: widget.selectedMembers.map((c) => c.userID).toList(),
    ));
    if (result.isSuccess) {
      await Future.delayed(const Duration(milliseconds: 200));

      String loginUserID = LoginStore.shared.loginState.loginUserInfo?.userID ?? '';
      int cmdValue = _selectedGroupType == GroupType.community ? 1 : 0;
      Map<String, dynamic> customMessageJson = {
        'version': 4,
        'cmd': cmdValue,
        'businessID': 'group_create',
        'opUser': loginUserID,
        'content': chatLocale.createGroupTips,
      };

      String customData = ChatUtil.dictionary2JsonData(customMessageJson);

      MessageInputStore messageInputStore =
          MessageInputStore.create(conversationID: 'group_${result.groupID}');
      final sendMessageResult = await messageInputStore.sendMessage(
        payload: CustomSendMessagePayload(customData: customData),
      );
      if (!sendMessageResult.isSuccess) {
        debugPrint(
            "send create group custom message, errorCode:${sendMessageResult.errorCode}, errorMessage:${sendMessageResult.errorMessage}");
      }
      if (widget.onGroupCreated != null) {
        widget.onGroupCreated!(result.groupID, groupName, _selectedAvatarURL);
      }
    } else {
      if (mounted) {
        Toast.error(context, 'Failed, errorCode: ${result.errorCode}, errorMessage:${result.errorMessage}');
        debugPrint('createGroup failed, errorCode: ${result.errorCode}, errorMessage:${result.errorMessage}');
      }
    }

    if (mounted) {
      setState(() {
        _isCreating = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: colorsTheme.bgColorDefault,
      appBar: AppBar(
        backgroundColor: colorsTheme.bgColorDefault,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: MetricsScheme.navBarH,
        scrolledUnderElevation: 0,
        leading: IconButton.buttonContent(
          content: IconOnlyContent(ChatNavBackIcon(color: colorsTheme.textColorPrimary)),
          type: ButtonType.noBorder,
          size: ButtonSize.l,
          onClick: () => Navigator.of(context).pop(),
        ),
        title: Text(
          chatLocale.createGroupChat,
          style: FontScheme.fontNavTitle.copyWith(
            color: colorsTheme.textColorPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: MetricsScheme.groupGap),
                  SettingWidgets.buildSettingGroup(
                    context: context,
                    children: [
                      _buildTextField(
                        controller: _groupNameController,
                        label: chatLocale.groupName,
                        hintText: chatLocale.inputGroupName,
                      ),
                      _buildTextField(
                        controller: _groupIdController,
                        label: chatLocale.groupIDLabel,
                        hintText: chatLocale.groupIDOption,
                      ),
                      _buildAvatarRow(),
                      _buildGroupTypeSelector(),
                    ],
                  ),
                  _buildSelectedMemberList(),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 30),
              child: _buildCreateButton(),
            ),
          ),
        ],
      ),
    );
  }
}