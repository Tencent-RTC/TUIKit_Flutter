import 'package:atomic_x_core/atomicxcore.dart';
import 'package:tencent_chat_uikit/src/common/utils/uikit_util.dart';
import 'package:flutter/material.dart';
import 'package:tencent_chat_uikit/src/base_component/basic_controls/avatar.dart';
import '../../common/language/gen/chat_localizations.dart';
import 'package:tencent_chat_uikit/src/base_component/theme/color_scheme.dart';
import 'package:tencent_chat_uikit/src/base_component/theme/font.dart';
import 'package:tencent_chat_uikit/src/base_component/theme/metrics.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tencent_chat_uikit/src/base_component/theme/theme_state.dart';
import 'package:tencent_chat_uikit/src/user_picker/user_picker.dart';

import 'mention_info.dart';

class MentionMemberPicker extends StatefulWidget {
  final String groupID;
  final Function(List<MentionInfo>) onMembersSelected;
  final VoidCallback? onCancel;

  const MentionMemberPicker({
    super.key,
    required this.groupID,
    required this.onMembersSelected,
    this.onCancel,
  });

  @override
  State<MentionMemberPicker> createState() => _MentionMemberPickerState();
}

class _MentionMemberPickerState extends State<MentionMemberPicker> with WidgetsBindingObserver {
  late GroupMemberStore _memberStore;
  late SemanticColorScheme _colorsTheme;
  late ChatLocalizations _chatLocale;

  bool _isLoading = false;
  List<UserPickerData> _memberDataSource = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _memberStore = GroupMemberStore.create(groupID: widget.groupID);
    _memberStore.state.memberList.addListener(_onMemberListChanged);
    _loadGroupMembers();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _memberStore.state.memberList.removeListener(_onMemberListChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (mounted) setState(() {});
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _colorsTheme = BaseThemeProvider.colorsOf(context);
    _chatLocale = ChatLocalizations.of(context);
  }

  void _onMemberListChanged() {
    if (mounted) _updateMemberDataSource();
  }

  void _updateMemberDataSource() {
    final members = _memberStore.state.memberList.value;
    final currentUserID = LoginStore.shared.loginState.loginUserInfo?.userID;

    final dataSource = members
        .where((member) => member.userID != currentUserID)
        .map((member) {
      return UserPickerData(
        key: member.userID,
        label: UIKitUtil.memberDisplayName(member),
        avatarURL: member.avatarURL,
        extraData: member,
      );
    }).toList();

    setState(() {
      _memberDataSource = dataSource;
    });
  }

  Future<void> _loadGroupMembers() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    await _memberStore.loadMembers();
    if (mounted) {
      _updateMemberDataSource();
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMoreGroupMembers() async {
    if (_isLoading) return;
    if (!_memberStore.state.hasMoreMembers.value) return;

    setState(() => _isLoading = true);
    await _memberStore.loadMoreMembers();
    if (mounted) {
      _updateMemberDataSource();
      setState(() => _isLoading = false);
    }
  }

  void _onAtAllTap() {
    final mentionInfo = MentionInfo(
      userID: MentionInfo.atAllUserID,
      displayName: _chatLocale.messageInputAllMembers,
      startIndex: 0,
    );
    widget.onMembersSelected([mentionInfo]);
  }

  void _onMembersConfirmed(List<UserPickerData> selectedItems) {
    final mentionInfos = selectedItems.map((item) {
      return MentionInfo(
        userID: item.key,
        displayName: item.label,
        startIndex: 0,
      );
    }).toList();

    widget.onMembersSelected(mentionInfos);
  }

  Widget _buildAtAllHeader() {
    final allMembersText = _chatLocale.messageInputAllMembers;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _onAtAllTap,
      child: Container(
        height: MetricsScheme.contactItemH,
        padding: EdgeInsets.symmetric(horizontal: MetricsScheme.screenPaddingH),
        color: _colorsTheme.listColorDefault,
        child: Row(
          children: [
            Container(
              width: AvatarSize.m.value,
              height: AvatarSize.m.value,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _colorsTheme.buttonColorPrimaryDefault,
                borderRadius: BorderRadius.circular(MetricsScheme.avatarRadius),
              ),
              child: SvgPicture.asset(
                'chat_assets/icon/mention_all.svg',
                package: 'tencent_chat_uikit',
                width: AvatarSize.m.value,
                height: AvatarSize.m.value,
                colorFilter: ColorFilter.mode(_colorsTheme.textColorButton, BlendMode.srcIn),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                allMembersText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FontScheme.fontBody.copyWith(
                  color: _colorsTheme.textColorPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _memberDataSource.isEmpty) {
      return Scaffold(
        backgroundColor: _colorsTheme.bgColorOperate,
        body: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(_colorsTheme.buttonColorPrimaryDefault),
          ),
        ),
      );
    }

    return UserPicker(
      dataSource: _memberDataSource,
      title: _chatLocale.selectMentionMember,
      headerWidget: _buildAtAllHeader(),
      onConfirm: _onMembersConfirmed,
      onReachEnd: _loadMoreGroupMembers,
    );
  }
}