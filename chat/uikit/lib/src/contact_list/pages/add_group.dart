import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:atomic_x_core/api/group/group_store.dart' as group_api;
import 'package:flutter/material.dart' hide IconButton;
import 'package:tencent_cloud_chat_sdk/native_im/bindings/native_imsdk_bindings_generated.dart';
import '../../common/language/gen/chat_localizations.dart';
import '../widgets/add_contact_widgets.dart';

class AddGroup extends StatefulWidget {
  const AddGroup({super.key});

  @override
  State<AddGroup> createState() => _AddGroupState();
}

class _AddGroupState extends State<AddGroup> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _verificationController = TextEditingController();
  final group_api.GroupStore _groupStore = group_api.GroupStore.shared;
  group_api.GroupInfo? _searchResult;
  bool _showJoinGroupDetail = false;

  late SemanticColorScheme colorsTheme;
  late ChatLocalizations chatLocale;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorsTheme = BaseThemeProvider.colorsOf(context);
    chatLocale = ChatLocalizations.of(context);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _verificationController.dispose();
    super.dispose();
  }

  void _searchGroup() async {
    final groupId = _searchController.text.trim();
    if (groupId.isEmpty) return;

    setState(() {
      _searchResult = null;
      _showJoinGroupDetail = false;
    });

    final result = await _groupStore.getGroupInfo(groupID: groupId);
    if (result.errorCode == 0 && result.groupInfo != null) {
      setState(() {
        _searchResult = result.groupInfo;
      });
    } else {
      if (!mounted) {
        return;
      }

      if (result.errorCode == TIMErrCode.ERR_SVR_GROUP_INVALID_GROUPID.value) {
        Toast.error(context, chatLocale.groupIDInvalid);
      } else {
        debugPrint('getGroupInfo failed, errorCode:${result.errorCode}, errorMessage:${result.errorMessage}');
      }
    }
  }

  void _onGroupCardTapped() {
    if (_searchResult == null) return;

    // GroupInfo has no isInGroup, so the join detail is always shown.
    setState(() {
      _showJoinGroupDetail = true;
    });
  }

  void _sendJoinGroupRequest() async {
    if (_searchResult == null) return;

    try {
      final result = await _groupStore.joinGroup(
        groupID: _searchResult!.groupID,
        message: _verificationController.text.trim(),
      );

      if (mounted) {
        if (result.errorCode == 0) {
          Toast.success(context, chatLocale.joinedGroupSuccessfully);
          Navigator.pop(context);
        } else {
          if (result.errorCode == TIMErrCode.ERR_SVR_GROUP_PERMISSION_DENY.value) {
            Toast.error(context, chatLocale.addGroupPermissionDeny);
          } else if (result.errorCode == TIMErrCode.ERR_SVR_GROUP_ALLREADY_MEMBER.value) {
            Toast.error(context, chatLocale.addGroupAlreadyMember);
          } else if (result.errorCode == TIMErrCode.ERR_SVR_GROUP_NOT_FOUND.value) {
            Toast.error(context, chatLocale.addGroupNotFound);
          } else if (result.errorCode == TIMErrCode.ERR_SVR_GROUP_FULL_MEMBER_COUNT.value) {
            Toast.error(context, chatLocale.addGroupFullMember);
          } else {
            Toast.error(context, result.errorMessage ?? '');
          }
        }
      }
    } catch (e) {
      if (mounted) {
        Toast.error(context, chatLocale.joinGroupFailed);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: colorsTheme.bgColorDefault,
      appBar: AppBar(
        backgroundColor: colorsTheme.bgColorDefault,
        surfaceTintColor: colorsTheme.clearColor,
        toolbarHeight: MetricsScheme.navBarH,
        title: Text(
          chatLocale.joinGroup,
          style: FontScheme.fontNavTitle.copyWith(color: colorsTheme.textColorPrimary),
        ),
        centerTitle: true,
        elevation: 0,
        leading: IconButton.buttonContent(
          content: IconOnlyContent(ChatNavBackIcon(color: colorsTheme.textColorPrimary)),
          type: ButtonType.noBorder,
          size: ButtonSize.l,
          onClick: () {
            if (_showJoinGroupDetail) {
              setState(() {
                _showJoinGroupDetail = false;
              });
            } else {
              Navigator.pop(context);
            }
          },
        ),
      ),
      body: _showJoinGroupDetail ? _buildJoinGroupDetail() : _buildSearchInterface(),
    );
  }

  Widget _buildSearchInterface() {
    final result = _searchResult;
    return AddContactSearchView(
      controller: _searchController,
      hintText: chatLocale.searchGroupID,
      onSearch: _searchGroup,
      emptyText: chatLocale.searchGroupIDHint,
      result: result == null
          ? null
          : AddContactResultCard(
              name: result.groupName ?? '',
              avatarURL: result.avatarURL,
              idLabel: 'ID',
              id: result.groupID,
              onTap: _onGroupCardTapped,
            ),
    );
  }

  Widget _buildJoinGroupDetail() {
    final group = _searchResult;
    if (group == null) return const SizedBox();

    return AddContactDetailView(
      name: group.groupName ?? '',
      avatarURL: group.avatarURL,
      infoLines: ['ID：${group.groupID}'],
      verificationController: _verificationController,
      onSend: _sendJoinGroupRequest,
    );
  }
}