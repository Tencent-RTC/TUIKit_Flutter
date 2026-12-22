import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart' hide IconButton;

import 'package:tencent_cloud_chat_sdk/models/v2_tim_group_member_operation_result.dart';

import '../../user_picker/user_picker.dart';
import '../../common/language/gen/chat_localizations.dart';
import '../../common/utils/uikit_util.dart';

class GroupAddMember extends StatefulWidget {
  final String groupID;
  final GroupMemberStore memberStore;

  const GroupAddMember({
    super.key,
    required this.groupID,
    required this.memberStore,
  });

  @override
  State<GroupAddMember> createState() => _GroupAddMemberState();
}

class _GroupAddMemberState extends State<GroupAddMember> {
  final ContactStore _contactStore = ContactStore.shared;
  bool _isLoading = true;
  List<UserPickerData> _dataSource = [];

  late SemanticColorScheme colorsTheme;
  late ChatLocalizations chatLocale;

  @override
  void initState() {
    super.initState();
    _fetchFriendList();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    chatLocale = ChatLocalizations.of(context);
    colorsTheme = BaseThemeProvider.colorsOf(context);
  }

  Future<void> _fetchFriendList() async {
    setState(() {
      _isLoading = true;
    });

    final result = await _contactStore.loadFriends();
    if (result.errorCode == 0) {
      _dataSource = _buildDataSource();
    } else {
      debugPrint('loadFriends failed, errorCode:${result.errorCode}, errorMessage:${result.errorMessage}');
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  List<UserPickerData> _buildDataSource() {
    final existingMemberIds = widget.memberStore.state.memberList.value.map((m) => m.userID).toSet();

    return _contactStore.state.friendList.value
        .map((friend) => UserPickerData(
              key: friend.userID,
              label: UIKitUtil.contactDisplayName(friend),
              avatarURL: friend.avatarURL,
              isPreSelected: existingMemberIds.contains(friend.userID),
            ))
        .toList();
  }

  void _onConfirm(List<UserPickerData> selectedItems) async {
    final userIDs = selectedItems.map((item) => item.key).toList();
    final result = await widget.memberStore.addMember(userIDList: userIDs);
    final inviteSubmitted = result.errorCode == 0 ||
        result.errorCode == V2TimGroupMemberOperationResult.OPERATION_RESULT_PENDING;
    if (!inviteSubmitted) {
      debugPrint('addMember failed, errorCode:${result.errorCode}, errorMessage:${result.errorMessage}');
      if (mounted) {
        Toast.error(context, chatLocale.addFailed);
      }
    } else {
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return UserPicker(
      dataSource: _dataSource,
      title: chatLocale.addMembers,
      maxCount: 20,
      isLoading: _isLoading,
      onConfirm: _onConfirm,
    );
  }
}
