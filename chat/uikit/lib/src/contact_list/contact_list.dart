import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:tencent_chat_uikit/src/contact_list/pages/group_application_list.dart';
import 'package:atomic_x_core/atomicxcore.dart';
import 'package:atomic_x_core/api/group/group_store.dart' as group_api;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'pages/blacklist.dart';
import 'pages/friend_application_list.dart';
import 'pages/group_list.dart';
import 'package:tencent_chat_uikit/src/widgets/az_ordered_list.dart';
import '../common/language/gen/chat_localizations.dart';
import '../common/utils/uikit_util.dart';

typedef OnGroupClick = void Function(ContactInfo contactInfo);
typedef OnContactClick = void Function(ContactInfo contactInfo);

/// Entry icons match the contact avatar footprint so labels and dividers line up.
const AvatarSize _menuIconSize = azItemAvatarSize;

class ContactList extends StatefulWidget {
  final Function(ContactInfo contactInfo)? onGroupClick;
  final Function(ContactInfo contactInfo)? onContactClick;

  const ContactList({
    super.key,
    this.onGroupClick,
    this.onContactClick,
  });

  @override
  State<ContactList> createState() => _ContactListState();
}

class _ContactListState extends State<ContactList> {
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

  final group_api.GroupStore _groupStore = group_api.GroupStore.shared;

  Future<void> _loadData() async {
    await Future.wait([
      _contactStore.loadFriends(),
      _contactStore.loadFriendApplications(),
      _groupStore.loadApplications(),
    ]);
  }

  Widget _buildMenuTile({
    required String assetName,
    required Color tileColor,
    required String title,
    String? badge,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        color: colorsTheme.listColorDefault,
        height: azItemHeight,
        padding: const EdgeInsets.symmetric(horizontal: azItemHorizontalPadding),
        child: Row(
          children: [
            Container(
              width: _menuIconSize.value,
              height: _menuIconSize.value,
              decoration: BoxDecoration(
                color: tileColor,
                borderRadius: BorderRadius.circular(6),
              ),
              child: SvgPicture.asset(
                'chat_assets/icon/$assetName',
                width: _menuIconSize.value,
                height: _menuIconSize.value,
                colorFilter: ColorFilter.mode(colorsTheme.textColorButton, BlendMode.srcIn),
                package: 'tencent_chat_uikit',
              ),
            ),
            const SizedBox(width: azItemAvatarSpacing),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: FontScheme.fontBody.copyWith(
                  color: colorsTheme.textColorPrimary,
                ),
              ),
            ),
            if (badge != null)
              Container(
                height: MetricsScheme.badgeH,
                constraints: BoxConstraints(minWidth: MetricsScheme.badgeH),
                padding: const EdgeInsets.symmetric(horizontal: 5),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colorsTheme.buttonColorHangupDefault,
                  borderRadius: BorderRadius.circular(MetricsScheme.badgeH / 2),
                ),
                child: Text(
                  badge,
                  style: FontScheme.fontCaption.copyWith(
                    color: colorsTheme.textColorButton,
                    height: 1.0,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static Widget buildDivider(BuildContext context) {
    return buildAZItemDivider(BaseThemeProvider.colorsOf(context));
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<ContactInfo>>(
      valueListenable: _contactStore.state.friendList,
      builder: (context, friendList, _) {
        return ValueListenableBuilder<int>(
          valueListenable: _contactStore.state.friendApplicationUnreadCount,
          builder: (context, friendAppUnread, _) {
            return ValueListenableBuilder<int>(
              valueListenable: _groupStore.state.unreadApplicationCount,
              builder: (context, groupAppUnread, _) {
                final dataSource = friendList
                    .map((contact) => AZOrderedListItem(
                          key: contact.userID,
                          label: UIKitUtil.contactDisplayName(contact),
                          avatarURL: contact.avatarURL,
                        ))
                    .toList();

                final header = Container(
                  color: colorsTheme.listColorDefault,
                  child: Column(
                    children: [
                      _buildMenuTile(
                        assetName: 'contact_new_friend.svg',
                        tileColor: colorsTheme.tagColorLevel2,
                        title: chatLocale.newFriend,
                        badge: friendAppUnread > 0 ? friendAppUnread.toString() : null,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const FriendApplicationList(),
                            ),
                          );
                        },
                      ),
                      buildDivider(context),
                      _buildMenuTile(
                        assetName: 'contact_group_notification.svg',
                        tileColor: colorsTheme.tagColorLevel1,
                        title: chatLocale.groupChatNotifications,
                        badge: groupAppUnread > 0 ? groupAppUnread.toString() : null,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const GroupApplicationList(),
                            ),
                          );
                        },
                      ),
                      buildDivider(context),
                      _buildMenuTile(
                        assetName: 'contact_my_groups.svg',
                        tileColor: colorsTheme.buttonColorPrimaryDefault,
                        title: chatLocale.myGroups,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => GroupList(
                                onGroupClick: widget.onGroupClick,
                              ),
                            ),
                          );
                        },
                      ),
                      buildDivider(context),
                      _buildMenuTile(
                        assetName: 'contact_blacklist.svg',
                        tileColor: colorsTheme.tagColorLevel4,
                        title: chatLocale.blackList,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => Blacklist(
                                onContactClick: widget.onContactClick,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                );

                return AZOrderedList(
                  dataSource: dataSource,
                  header: header,
                  config: AZOrderedListConfig(
                    showIndexBar: true,
                    emptyText: '',
                    onItemClick: (item) {
                      if (widget.onContactClick != null) {
                        ContactInfo contactInfo = ContactInfo(
                          userID: item.key,
                          nickname: item.label,
                          avatarURL: item.avatarURL,
                        );

                        widget.onContactClick!(contactInfo);
                      }
                    },
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}