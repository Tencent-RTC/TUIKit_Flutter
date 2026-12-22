import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:tuikit_atomic_x/base_component/utils/tui_event_bus.dart';
import '../../common/language/gen/chat_localizations.dart';

class JoinCallBannerUser {
  final String id;
  final String displayName;
  final String? avatarUrl;

  const JoinCallBannerUser({
    required this.id,
    required this.displayName,
    this.avatarUrl,
  });
}

class JoinInGroupCallWidget extends StatefulWidget {
  static const double defaultCollapsedHeight = JoinCallBannerCard.defaultCollapsedHeight;

  final List<String> userIDs;
  final String? roomId;
  final CallMediaType mediaType;
  final String groupId;
  final String? callId;
  final Map<String, JoinCallBannerUser>? initialUsers;
  final ValueChanged<double>? onCollapsedHeightChanged;

  const JoinInGroupCallWidget({
    required this.userIDs,
    required this.roomId,
    required this.mediaType,
    required this.groupId,
    required this.callId,
    this.initialUsers,
    this.onCollapsedHeightChanged,
    super.key,
  });

  @override
  State<JoinInGroupCallWidget> createState() => _JoinInGroupCallWidgetState();
}

class _JoinInGroupCallWidgetState extends State<JoinInGroupCallWidget> {
  late GroupMemberStore _memberStore;
  final Map<String, GroupMember> _memberCache = {};
  int _fetchGeneration = 0;
  String? _lastFetchedCallId;
  List<String> _lastFetchedUserIDs = const [];
  String _currentUserId = '';

  @override
  void initState() {
    super.initState();
    _memberStore = GroupMemberStore.create(groupID: widget.groupId);
    _currentUserId = LoginStore.shared.loginState.loginUserInfo?.userID ?? '';
    LoginStore.shared.addListener(_onLoginStateChanged);
    _updateUserAvatars(force: true);
  }

  @override
  void dispose() {
    LoginStore.shared.removeListener(_onLoginStateChanged);
    _fetchGeneration++;
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant JoinInGroupCallWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.groupId != oldWidget.groupId) {
      _memberStore = GroupMemberStore.create(groupID: widget.groupId);
      _memberCache.clear();
      _lastFetchedCallId = null;
      _lastFetchedUserIDs = const [];
      _updateUserAvatars(force: true);
      return;
    }
    _updateUserAvatars();
  }

  void _onLoginStateChanged() {
    final nextUserId = LoginStore.shared.loginState.loginUserInfo?.userID ?? '';
    if (nextUserId != _currentUserId && mounted) {
      setState(() {
        _currentUserId = nextUserId;
      });
    }
  }

  String _resolveDisplayName(String userId, GroupMember? member) {
    final initialUser = widget.initialUsers?[userId];
    final candidates = [
      member?.friendRemark,
      member?.nameCard,
      member?.nickname,
      initialUser?.displayName,
    ];
    for (final candidate in candidates) {
      if (candidate != null && candidate.trim().isNotEmpty) {
        return candidate;
      }
    }
    return userId;
  }

  String? _resolveAvatarUrl(String userId, GroupMember? member) {
    final memberUrl = member?.avatarURL;
    if (memberUrl != null && memberUrl.trim().isNotEmpty) {
      return memberUrl;
    }
    final initialUrl = widget.initialUsers?[userId]?.avatarUrl;
    if (initialUrl != null && initialUrl.trim().isNotEmpty) {
      return initialUrl;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final showJoinAction = _currentUserId.isEmpty || !widget.userIDs.contains(_currentUserId);
    final users = [
      for (final userId in widget.userIDs)
        JoinCallBannerUser(
          id: userId,
          displayName: _resolveDisplayName(userId, _memberCache[userId]),
          avatarUrl: _resolveAvatarUrl(userId, _memberCache[userId]),
        ),
    ];

    return JoinCallBannerCard(
      callId: widget.callId,
      groupId: widget.groupId,
      mediaType: widget.mediaType,
      users: users,
      showJoinAction: showJoinAction,
      onJoinTap: _joinInGroupCallAction,
      onCollapsedHeightChanged: widget.onCollapsedHeightChanged,
    );
  }

  void _joinInGroupCallAction() {
    FocusScope.of(context).unfocus();
    final params = PublishParams()
      ..isSticky = false
      ..data = {"callId": widget.callId};
    TUIEventBus.shared.publish("call.startJoin", null, params);
  }

  Future<void> _updateUserAvatars({bool force = false}) async {
    final userIds = List<String>.from(widget.userIDs);
    if (!force && widget.callId == _lastFetchedCallId && listEquals(userIds, _lastFetchedUserIDs)) {
      return;
    }
    _lastFetchedCallId = widget.callId;
    _lastFetchedUserIDs = userIds;
    final generation = ++_fetchGeneration;
    if (userIds.isEmpty) {
      return;
    }

    final result = await _memberStore.getMemberInfo(userIDList: userIds);
    if (!mounted || generation != _fetchGeneration) {
      return;
    }
    if (result.isSuccess) {
      for (final memberInfo in result.memberInfoList) {
        _memberCache[memberInfo.userID] = memberInfo;
      }
      setState(() {});
    }
  }
}

class JoinCallBannerCard extends StatefulWidget {
  static const double defaultCollapsedHeight = 60.0;

  final String? callId;
  final String groupId;
  final CallMediaType mediaType;
  final List<JoinCallBannerUser> users;
  final bool showJoinAction;
  final VoidCallback onJoinTap;
  final ValueChanged<double>? onCollapsedHeightChanged;

  const JoinCallBannerCard({
    required this.callId,
    required this.groupId,
    required this.mediaType,
    required this.users,
    required this.showJoinAction,
    required this.onJoinTap,
    this.onCollapsedHeightChanged,
    super.key,
  });

  @override
  State<JoinCallBannerCard> createState() => _JoinCallBannerCardState();
}

class _JoinCallBannerCardState extends State<JoinCallBannerCard>
    with SingleTickerProviderStateMixin {
  static const double _cardHorizontalMargin = 10.0;
  static const double _cardTopMargin = 6.0;
  static const double _cardBottomMargin = 8.0;
  static const double _cardCornerRadius = 12.0;
  static const double _headerHorizontalPadding = 14.0;
  static const double _headerVerticalPadding = 12.0;
  static const double _callIconSize = 22.0;
  static const double _chevronSize = 20.0;
  static const double _avatarSize = 52.0;
  static const double _avatarSpacing = 14.0;
  static const double _avatarTopPadding = 18.0;
  static const double _avatarBottomPadding = 30.0;
  static const double _joinButtonHeight = 48.0;
  static const Duration _expandDuration = Duration(milliseconds: 220);

  bool _isExpand = false;
  late AnimationController _expandController;
  late CurvedAnimation _expandAnimation;
  late Animation<double> _chevronTurnsAnimation;
  final ScrollController _avatarScrollController = ScrollController();
  final GlobalKey _headerKey = GlobalKey();
  bool _reportCollapsedHeightScheduled = false;
  double _lastReportedCollapsedHeight = -1;

  late ChatLocalizations _chatLocale;
  late SemanticColorScheme _colorsTheme;

  @override
  void initState() {
    super.initState();
    _expandController = AnimationController(
      vsync: this,
      duration: _expandDuration,
    );
    _expandAnimation = CurvedAnimation(
      parent: _expandController,
      curve: Curves.decelerate,
      reverseCurve: Curves.decelerate,
    );
    _chevronTurnsAnimation = Tween<double>(begin: 0.0, end: 0.5).animate(_expandAnimation);
    _scheduleCollapsedHeightReport();
  }

  @override
  void dispose() {
    _expandAnimation.dispose();
    _expandController.dispose();
    _avatarScrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _chatLocale = ChatLocalizations.of(context);
    _colorsTheme = BaseThemeProvider.colorsOf(context);
    _scheduleCollapsedHeightReport();
  }

  @override
  void didUpdateWidget(covariant JoinCallBannerCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.groupId != oldWidget.groupId || widget.callId != oldWidget.callId) {
      _resetExpandedWithoutAnimation();
    }
    _scheduleCollapsedHeightReport();
  }

  void _resetExpandedWithoutAnimation() {
    _isExpand = false;
    _expandController.value = 0.0;
    if (_avatarScrollController.hasClients) {
      _avatarScrollController.jumpTo(0.0);
    }
  }

  void _scheduleCollapsedHeightReport() {
    if (widget.onCollapsedHeightChanged == null || _reportCollapsedHeightScheduled) {
      return;
    }
    _reportCollapsedHeightScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _reportCollapsedHeightScheduled = false;
      if (!mounted) {
        return;
      }
      final renderBox = _headerKey.currentContext?.findRenderObject() as RenderBox?;
      if (renderBox == null || !renderBox.hasSize) {
        return;
      }
      final collapsedHeight = renderBox.size.height + _cardTopMargin + _cardBottomMargin;
      if (collapsedHeight > 0 && (collapsedHeight - _lastReportedCollapsedHeight).abs() > 0.5) {
        _lastReportedCollapsedHeight = collapsedHeight;
        widget.onCollapsedHeightChanged?.call(collapsedHeight);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(_cardCornerRadius);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        _cardHorizontalMargin,
        _cardTopMargin,
        _cardHorizontalMargin,
        _cardBottomMargin,
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {},
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            boxShadow: [
              BoxShadow(
                color: _colorsTheme.shadowColor,
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
              const BoxShadow(
                color: Color(0x0F000000),
                blurRadius: 2,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Material(
            color: _colorsTheme.bgColorOperate,
            surfaceTintColor: Colors.transparent,
            borderRadius: borderRadius,
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildHeaderRow(context),
                IgnorePointer(
                  ignoring: !_isExpand,
                  child: AnimatedBuilder(
                    animation: _expandAnimation,
                    builder: (context, child) {
                      final factor = _expandAnimation.value.clamp(0.0, 1.0);
                      if (factor == 0.0) {
                        return const SizedBox.shrink();
                      }
                      return ClipRect(
                        child: Align(
                          alignment: Alignment.topCenter,
                          heightFactor: factor,
                          child: child,
                        ),
                      );
                    },
                    child: FadeTransition(
                      opacity: _expandAnimation,
                      child: _buildExpandedContent(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderRow(BuildContext context) {
    return GestureDetector(
      key: _headerKey,
      behavior: HitTestBehavior.opaque,
      onTap: _toggleExpand,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: _headerHorizontalPadding,
          vertical: _headerVerticalPadding,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildCallIcon(context),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  _chatLocale.peopleOnCall(widget.users.length),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FontScheme.fontActionRegular.copyWith(
                    color: _colorsTheme.textColorPrimary,
                  ),
                ),
              ),
            ),
            RotationTransition(
              turns: _chevronTurnsAnimation,
              child: SizedBox(
                width: _chevronSize,
                height: _chevronSize,
                child: CustomPaint(
                  painter: _JoinCallChevronPainter(
                    color: _colorsTheme.textColorSecondary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCallIcon(BuildContext context) {
    final isAudio = widget.mediaType == CallMediaType.audio;
    final asset = isAudio
        ? 'chat_assets/icon/message_call_voice.svg'
        : 'chat_assets/icon/message_call_video.svg';
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return SizedBox(
      width: _callIconSize,
      height: _callIconSize,
      child: Center(
        child: Transform.flip(
          flipX: !isAudio && !isRtl,
          child: SvgPicture.asset(
            asset,
            package: 'tencent_chat_uikit',
            width: _callIconSize,
            height: isAudio ? 8.0 : 15.0,
            fit: BoxFit.contain,
            colorFilter: ColorFilter.mode(
              _colorsTheme.buttonColorPrimaryDefault,
              BlendMode.srcIn,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExpandedContent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final minContentWidth =
                (constraints.maxWidth - _headerHorizontalPadding * 2).clamp(0.0, double.infinity);
            return SingleChildScrollView(
              controller: _avatarScrollController,
              scrollDirection: Axis.horizontal,
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                _headerHorizontalPadding,
                _avatarTopPadding,
                _headerHorizontalPadding,
                _avatarBottomPadding,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: minContentWidth),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (int i = 0; i < widget.users.length; i++) ...[
                      if (i > 0) const SizedBox(width: _avatarSpacing),
                      _buildParticipantAvatar(widget.users[i]),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
        if (widget.showJoinAction) ...[
          Container(
            height: 1.0,
            color: _colorsTheme.strokeColorSecondary,
          ),
          InkWell(
            onTap: widget.onJoinTap,
            child: SizedBox(
              width: double.infinity,
              height: _joinButtonHeight,
              child: Center(
                child: Text(
                  _chatLocale.join,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FontScheme.caption1Regular.copyWith(
                    color: _colorsTheme.textColorPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildParticipantAvatar(JoinCallBannerUser user) {
    return SizedBox(
      width: _avatarSize,
      height: _avatarSize,
      child: FittedBox(
        child: Avatar.image(
          name: user.displayName,
          url: user.avatarUrl ?? '',
          size: AvatarSize.l,
        ),
      ),
    );
  }

  void _toggleExpand() {
    setState(() {
      _isExpand = !_isExpand;
      if (_isExpand) {
        _expandController.forward();
      } else {
        _expandController.reverse();
      }
    });
  }
}

class _JoinCallChevronPainter extends CustomPainter {
  final Color color;

  const _JoinCallChevronPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(size.width * 0.25, size.height * 0.38)
      ..lineTo(size.width * 0.5, size.height * 0.62)
      ..lineTo(size.width * 0.75, size.height * 0.38);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _JoinCallChevronPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
