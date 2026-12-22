import 'package:tencent_chat_uikit/tencent_chat_uikit.dart' hide Badge;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uikit_next/ai/ai_stay_reporter.dart';
import 'package:uikit_next/ai/ai_chat_home.dart';
import 'package:uikit_next/common/customer_seat_conversations.dart';
import 'package:uikit_next/common/language/gen/demo_localizations.dart';
import 'package:uikit_next/common/undisplayed_custom_message.dart';
import 'package:uikit_next/custom_messages/custom_link_message.dart';
import 'package:uikit_next/pages/settings_page.dart';
import 'package:uikit_next/widgets/tab_icon.dart';

class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  static const int _aiTabIndex = 0;
  // 登录后首次进入默认选中「消息」Tab（会话列表），Tab 顺序不变。
  static const int _messagesTabIndex = 1;
  // 无系统底部 inset 时 Tab 栏底部保底留白（对齐微信 Android：文字底到屏幕底约 8.6dp）
  static const double _tabBarMinBottomGap = 5;
  // Android View demo_tab_bar_height (tabBarH, excluding the bottom gap).
  static const double _tabBarHeight = 49;
  static const double _tabIconSize = 28;
  static const String _reportUrl = 'https://cloud.tencent.com/act/event/report-platform';

  final AIStayReporter _aiStayReporter = AIStayReporter();
  late ConversationListStore conversationListStore;
  late ChatLocalizations chatLocale;
  int _currentIndex = _messagesTabIndex;
  final ValueNotifier<bool> _aiTabVisible =
      ValueNotifier<bool>(_messagesTabIndex == _aiTabIndex);
  late List<_NavItem> _navItems;
  int totalUnreadCount = 0;
  static const double _badgeClearDragThreshold = 48;
  double _messageBadgeDragDy = 0;

  // Rebuilt in didChangeDependencies so the custom more-panel entry picks up
  // the current language when the user switches it.
  late List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_currentIndex == _aiTabIndex) _aiStayReporter.onEnter();
    conversationListStore = ConversationListStore.create();
    conversationListStore.state.totalUnreadCount
        .addListener(_onConversationListChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _aiStayReporter.onLeave();
    conversationListStore.state.totalUnreadCount
        .removeListener(_onConversationListChanged);
    _aiTabVisible.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_currentIndex == _aiTabIndex) _aiStayReporter.onEnter();
    } else if (state == AppLifecycleState.paused) {
      _aiStayReporter.onLeave();
    }
  }

  void _onConversationListChanged() {
    setState(() {
      totalUnreadCount = conversationListStore.state.totalUnreadCount.value;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    chatLocale = ChatLocalizations.of(context);
    // Both chat entry points get the same configs, so the custom message
    // renders and can be sent however the user reached the conversation.
    final messageListConfig = UndisplayedCustomMessageLogger.decorate(
        CustomLinkMessageManager.messageListConfig);
    final messageInputConfig = CustomLinkMessageManager.messageInputConfig(
            DemoLocalizations.of(context))
        .copyWith(
      isShowAudioCall: true,
      isShowVideoCall: true,
    );
    final chatSettingExtraActions = [
      ActionSheetItem(
        title: DemoLocalizations.of(context).report,
        isDestructive: true,
        onTap: _openReportPage,
      ),
    ];
    _pages = [
      _KeepAlivePage(
        child: AIChatHome(visible: _aiTabVisible),
      ),
      _KeepAlivePage(
        child: ConversationsPage(
          messageListConfig: messageListConfig,
          messageInputConfig: messageInputConfig,
          shouldHideConversation: CustomerSeatConversations.isCustomerSeat,
          chatSettingExtraActions: chatSettingExtraActions,
        ),
      ),
      _KeepAlivePage(
        child: ContactsPage(
          messageListConfig: messageListConfig,
          messageInputConfig: messageInputConfig,
          chatSettingExtraActions: chatSettingExtraActions,
        ),
      ),
      const _KeepAlivePage(child: SettingsPage()),
    ];
    _navItems = [
      _NavItem(
        iconType: TabIconType.ai,
        label: DemoLocalizations.of(context).aiTab,
      ),
      _NavItem(
        iconType: TabIconType.chats,
        label: chatLocale.chat,
      ),
      _NavItem(
        iconType: TabIconType.contact,
        label: chatLocale.contact,
      ),
      _NavItem(
        iconType: TabIconType.settings,
        label: chatLocale.me,
      ),
    ];
  }

  Future<void> _openReportPage() async {
    final opened = await launchUrl(Uri.parse(_reportUrl), mode: LaunchMode.externalApplication).catchError((_) => false);
    if (!opened && mounted) Toast.error(context, DemoLocalizations.of(context).openBrowserFailed);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: _pages,
        ),
        bottomNavigationBar: _buildBottomNavigationBar(),
      ),
    );
  }

  void _onTabTap(int index) {
    setState(() {
      _currentIndex = index;
    });
    _aiTabVisible.value = index == _aiTabIndex;
    if (index == _aiTabIndex) {
      _aiStayReporter.onEnter();
    } else {
      _aiStayReporter.onLeave();
    }
  }

  /// Static tab bar matching Android View demo_activity_main.xml: hairline
  /// strokeColorPrimary top divider, bgColorBottomBar, 49 content height plus
  /// a bottom gap of max(system inset, 5); each tab = 6 top padding, 28 icon,
  /// 2 gap, 10pt label, 1 bottom padding. No selection animation or font
  /// scaling (BottomNavigationBar defaults are not used).
  Widget _buildBottomNavigationBar() {
    final theme = BaseThemeProvider.of(context);
    final colors = theme.colors;

    final systemBottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final bottomGap = systemBottomInset > _tabBarMinBottomGap ? systemBottomInset : _tabBarMinBottomGap;
    final bottomBarColor = colors.bgColorBottomBar;
    final isDarkBottomBar = ThemeData.estimateBrightnessForColor(bottomBarColor) == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        systemNavigationBarColor: bottomBarColor,
        systemNavigationBarDividerColor: bottomBarColor,
        systemNavigationBarIconBrightness: isDarkBottomBar ? Brightness.light : Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: bottomBarColor,
          border: Border(
            top: BorderSide(color: colors.strokeColorPrimary, width: theme.metrics.dividerThickness),
          ),
        ),
        padding: EdgeInsets.only(bottom: bottomGap),
        child: SizedBox(
          height: _tabBarHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < _navItems.length; i++)
                Expanded(child: _buildNavItem(i, _navItems[i], colors)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, _NavItem item, SemanticColorScheme colors) {
    final isActive = index == _currentIndex;
    final fonts = BaseThemeProvider.of(context).fonts;
    Widget icon = TabIcon(
      iconType: item.iconType,
      isActive: isActive,
      size: _tabIconSize,
      activeColor: colors.tabColorSelected,
      inactiveColor: colors.tabColorUnselected,
    );

    if (item.iconType == TabIconType.chats) {
      icon = _buildTabBadge(icon, totalUnreadCount, colors, clearOnDragUp: true);
    } else if (item.iconType == TabIconType.contact) {
      icon = ValueListenableBuilder<int>(
        valueListenable: ContactStore.shared.state.friendApplicationUnreadCount,
        builder: (context, friendUnread, child) => ValueListenableBuilder<int>(
          valueListenable: GroupStore.shared.state.unreadApplicationCount,
          builder: (context, groupUnread, child) => _buildTabBadge(child!, friendUnread + groupUnread, colors),
          child: child,
        ),
        child: icon,
      );
    }

    return Semantics(
      button: true,
      selected: isActive,
      label: item.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _onTabTap(index),
        child: Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 1),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              const SizedBox(height: 2),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: fonts.fontTab.copyWith(
                  color: isActive ? colors.tabColorSelected : colors.tabColorUnselected,
                  height: 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Unread badge centered on the icon's top-end corner, 4 below its top edge
  /// (Android View BadgeDragPolicy.badgeTopEndPosition, verticalOffset 4dp).
  Widget _buildTabBadge(Widget icon, int unreadCount, SemanticColorScheme colors, {bool clearOnDragUp = false}) {
    if (unreadCount <= 0) return icon;
    final theme = BaseThemeProvider.of(context);
    final badgeH = theme.metrics.badgeH;
    final text = unreadCount > 99 ? '99+' : '$unreadCount';
    final dragDistance = clearOnDragUp ? _messageBadgeDragDy.abs() : 0.0;
    final dragScale = 1 + (dragDistance / _badgeClearDragThreshold).clamp(0.0, 1.0) * 0.2;
    Widget badge = Transform.translate(
      offset: Offset(0, clearOnDragUp ? _messageBadgeDragDy : 0),
      child: Transform.scale(
        scale: dragScale,
        child: Container(
          height: badgeH,
          constraints: BoxConstraints(minWidth: badgeH),
          padding: const EdgeInsets.symmetric(horizontal: 5),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.buttonColorHangupDefault,
            borderRadius: BorderRadius.circular(badgeH / 2),
          ),
          child: Text(
            text,
            style: theme.fonts.fontCaption.copyWith(
              color: colors.textColorButton,
              height: 1.0,
            ),
          ),
        ),
      ),
    );
    if (clearOnDragUp) {
      badge = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanUpdate: (details) {
          final next = (_messageBadgeDragDy + details.delta.dy).clamp(-_badgeClearDragThreshold * 1.5, 0.0);
          setState(() => _messageBadgeDragDy = next);
        },
        onPanEnd: (_) {
          final shouldClear = -_messageBadgeDragDy >= _badgeClearDragThreshold;
          setState(() => _messageBadgeDragDy = 0);
          if (shouldClear) {
            _clearAllUnread();
          }
        },
        onPanCancel: () => setState(() => _messageBadgeDragDy = 0),
        child: badge,
      );
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        PositionedDirectional(
          top: 4 - badgeH / 2,
          start: _tabIconSize,
          child: FractionalTranslation(
            translation: Offset(Directionality.of(context) == TextDirection.rtl ? 0.5 : -0.5, 0),
            child: badge,
          ),
        ),
      ],
    );
  }

  /// Drag the message-tab unread total upward to clear every conversation,
  /// matching the Android demo badge gesture.
  Future<void> _clearAllUnread() async {
    final store = conversationListStore;
    final conversations = store.state.conversationList.value;
    final marked = conversations
        .where((conversation) =>
            conversation.conversationMarkList.any((mark) => mark == ConversationMarkType.unread))
        .map((conversation) => conversation.conversationID)
        .toList();
    if (marked.isNotEmpty) {
      await store.markConversation(
        conversationIDList: marked,
        markType: ConversationMarkType.unread,
        enable: false,
      );
    }
    await store.clearConversationUnreadCount(conversationID: '');
    for (final conversation in conversations) {
      if (conversation.unreadCount <= 0) continue;
      await store.clearConversationUnreadCount(conversationID: conversation.conversationID);
    }
    if (!mounted) return;
    Toast.simple(context, DemoLocalizations.of(context).clearAllUnreadDone);
  }
}

class _NavItem {
  final TabIconType iconType;
  final String label;

  _NavItem({
    required this.iconType,
    required this.label,
  });
}

class _KeepAlivePage extends StatefulWidget {
  final Widget child;

  const _KeepAlivePage({required this.child});

  @override
  State<_KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<_KeepAlivePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}