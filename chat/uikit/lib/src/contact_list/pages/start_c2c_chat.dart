import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart' hide IconButton;
import 'package:tencent_chat_uikit/src/widgets/az_ordered_list.dart';
import '../../common/language/gen/chat_localizations.dart';
import '../../common/utils/uikit_util.dart';

class StartC2CChat extends StatefulWidget {
  final void Function(AZOrderedListItem user)? onSelect;

  const StartC2CChat({super.key, this.onSelect});

  @override
  State<StartC2CChat> createState() => _StartC2CChatState();
}

class _StartC2CChatState extends State<StartC2CChat> {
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
    await _contactStore.loadFriends();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: colorsTheme.bgColorOperate,
      appBar: AppBar(
        backgroundColor: colorsTheme.bgColorTopBar,
        toolbarHeight: MetricsScheme.navBarH,
        scrolledUnderElevation: 0,
        leading: IconButton.buttonContent(
          content: IconOnlyContent(ChatNavBackIcon(color: colorsTheme.textColorPrimary)),
          type: ButtonType.noBorder,
          size: ButtonSize.l,
          onClick: () => Navigator.of(context).pop(),
        ),
        title: Text(
          chatLocale.startConversation,
          style: FontScheme.fontNavTitle.copyWith(
            color: colorsTheme.textColorPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: ValueListenableBuilder<List<ContactInfo>>(
        valueListenable: _contactStore.state.friendList,
        builder: (context, friendList, child) {
          final dataSource = friendList
              .map((contact) => AZOrderedListItem(
                    key: contact.userID,
                    label: UIKitUtil.contactDisplayName(contact),
                    avatarURL: contact.avatarURL,
                    extraData: contact,
                  ))
              .toList();

          return AZOrderedList(
            dataSource: dataSource,
            config: AZOrderedListConfig(
              showIndexBar: true,
              emptyText: '',
              emptyIcon: Icon(
                Icons.people_outline,
                size: 80,
                color: colorsTheme.textColorSecondary,
              ),
              onItemClick: (item) {
                Navigator.pop(context);
                widget.onSelect?.call(item);
              },
            ),
          );
        },
      ),
    );
  }
}
