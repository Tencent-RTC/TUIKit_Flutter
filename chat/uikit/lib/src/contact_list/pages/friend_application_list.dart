import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart' hide IconButton;
import '../../common/language/gen/chat_localizations.dart';
import '../widgets/application_list_widgets.dart';

class FriendApplicationList extends StatefulWidget {
  const FriendApplicationList({super.key});

  @override
  State<FriendApplicationList> createState() => _FriendApplicationListState();
}

class _FriendApplicationListState extends State<FriendApplicationList> {
  final ContactStore _contactStore = ContactStore.shared;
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
    await _contactStore.loadFriendApplications();
    await _contactStore.clearFriendApplicationUnreadCount();
  }

  @override
  Widget build(BuildContext context) {
    return ApplicationListPage<FriendApplicationInfo>(
      title: chatLocale.newFriend,
      applications: _contactStore.state.friendApplicationList,
      emptyIcon: Icons.people_outline,
      emptyText: chatLocale.noFriendApplicationList,
      appBarScrolledUnderElevation: 0,
      itemBuilder: (context, application) => ApplicationTile(
        name: application.title ?? application.userID,
        avatarURL: application.avatarURL,
        details: [
          if (application.addWording != null && application.addWording!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              application.addWording!,
              style: FontScheme.fontSummary.copyWith(
                color: colorsTheme.textColorSecondary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ApplicationActionButton.secondary(context, chatLocale.refuse, () => _refuseFriendApplication(application)),
            const SizedBox(width: 8),
            ApplicationActionButton.primary(context, chatLocale.agree, () => _acceptFriendApplication(application)),
          ],
        ),
      ),
    );
  }

  Future<void> _acceptFriendApplication(FriendApplicationInfo application) async {
    final result = await _contactStore.acceptFriendApplication(info: application);
    if (!result.isSuccess) {
      if (mounted) {
        Toast.error(context, '${result.errorMessage}');
      }
    }
  }

  Future<void> _refuseFriendApplication(FriendApplicationInfo application) async {
    final result = await _contactStore.refuseFriendApplication(info: application);
    if (!result.isSuccess) {
      if (mounted) {
        Toast.error(context, '${result.errorMessage}');
      }
    }
  }
}