import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' hide IconButton;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../common/language/gen/chat_localizations.dart';

String getGroupTypeName(BuildContext context, GroupType type) {
  ChatLocalizations chatLocale = ChatLocalizations.of(context);
  switch (type) {
    case GroupType.work:
      return chatLocale.groupWork;
    case GroupType.publicGroup:
      return chatLocale.groupPublic;
    case GroupType.meeting:
      return chatLocale.groupMeeting;
    case GroupType.community:
      return chatLocale.groupCommunity;
    case GroupType.avChatRoom:
      return chatLocale.groupWork;
  }
}

class GroupTypeSelector extends StatefulWidget {
  static const String imProductDocURL = "https://www.tencentcloud.com/document/product/1047/33515";

  final GroupType selectedGroupType;

  const GroupTypeSelector({
    super.key,
    required this.selectedGroupType,
  });

  @override
  State<GroupTypeSelector> createState() => _GroupTypeSelectorState();
}

class _GroupTypeSelectorState extends State<GroupTypeSelector> {
  late GroupType _selectedGroupType;
  late SemanticColorScheme colorsTheme;
  late ChatLocalizations chatLocale;
  late final TapGestureRecognizer _docLinkRecognizer = TapGestureRecognizer()..onTap = _launchProductDocUrl;

  final List<GroupType> _groupTypes = [
    GroupType.work,
    GroupType.publicGroup,
    GroupType.meeting,
    GroupType.community,
  ];

  @override
  void initState() {
    super.initState();
    _selectedGroupType = widget.selectedGroupType;
  }

  @override
  void dispose() {
    _docLinkRecognizer.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorsTheme = BaseThemeProvider.colorsOf(context);
    chatLocale = ChatLocalizations.of(context);
  }

  String _getGroupTypeFullName(GroupType type) {
    switch (type) {
      case GroupType.work:
        return chatLocale.groupWorkType;
      case GroupType.publicGroup:
        return chatLocale.groupPublicType;
      case GroupType.meeting:
        return chatLocale.groupMeetingType;
      case GroupType.community:
        return chatLocale.groupCommunityType;
      case GroupType.avChatRoom:
        return chatLocale.groupWorkType;
    }
  }

  String _getGroupTypeDescription(GroupType type) {
    switch (type) {
      case GroupType.work:
        return chatLocale.groupWorkDesc;
      case GroupType.publicGroup:
        return chatLocale.groupPublicDesc;
      case GroupType.meeting:
        return chatLocale.groupMeetingDesc;
      case GroupType.community:
        return chatLocale.groupCommunityDesc;
      case GroupType.avChatRoom:
        return chatLocale.groupWorkDesc;
    }
  }

  void _launchProductDocUrl() async {
    final uri = Uri.parse(GroupTypeSelector.imProductDocURL);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      debugPrint('cannot open url: ${GroupTypeSelector.imProductDocURL}');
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
        scrolledUnderElevation: 0,
        toolbarHeight: MetricsScheme.navBarH,
        leading: IconButton.buttonContent(
          content: IconOnlyContent(ChatNavBackIcon(color: colorsTheme.textColorPrimary)),
          type: ButtonType.noBorder,
          size: ButtonSize.l,
          onClick: () => Navigator.of(context).pop(),
        ),
        title: Text(
          chatLocale.selectGroupType,
          style: FontScheme.fontNavTitle.copyWith(
            color: colorsTheme.textColorPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        children: [
          Container(
            color: colorsTheme.listColorDefault,
            child: Column(
              children: [
                for (int i = 0; i < _groupTypes.length; i++) _buildTypeRow(_groupTypes[i], showDivider: i > 0),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsetsDirectional.symmetric(horizontal: MetricsScheme.screenPaddingH, vertical: 12),
            child: Text.rich(
              TextSpan(
                style: FontScheme.fontSummary.copyWith(color: colorsTheme.textColorSecondary),
                children: [
                  TextSpan(text: chatLocale.groupTypeDocPrefix),
                  TextSpan(
                    text: chatLocale.groupTypeDocLink,
                    style: FontScheme.fontSummary.copyWith(color: colorsTheme.textColorLink),
                    recognizer: _docLinkRecognizer,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeRow(GroupType type, {required bool showDivider}) {
    final isSelected = _selectedGroupType == type;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() {
          _selectedGroupType = type;
        });
        Navigator.of(context).pop(type);
      },
      child: Container(
        decoration: BoxDecoration(
          border: showDivider
              ? Border(
                  top: BorderSide(color: colorsTheme.strokeColorSecondary, width: MetricsScheme.dividerThickness),
                )
              : null,
        ),
        padding: EdgeInsets.all(MetricsScheme.screenPaddingH),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _getGroupTypeFullName(type),
                    style: FontScheme.fontBody.copyWith(color: colorsTheme.textColorPrimary),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _getGroupTypeDescription(type),
                    style: FontScheme.fontSummary.copyWith(
                      color: colorsTheme.textColorSecondary,
                      height: 20 / 14,
                    ),
                    softWrap: true,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 22,
              height: 22,
              child: isSelected
                  ? SvgPicture.asset(
                      'chat_assets/icon/group_type_check.svg',
                      package: 'tencent_chat_uikit',
                      width: 22,
                      height: 22,
                      colorFilter: ColorFilter.mode(colorsTheme.buttonColorPrimaryDefault, BlendMode.srcIn),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
