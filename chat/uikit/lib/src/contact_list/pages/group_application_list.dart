import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:atomic_x_core/api/group/group_store.dart';
import 'package:flutter/material.dart' hide IconButton;
import '../../common/language/gen/chat_localizations.dart';
import '../widgets/application_list_widgets.dart';

class GroupApplicationList extends StatefulWidget {
  const GroupApplicationList({super.key});

  @override
  State<GroupApplicationList> createState() => _GroupApplicationListState();
}

class _GroupApplicationListState extends State<GroupApplicationList> {
  final GroupStore _groupStore = GroupStore.shared;
  late SemanticColorScheme colorsTheme;
  late ChatLocalizations chatLocale;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorsTheme = BaseThemeProvider.colorsOf(context);
    chatLocale = ChatLocalizations.of(context);
  }

  Future<void> _loadData() async {
    await _groupStore.loadApplications();
    await _groupStore.clearApplicationUnreadCount();
  }

  @override
  Widget build(BuildContext context) {
    return ApplicationListPage<GroupApplicationInfo>(
      title: chatLocale.groupChatNotifications,
      applications: _groupStore.state.applicationList,
      emptyIcon: Icons.group_outlined,
      emptyText: chatLocale.noGroupApplicationList,
      appBarElevation: 0,
      itemBuilder: _buildApplicationTile,
    );
  }

  Widget _buildApplicationTile(
    BuildContext context,
    GroupApplicationInfo application,
  ) {
    final joinContent = _getJoinGroupContent(application);
    return ApplicationTile(
      name: _getDisplayUserName(application),
      avatarURL: application.fromUserAvatarURL,
      details: [
        const SizedBox(height: 4),
        // Hide the join-content row entirely when there's no
        // request message / invite info, otherwise an empty
        // Text widget would still reserve a line of height,
        // leaving an awkward gap between the nickname and the
        // Group ID line.
        if (joinContent.isNotEmpty) ...[
          Text(
            joinContent,
            style: FontScheme.fontSummary.copyWith(
              color: colorsTheme.textColorSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
        ],
        Text(
          'Group ID: ${application.groupID}',
          style: FontScheme.caption3Regular.copyWith(
            color: colorsTheme.textColorTertiary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
      trailing: _buildActionButtons(application),
    );
  }

  String _getDisplayUserName(GroupApplicationInfo application) {
    if (application.fromUserNickname != null && application.fromUserNickname!.isNotEmpty) {
      return application.fromUserNickname!;
    } else {
      return application.fromUser ?? '';
    }
  }

  String _getJoinGroupContent(GroupApplicationInfo application) {
    if (application.type == GroupApplicationType.inviteApprovedByAdmin) {
      final toUser = application.toUser;
      if (toUser == null || toUser.isEmpty) return '';
      return '${chatLocale.invite} $toUser';
    }
    // Use ?? to avoid the literal string "null" leaking into the UI when
    // requestMsg is missing.
    return application.requestMsg ?? '';
  }

  Widget _buildActionButtons(GroupApplicationInfo application) {
    if (application.handledStatus != GroupApplicationHandledStatus.unhandled) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: colorsTheme.strokeColorPrimary,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          application.handledResult == GroupApplicationHandledResult.agreed
              ? chatLocale.accepted
              : chatLocale.refused,
          style: FontScheme.caption2Medium.copyWith(
            color: colorsTheme.textColorSecondary,
          ),
        ),
      );
    }

    return Row(
      children: [
        ApplicationActionButton.primary(context, chatLocale.agree, () => _acceptGroupApplication(application)),
        const SizedBox(width: 8),
        ApplicationActionButton.secondary(context, chatLocale.refuse, () => _refuseGroupApplication(application)),
      ],
    );
  }

  Future<void> _acceptGroupApplication(GroupApplicationInfo application) async {
    final result = await _groupStore.acceptApplication(info: application);
    if (!result.isSuccess) {
      if (mounted) {
        Toast.error(context, chatLocale.groupApplicationAllReadyBeenProcessed);
      }
    }
  }

  Future<void> _refuseGroupApplication(GroupApplicationInfo application) async {
    final result = await _groupStore.refuseApplication(info: application);
    if (!result.isSuccess) {
      if (mounted) {
        Toast.error(context, chatLocale.groupApplicationAllReadyBeenProcessed);
      }
    }
  }
}