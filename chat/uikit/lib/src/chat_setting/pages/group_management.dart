import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:atomic_x_core/atomicxcore.dart';
import 'package:tencent_chat_uikit/src/common/utils/uikit_util.dart';
import 'package:flutter/material.dart' hide IconButton;

import 'group_add_mute_member.dart';
import '../../user_picker/user_picker.dart';
import '../../common/language/gen/chat_localizations.dart';

class GroupManagement extends StatefulWidget {
  final String groupID;
  final GroupMemberStore memberStore;

  const GroupManagement({
    super.key,
    required this.groupID,
    required this.memberStore,
  });

  @override
  State<GroupManagement> createState() => _GroupManagementState();
}

class _GroupManagementState extends State<GroupManagement> {
  late SemanticColorScheme colorsTheme;
  late ChatLocalizations chatLocale;
  GroupInfo? _groupInfo;

  @override
  void initState() {
    super.initState();
    _loadGroupInfo();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    chatLocale = ChatLocalizations.of(context);
    colorsTheme = BaseThemeProvider.colorsOf(context);
  }

  Future<void> _loadGroupInfo() async {
    final result = await GroupStore.shared.getGroupInfo(groupID: widget.groupID);
    if (result.isSuccess && result.groupInfo != null && mounted) {
      setState(() {
        _groupInfo = result.groupInfo;
      });
    }
  }

  Future<void> _onMuteAllChanged(bool value) async {
    final result = await GroupStore.shared.muteAllMembers(groupID: widget.groupID, isMuted: value);
    if (result.errorCode == 0) {
      if (mounted) {
        Toast.success(context, value ? chatLocale.groupMuteAllEnabled : chatLocale.groupMuteAllDisabled);
        _loadGroupInfo();
      }
    } else {
      debugPrint('setMuteAllMembers failed, errorCode:${result.errorCode}, errorMessage:${result.errorMessage}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAllMuted = _groupInfo?.isAllMuted ?? false;

    return Scaffold(
      backgroundColor: colorsTheme.bgColorDefault,
      appBar: AppBar(
        backgroundColor: colorsTheme.bgColorTopBar,
        scrolledUnderElevation: 0,
        leading: IconButton.buttonContent(
          content: IconOnlyContent(ChatNavBackIcon(color: colorsTheme.textColorPrimary)),
          type: ButtonType.noBorder,
          size: ButtonSize.l,
          onClick: () => Navigator.of(context).pop(),
        ),
        title: Text(
          chatLocale.groupManagement,
          style: FontScheme.fontNavTitle.copyWith(
            color: colorsTheme.textColorPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        left: false,
        right: false,
        child: Column(
          children: [
            const SizedBox(height: 8),
            _buildAdminSection(),
            Container(
              decoration: BoxDecoration(
                color: colorsTheme.bgColorOperate,
              ),
              child: Column(
                children: [
                  _buildSwitchRow(
                    title: chatLocale.muteAll,
                    value: isAllMuted,
                    onChanged: _onMuteAllChanged,
                  ),
                  Container(
                    width: double.infinity,
                    margin: EdgeInsets.zero,
                    decoration: BoxDecoration(
                      color: colorsTheme.buttonColorSecondaryHover,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Text(
                        chatLocale.groupMuteTip,
                        style: FontScheme.caption3Regular.copyWith(
                          color: colorsTheme.textColorSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (!isAllMuted) ...[
              const SizedBox(height: 16),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: colorsTheme.listColorHover,
                  ),
                  child: _buildMutedMembersList(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAdminSection() {
    return ValueListenableBuilder<List<GroupMember>>(
      valueListenable: widget.memberStore.state.memberList,
      builder: (context, members, child) {
        final admins = members.where((m) => m.role == GroupMemberRole.admin).toList();
        final selfID = LoginStore.shared.loginState.loginUserInfo?.userID ?? '';
        final selfIsOwner = members.any((m) => m.userID == selfID && m.role == GroupMemberRole.owner);
        final canManage = selfIsOwner && (_groupInfo?.groupType ?? GroupType.work) != GroupType.work;
        if (!canManage) return const SizedBox.shrink();

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 16),
          color: colorsTheme.bgColorOperate,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                chatLocale.admin,
                style: FontScheme.caption3Regular.copyWith(color: colorsTheme.textColorSecondary),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ...admins.map((member) => _buildAdminAvatarCell(member)),
                    _buildAdminActionCell(true),
                    if (admins.isNotEmpty) _buildAdminActionCell(false),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAdminAvatarCell(GroupMember member) {
    return Container(
      width: AvatarSize.l.value,
      margin: const EdgeInsets.only(right: 20),
      child: Column(
        children: [
          Avatar.image(
            url: member.avatarURL,
            name: UIKitUtil.memberDisplayName(member),
            size: AvatarSize.l,
          ),
          const SizedBox(height: 6),
          Text(
            UIKitUtil.memberDisplayName(member),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: FontScheme.caption3Regular.copyWith(color: colorsTheme.textColorSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminActionCell(bool isAdd) {
    return GestureDetector(
      onTap: () => _onAdminAction(isAdd),
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: AvatarSize.l.value,
        height: AvatarSize.l.value,
        margin: const EdgeInsets.only(right: 20),
        alignment: Alignment.center,
        child: CustomPaint(
          painter: _AdminDashedBorderPainter(
            color: colorsTheme.textColorTertiary,
            radius: MetricsScheme.avatarRadius,
          ),
          child: Center(
            child: Text(
              isAdd ? '+' : '\u2212',
              style: FontScheme.fontPageTitle.copyWith(
                color: colorsTheme.textColorTertiary,
                fontWeight: FontWeight.w400,
                height: 1.0,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _onAdminAction(bool isAdd) {
    final members = widget.memberStore.state.memberList.value;
    final candidates = members.where((m) =>
        m.role == (isAdd ? GroupMemberRole.member : GroupMemberRole.admin)).toList();
    final dataSource = candidates.map((m) => UserPickerData(
          key: m.userID,
          label: UIKitUtil.memberDisplayName(m),
          avatarURL: m.avatarURL,
        )).toList();

    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (context) => UserPicker(
        dataSource: dataSource,
        title: chatLocale.admin,
        maxCount: 20,
        onConfirm: (selected) async {
          for (final item in selected) {
            await widget.memberStore.setMemberRole(
              userID: item.key,
              role: isAdd ? GroupMemberRole.admin : GroupMemberRole.member,
            );
          }
          if (mounted && context.mounted) Navigator.of(context).pop();
        },
      ),
    ));
  }

  Widget _buildSwitchRow({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: FontScheme.caption1Regular.copyWith(
                color: colorsTheme.textColorPrimary,
              ),
            ),
          ),
          CustomSwitch(checked: value, onCheckedChange: onChanged),
        ],
      ),
    );
  }

  Widget _buildMutedMembersList() {
    return ValueListenableBuilder<List<GroupMember>>(
      valueListenable: widget.memberStore.state.memberList,
      builder: (context, members, child) {
        final mutedMembers = members.where((member) => member.isMuted).toList();
        return Column(
          children: [
            GestureDetector(
              onTap: _onAddMuteMember,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                color: colorsTheme.bgColorOperate,
                child: Row(
                  children: [
                    SizedBox(
                      width: 40,
                      height: 56,
                      child: Center(
                        child: Text(
                          '+',
                          style: FontScheme.fontPageTitle.copyWith(
                            color: colorsTheme.textColorTertiary,
                            fontWeight: FontWeight.w400,
                            height: 1.0,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        height: 56,
                        alignment: Alignment.centerLeft,
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: colorsTheme.strokeColorPrimary, width: 0.5),
                          ),
                        ),
                        child: Text(
                          chatLocale.addMuteMemberTip,
                          style: FontScheme.caption1Regular.copyWith(
                            color: colorsTheme.textColorLink,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: mutedMembers.isEmpty
                  ? Container()
                  : ListView.builder(
                      itemCount: mutedMembers.length,
                      itemBuilder: (context, index) {
                        final member = mutedMembers[index];
                        return _buildMutedMemberItem(member);
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  void _onAddMuteMember() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => GroupAddMuteMember(
          memberStore: widget.memberStore,
        ),
      ),
    );
  }

  Widget _buildMutedMemberItem(GroupMember member) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      margin: const EdgeInsets.only(bottom: 1),
      color: colorsTheme.bgColorOperate,
      child: Row(
        children: [
          Avatar.image(
            url: member.avatarURL,
            name: UIKitUtil.memberDisplayName(member),
            size: AvatarSize.m,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              UIKitUtil.memberDisplayName(member),
              style: FontScheme.caption2Regular.copyWith(
                color: colorsTheme.textColorPrimary,
              ),
            ),
          ),
          GestureDetector(
            onTap: () => _onUnmuteMember(member),
            child: Icon(
              Icons.remove_circle,
              color: colorsTheme.textColorError,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onUnmuteMember(GroupMember member) async {
    await widget.memberStore.muteMember(userID: member.userID, time: 0);
  }
}

class _AdminDashedBorderPainter extends CustomPainter {
  const _AdminDashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    const dashWidth = 4.0;
    const dashGap = 3.0;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    final dashed = Path();
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final end = (distance + dashWidth).clamp(0.0, metric.length);
        dashed.addPath(metric.extractPath(distance, end), Offset.zero);
        distance += dashWidth + dashGap;
      }
    }
    canvas.drawPath(dashed, paint);
  }

  @override
  bool shouldRepaint(covariant _AdminDashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}
