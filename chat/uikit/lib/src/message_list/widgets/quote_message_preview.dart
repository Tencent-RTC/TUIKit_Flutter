import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:tencent_chat_uikit/src/message_input/src/chat_special_text_span_builder.dart';
import 'package:tencent_chat_uikit/src/third_party/extended_text/extended_text.dart';
import '../../common/language/gen/chat_localizations.dart';
import '../utils/message_utils.dart';

OverlayEntry? _quotedUnreachableToastEntry;
Timer? _quotedUnreachableToastTimer;

void _hideQuotedOriginalUnreachableToast() {
  _quotedUnreachableToastTimer?.cancel();
  _quotedUnreachableToastTimer = null;

  final entry = _quotedUnreachableToastEntry;
  if (entry != null) {
    try {
      entry.remove();
    } catch (_) {}
    _quotedUnreachableToastEntry = null;
  }
}

void showQuotedOriginalUnreachableToast(
  BuildContext context, {
  Duration duration = const Duration(seconds: 2),
  bool useRootOverlay = false,
}) {
  Toast.hide();
  _hideQuotedOriginalUnreachableToast();

  final message = ChatLocalizations.of(context).quotedOriginalMessageUnreachable;
  final entry = OverlayEntry(
    builder: (overlayContext) => _QuotedOriginalUnreachableToast(
      message: message,
      onDismiss: _hideQuotedOriginalUnreachableToast,
    ),
  );
  _quotedUnreachableToastEntry = entry;

  try {
    final overlay = Overlay.of(context, rootOverlay: useRootOverlay);
    overlay.insert(entry);
    _quotedUnreachableToastTimer = Timer(duration, _hideQuotedOriginalUnreachableToast);
  } catch (e) {
    debugPrint('QuoteMessagePreview: Failed to show toast - $e');
    _quotedUnreachableToastEntry = null;
  }
}

class _QuotedOriginalUnreachableToast extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;

  const _QuotedOriginalUnreachableToast({
    required this.message,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final colorsTheme = BaseThemeProvider.colorsOf(context);

    return Positioned.fill(
      child: IgnorePointer(
        ignoring: true,
        child: Container(
          color: Colors.transparent,
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: SpacingScheme.normalSpacing),
          child: IgnorePointer(
            ignoring: false,
            child: GestureDetector(
              onTap: onDismiss,
              child: Container(
                constraints: const BoxConstraints(minHeight: 40, maxWidth: 340),
                padding: EdgeInsets.symmetric(
                  horizontal: SpacingScheme.bubbleSpacing,
                  vertical: SpacingScheme.smallSpacing,
                ),
                decoration: BoxDecoration(
                  color: colorsTheme.toastColorDefault,
                  borderRadius: BorderRadius.circular(RadiusScheme.alertRadius),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SvgPicture.asset(
                      ToastTypeHelper.getIconName(ToastType.info),
                      width: 18,
                      height: 18,
                      package: 'tencent_chat_uikit',
                      colorFilter: const ColorFilter.mode(
                        BaseColors.themeLight6,
                        BlendMode.srcIn,
                      ),
                    ),
                    SizedBox(width: SpacingScheme.iconTextSpacing),
                    Flexible(
                      child: Text(
                        message,
                        style: FontScheme.fontActionRegular.copyWith(
                          color: colorsTheme.textColorButton,
                          decoration: TextDecoration.none,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class QuoteMessagePreview extends StatelessWidget {
  final MessageQuoteInfo quoteInfo;
  final VoidCallback? onTap;
  final double maxWidth;

  const QuoteMessagePreview({
    super.key,
    required this.quoteInfo,
    this.onTap,
    this.maxWidth = 200,
  });

  @override
  Widget build(BuildContext context) {
    final colors = BaseThemeProvider.colorsOf(context);
    final locale = ChatLocalizations.of(context);

    return GestureDetector(
      onTap: () => _handleTap(context),
      child: Container(
        constraints: BoxConstraints(maxWidth: maxWidth),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: colors.bgColorTagMask,
          borderRadius: BorderRadius.circular(MetricsScheme.chatBubbleRadius),
        ),
        child: _buildContent(colors, locale),
      ),
    );
  }

  Widget _buildContent(SemanticColorScheme colors, ChatLocalizations locale) {
    // Display priority — aligned with Android MessageQuoteDisplayPolicy.resolve:
    //
    //   1. `status == revoked`
    //        → sender name (if present) + `locale.quotedMessageRevoked` (italic).
    //          `ChatUtil.getMessagePayload` returns null for revoked
    //          messages by global convention, so this must come BEFORE
    //          any payload-null check.
    //
    //   2. `status == deleted` AND `payload == null`
    //        → sender name (if present) + `locale.quotedMessageNotFound` (italic).
    //          This is the "unreachable" branch the engine routes to when
    //          both local DB and cloud history can't find the quoted message.
    //
    //   3. `payload == null` AND status is neither revoked nor deleted
    //        → partial loading placeholder ('...', non-italic). Engine is still
    //          asynchronously filling quoteInfo.
    //
    //   4. `status == deleted` AND `payload != null`
    //        → sender name (if present) + `locale.quotedMessageDeleted` (italic).
    //          The quoted original message was deleted while its payload was
    //          already resolved.
    //
    //   5. Otherwise → render full original content normally.
    if (quoteInfo.status == MessageStatus.revoked) {
      return _buildStatusContent(colors, locale, locale.quotedMessageRevoked);
    }
    if (quoteInfo.status == MessageStatus.deleted && quoteInfo.messagePayload == null) {
      return _buildStatusContent(colors, locale, locale.quotedMessageNotFound);
    }
    if (quoteInfo.messagePayload == null) {
      return _buildPartialContent(colors, locale);
    }
    if (quoteInfo.status == MessageStatus.deleted) {
      return _buildStatusContent(colors, locale, locale.quotedMessageDeleted);
    }
    return _buildFullContent(colors, locale);
  }

  /// Tap handler: gate the upstream `onTap` (navigate-to-original) when
  /// the original message is no longer reachable, and surface a toast
  /// instead.
  ///
  /// Reachability rules:
  ///   - `revoked` → unreachable (server still has the message but it's
  ///     hidden from history navigation by product design)
  ///   - `deleted` → unreachable (either truly deleted by the user, or
  ///     repurposed by the engine to mean "cloud lookup gave up" —
  ///     either way it can't be located in the list)
  ///   - any other state (including partial-loading) → defer to caller
  void _handleTap(BuildContext context) {
    final unreachable = quoteInfo.status == MessageStatus.revoked ||
        quoteInfo.status == MessageStatus.deleted;
    if (unreachable) {
      showQuotedOriginalUnreachableToast(context);
      return;
    }
    onTap?.call();
  }

  Widget _buildPartialContent(SemanticColorScheme colors, ChatLocalizations locale) {
    return _buildStatusContent(colors, locale, '...', isStatusText: false);
  }

  Widget _buildStatusContent(
    SemanticColorScheme colors,
    ChatLocalizations locale,
    String statusText, {
    bool isStatusText = true,
  }) {
    final senderName = _getSenderName();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (senderName.isNotEmpty) ...[
          Text(
            locale.quotedMessageSender(senderName),
            style: FontScheme.fontTip.copyWith(
              color: colors.textColorSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
        ],
        Text(
          statusText,
          style: FontScheme.fontTip.copyWith(
            color: colors.textColorSecondary,
            fontStyle: isStatusText ? FontStyle.italic : FontStyle.normal,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildFullContent(SemanticColorScheme colors, ChatLocalizations locale) {
    final senderName = _getSenderName();
    final payload = quoteInfo.messagePayload!;
    final thumbnail = _getThumbnailUrl(payload);

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (senderName.isNotEmpty)
                Text(
                  locale.quotedMessageSender(senderName),
                  style: FontScheme.fontTip.copyWith(
                    color: colors.textColorSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              // When a thumbnail is being rendered alongside (image /
              // video payloads), skip the redundant "[图片]" / "[视频]"
              // text label — the thumbnail itself IS the content
              // summary, and showing both is visual noise.
              if (thumbnail == null) ...[
                if (senderName.isNotEmpty) const SizedBox(height: 2),
                _buildContentWidget(payload, colors, locale),
              ],
            ],
          ),
        ),
        if (thumbnail != null) ...[
          const SizedBox(width: 8),
          _buildThumbnail(colors, thumbnail),
        ],
      ],
    );
  }

  Widget _buildContentWidget(MessagePayload payload, SemanticColorScheme colors, ChatLocalizations locale) {
    final textStyle = FontScheme.fontTip.copyWith(
      color: colors.textColorSecondary,
    );

    switch (payload) {
      case AudioMessagePayload p:
        return Text(
          MessageUtil.quoteAudioText(p, locale),
          style: textStyle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
      case FileMessagePayload p:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.insert_drive_file, size: 14, color: colors.textColorSecondary),
            const SizedBox(width: 2),
            Flexible(
              child: Text(
                p.fileName ?? locale.messageTypeFile,
                style: textStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        );
      default:
        // Use ExtendedText so [TUIEmoji_*] tokens render as inline emoji
        // images instead of being shown literally. This matches the bubble
        // rendering and the merged-message preview.
        return ExtendedText(
          _getContentSummary(payload, locale),
          specialTextSpanBuilder: ChatSpecialTextSpanBuilder(
            colorScheme: colors,
            onTapUrl: (_) {},
          ),
          style: textStyle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        );
    }
  }

  String _getSenderName() {
    final sender = quoteInfo.sender;
    for (final candidate in [sender.friendRemark, sender.nameCard, sender.nickname]) {
      final name = candidate?.trim();
      if (name != null && name.isNotEmpty) return name;
    }
    return sender.userID;
  }

  String _getContentSummary(MessagePayload payload, ChatLocalizations locale) {
    switch (payload) {
      case TextMessagePayload p:
        return p.text;
      case ImageMessagePayload _:
        return locale.messageTypeImage;
      case VideoMessagePayload _:
        return locale.messageTypeVideo;
      case AudioMessagePayload p:
        return MessageUtil.quoteAudioText(p, locale);
      case FileMessagePayload p:
        return p.fileName ?? locale.messageTypeFile;
      case FaceMessagePayload _:
        return locale.messageTypeSticker;
      case CustomMessagePayload p:
        return p.description ?? locale.messageTypeCustom;
      case MergedMessagePayload p:
        return p.title.isNotEmpty ? p.title : locale.messageTypeMerged;
      default:
        return locale.messageTypeUnknown;
    }
  }

  _ThumbnailInfo? _getThumbnailUrl(MessagePayload payload) {
    if (payload is ImageMessagePayload) {
      final url = payload.thumbImageURL ?? payload.originalImageURL;
      if (url != null && url.isNotEmpty) {
        return _ThumbnailInfo(url: url, isVideo: false);
      }
    } else if (payload is VideoMessagePayload) {
      final url = payload.videoSnapshotURL;
      if (url != null && url.isNotEmpty) {
        return _ThumbnailInfo(url: url, isVideo: true);
      }
    }
    return null;
  }

  Widget _buildThumbnail(SemanticColorScheme colors, _ThumbnailInfo info) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        width: 36,
        height: 36,
        child: Stack(
          children: [
            CachedNetworkImage(
              imageUrl: info.url,
              width: 36,
              height: 36,
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) => Container(
                color: colors.bgColorBubbleReciprocal,
                child: Icon(
                  info.isVideo ? Icons.videocam : Icons.image,
                  size: 18,
                  color: colors.textColorSecondary,
                ),
              ),
            ),
            if (info.isVideo)
              Positioned.fill(
                child: Center(
                  child: Icon(
                    Icons.play_circle_fill,
                    size: 18,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ThumbnailInfo {
  final String url;
  final bool isVideo;

  const _ThumbnailInfo({required this.url, required this.isVideo});
}