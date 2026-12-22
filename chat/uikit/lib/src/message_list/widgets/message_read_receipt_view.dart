import 'dart:io';
import 'dart:math' as math;

import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart' hide IconButton;
import 'package:tencent_chat_uikit/src/message_input/src/chat_special_text_span_builder.dart';
import 'package:tencent_chat_uikit/src/third_party/extended_text/extended_text.dart';
import '../../common/language/gen/chat_localizations.dart';
import '../../common/utils/time_util.dart';
import '../utils/message_utils.dart';
import 'message_types/file_message_widget.dart';
import 'message_types/image_message_widget.dart';
import 'message_types/video_message_widget.dart';

const double _previewMediaLongSide = 120;
const double _previewMediaShortSideMin = 48;
const double _previewPlayIconSize = 32;
const double _previewFileIconSize = 40;

class MessageReadReceiptView extends StatefulWidget {
  final MessageActionStore messageActionStore;
  final MessageListStore messageListStore;
  final MessageInfo message;

  const MessageReadReceiptView({
    super.key,
    required this.messageActionStore,
    required this.messageListStore,
    required this.message,
  });

  @override
  State<MessageReadReceiptView> createState() => _MessageReadReceiptViewState();
}

class _MessageReadReceiptViewState extends State<MessageReadReceiptView> {
  bool _showReadTab = true;
  List<GroupMember> _readMemberList = [];
  bool _hasMoreReadMembers = true;
  List<GroupMember> _unReadMemberList = [];
  bool _hasMoreUnReadMembers = true;
  bool _isLoadingRead = false;
  bool _isLoadingUnread = false;

  late ChatLocalizations _chatLocale;

  @override
  void initState() {
    super.initState();
    _addStateListeners();
    _loadInitialData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _chatLocale = ChatLocalizations.of(context);
  }

  @override
  void dispose() {
    _removeStateListeners();
    super.dispose();
  }

  void _addStateListeners() {
    final state = widget.messageActionStore.state;
    state.readMemberList.addListener(_onStateChanged);
    state.unreadMemberList.addListener(_onStateChanged);
    state.hasMoreReadMembers.addListener(_onStateChanged);
    state.hasMoreUnreadMembers.addListener(_onStateChanged);
  }

  void _removeStateListeners() {
    final state = widget.messageActionStore.state;
    state.readMemberList.removeListener(_onStateChanged);
    state.unreadMemberList.removeListener(_onStateChanged);
    state.hasMoreReadMembers.removeListener(_onStateChanged);
    state.hasMoreUnreadMembers.removeListener(_onStateChanged);
  }

  void _onStateChanged() {
    if (mounted) {
      setState(() {
        final state = widget.messageActionStore.state;
        _readMemberList = state.readMemberList.value;
        _hasMoreReadMembers = state.hasMoreReadMembers.value;
        _unReadMemberList = state.unreadMemberList.value;
        _hasMoreUnReadMembers = state.hasMoreUnreadMembers.value;
      });
    }
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoadingRead = true;
      _isLoadingUnread = true;
    });

    await Future.wait([
      widget.messageActionStore.loadReadMembers(count: 20).then((_) {
        if (mounted) setState(() => _isLoadingRead = false);
      }),
      widget.messageActionStore.loadUnreadMembers(count: 20).then((_) {
        if (mounted) setState(() => _isLoadingUnread = false);
      }),
    ]);
  }

  Future<void> _loadMoreMembers({required bool isRead}) async {
    await widget.messageActionStore.loadMoreMembers(isRead: isRead);
  }

  String get _formattedDate {
    return TimeUtil.convertToFormatTime(
      widget.message.timestamp ?? 0,
      context,
      style: TimeFormatStyle.messageList,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);
    final isRead = _showReadTab;
    final isLoading = isRead ? _isLoadingRead : _isLoadingUnread;
    final members = isRead ? _readMemberList : _unReadMemberList;
    final hasMore = isRead ? _hasMoreReadMembers : _hasMoreUnReadMembers;

    return Scaffold(
      backgroundColor: colorsTheme.bgColorDefault,
      appBar: AppBar(
        backgroundColor: colorsTheme.listColorDefault,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: MetricsScheme.navBarH,
        shape: Border(
          bottom: BorderSide(color: colorsTheme.strokeColorPrimary, width: MetricsScheme.dividerThickness),
        ),
        leading: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Center(
            child: ChatNavBackIcon(color: colorsTheme.textColorPrimary),
          ),
        ),
        title: Text(
          _chatLocale.readReceiptTitle,
          style: FontScheme.fontNavTitle.copyWith(
            color: colorsTheme.textColorPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: colorsTheme.listColorDefault,
            padding: EdgeInsets.all(MetricsScheme.screenPaddingH),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formattedDate,
                  style: FontScheme.fontTip.copyWith(color: colorsTheme.textColorSummary),
                ),
                const SizedBox(height: 8),
                _buildMessageContent(colorsTheme),
              ],
            ),
          ),
          SizedBox(height: MetricsScheme.groupGap),
          _buildTabs(colorsTheme),
          Expanded(
            child: Container(
              color: colorsTheme.listColorDefault,
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      itemCount: members.length + (hasMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index >= members.length) {
                          return _buildLoadMoreButton(isRead: isRead, colorsTheme: colorsTheme);
                        }
                        return _buildUserRow(members[index], colorsTheme);
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs(SemanticColorScheme colorsTheme) {
    final readCount = widget.message.readReceiptInfo?.readCount ?? _readMemberList.length;
    final unreadCount = widget.message.readReceiptInfo?.unreadCount ?? _unReadMemberList.length;
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: colorsTheme.listColorDefault,
        border: Border(
          bottom: BorderSide(color: colorsTheme.strokeColorSecondary, width: MetricsScheme.dividerThickness),
        ),
      ),
      child: Row(
        children: [
          _buildTab('${_chatLocale.groupReadBy} ($readCount)', true, colorsTheme),
          _buildTab('${_chatLocale.groupDeliveredTo} ($unreadCount)', false, colorsTheme),
        ],
      ),
    );
  }

  Widget _buildTab(String title, bool isReadTab, SemanticColorScheme colorsTheme) {
    final selected = _showReadTab == isReadTab;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _showReadTab = isReadTab),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              title,
              style: (selected ? FontScheme.fontSubBody.copyWith(fontWeight: FontWeight.w500) : FontScheme.fontSubBody)
                  .copyWith(color: selected ? colorsTheme.buttonColorPrimaryDefault : colorsTheme.textColorSecondary),
            ),
            const SizedBox(height: 11),
            Container(
              width: 32,
              height: 3,
              decoration: BoxDecoration(
                color: selected ? colorsTheme.buttonColorPrimaryDefault : Colors.transparent,
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The preview follows the message type — text (with inline emoji),
  /// image / video thumbnails, a file card; anything else falls back to the
  /// shared summary, e.g. "[Voice]".
  Widget _buildMessageContent(SemanticColorScheme colorsTheme) {
    final message = widget.message;
    if (message.status != MessageStatus.revoked) {
      final payload = message.messagePayload;
      switch (payload) {
        case TextMessagePayload p:
          return _buildTextPreview(p.text, colorsTheme);
        case ImageMessagePayload p:
          final path = ImageMessageWidget.resolveDisplayPath(p);
          if (path != null) {
            return _buildMediaPreview(
              path: path,
              sourceWidth: p.originalImageWidth.toDouble(),
              sourceHeight: p.originalImageHeight.toDouble(),
              isVideo: false,
              colorsTheme: colorsTheme,
            );
          }
          break;
        case VideoMessagePayload p:
          final path = VideoMessageWidget.resolveSnapshotPath(p);
          if (path != null) {
            return _buildMediaPreview(
              path: path,
              sourceWidth: p.videoSnapshotWidth.toDouble(),
              sourceHeight: p.videoSnapshotHeight.toDouble(),
              isVideo: true,
              colorsTheme: colorsTheme,
            );
          }
          break;
        case FileMessagePayload p:
          return _buildFilePreview(p, colorsTheme);
        default:
          break;
      }
    }
    return _buildTextPreview(MessageUtil.getMessageAbstract(message, context), colorsTheme);
  }

  Widget _buildTextPreview(String text, SemanticColorScheme colorsTheme) {
    return ExtendedText(
      text,
      specialTextSpanBuilder: ChatSpecialTextSpanBuilder(
        colorScheme: colorsTheme,
        onTapUrl: (_) {},
      ),
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: FontScheme.fontSubBody.copyWith(color: colorsTheme.textColorPrimary, height: 1.5),
    );
  }

  Widget _buildMediaPreview({
    required String path,
    required double sourceWidth,
    required double sourceHeight,
    required bool isVideo,
    required SemanticColorScheme colorsTheme,
  }) {
    double width = _previewMediaLongSide;
    double height = _previewMediaLongSide;
    if (sourceWidth > 0 && sourceHeight > 0) {
      if (sourceWidth >= sourceHeight) {
        height = math.max(_previewMediaShortSideMin, _previewMediaLongSide * sourceHeight / sourceWidth);
      } else {
        width = math.max(_previewMediaShortSideMin, _previewMediaLongSide * sourceWidth / sourceHeight);
      }
    }

    Widget placeholder(BuildContext context, Object error, StackTrace? stackTrace) => Container(
          color: colorsTheme.bgColorTopBar,
          alignment: Alignment.center,
          child: Icon(Icons.broken_image, color: colorsTheme.textColorSecondary),
        );

    final image = path.startsWith('http')
        ? Image.network(path, width: width, height: height, fit: BoxFit.cover, errorBuilder: placeholder)
        : Image.file(File(path), width: width, height: height, fit: BoxFit.cover, errorBuilder: placeholder);

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(MetricsScheme.chatBubbleRadius),
            child: SizedBox(width: width, height: height, child: image),
          ),
          if (isVideo) VideoMessageWidget.buildPlayIcon(colorsTheme, size: _previewPlayIconSize),
        ],
      ),
    );
  }

  Widget _buildFilePreview(FileMessagePayload payload, SemanticColorScheme colorsTheme) {
    final fileName = payload.fileName ?? '';
    final fileExt = FileMessageWidget.fileExtension(fileName);
    return Row(
      children: [
        Container(
          width: _previewFileIconSize,
          height: _previewFileIconSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: FileMessageWidget.fileTypeColor(colorsTheme, fileExt),
            borderRadius: BorderRadius.circular(MetricsScheme.chatBubbleRadius),
          ),
          child: Text(
            fileExt?.toUpperCase() ?? '?',
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: FontScheme.fontTabMedium.copyWith(color: colorsTheme.textColorButton),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              LayoutBuilder(
                builder: (context, constraints) => Text(
                  _middleEllipsis(
                    fileName,
                    FontScheme.fontSubBody,
                    constraints.maxWidth,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FontScheme.fontSubBody.copyWith(color: colorsTheme.textColorPrimary),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                FileMessageWidget.formatFileSize(payload.fileSize),
                style: FontScheme.fontTip.copyWith(color: colorsTheme.textColorSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Shortens [text] as "head…tail" so it fits [maxWidth] on one line,
  /// keeping the file extension visible.
  String _middleEllipsis(String text, TextStyle style, double maxWidth) {
    if (text.isEmpty || !maxWidth.isFinite) return text;
    final direction = Directionality.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    bool fits(String value) {
      final painter = TextPainter(
        text: TextSpan(text: value, style: style),
        maxLines: 1,
        textDirection: direction,
        textScaler: scaler,
      )..layout();
      return painter.width <= maxWidth;
    }

    if (fits(text)) return text;
    final chars = text.characters.toList();
    int low = 0;
    int high = chars.length;
    String best = '…';
    while (low <= high) {
      final keep = (low + high) ~/ 2;
      final head = chars.take((keep + 1) ~/ 2).join();
      final tail = chars.skip(chars.length - keep ~/ 2).join();
      final candidate = '$head…$tail';
      if (fits(candidate)) {
        best = candidate;
        low = keep + 1;
      } else {
        high = keep - 1;
      }
    }
    return best;
  }

  Widget _buildUserRow(GroupMember member, SemanticColorScheme colorsTheme) {
    final name = (member.nickname?.isNotEmpty ?? false) ? member.nickname! : member.userID;
    return SizedBox(
      height: MetricsScheme.contactItemH,
      child: Row(
        children: [
          SizedBox(width: MetricsScheme.screenPaddingH),
          Avatar.image(
            url: member.avatarURL,
            name: name,
            size: AvatarSize.m,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              height: MetricsScheme.contactItemH,
              alignment: AlignmentDirectional.centerStart,
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: colorsTheme.strokeColorSecondary, width: MetricsScheme.dividerThickness),
                ),
              ),
              child: Text(
                name,
                style: FontScheme.fontBody.copyWith(
                  color: colorsTheme.textColorPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadMoreButton({
    required bool isRead,
    required SemanticColorScheme colorsTheme,
  }) {
    return GestureDetector(
      onTap: () => _loadMoreMembers(isRead: isRead),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        color: colorsTheme.listColorDefault,
        child: Center(
          child: Text(
            _chatLocale.more,
            style: FontScheme.fontSummary.copyWith(
              color: colorsTheme.textColorLink,
            ),
          ),
        ),
      ),
    );
  }
}
