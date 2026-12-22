import 'dart:io';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

class ImageMessage extends StatelessWidget {
  const ImageMessage({super.key, required this.payload});

  final ImageMessagePayload payload;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final localPath = [
      payload.thumbImagePath,
      payload.largeImagePath,
      payload.originalImagePath,
    ].whereType<String>().where((value) => value.isNotEmpty).firstOrNull;
    final remoteURL = [
      payload.thumbImageURL,
      payload.largeImageURL,
      payload.originalImageURL,
    ].whereType<String>().where((value) => value.isNotEmpty).firstOrNull;
    final fallback = SizedBox(
      width: 120,
      height: 90,
      child: Center(child: _imageIcon(tokens)),
    );

    return MouseRegion(
      cursor: tokens.supportsHover
          ? SystemMouseCursors.click
          : MouseCursor.defer,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _openImagePreview(context, payload),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(tokens.skin.controlRadius),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 190, maxHeight: 150),
            child: localPath != null
                ? Image.file(
                    File(localPath),
                    fit: BoxFit.cover,
                    semanticLabel: l10n.roomChatImageAlt,
                    errorBuilder: (_, _, _) => fallback,
                  )
                : _safeImageUri(remoteURL) != null
                ? Image.network(
                    remoteURL!,
                    fit: BoxFit.cover,
                    semanticLabel: l10n.roomChatImageAlt,
                    errorBuilder: (_, _, _) => fallback,
                  )
                : fallback,
          ),
        ),
      ),
    );
  }
}

_ChatImageSource? _previewSource(ImageMessagePayload payload) {
  final candidates = <(String?, bool)>[
    (payload.originalImagePath, true),
    (payload.originalImageURL, false),
    (payload.largeImagePath, true),
    (payload.largeImageURL, false),
    (payload.thumbImagePath, true),
    (payload.thumbImageURL, false),
  ];
  for (final (value, isFile) in candidates) {
    if (value == null || value.isEmpty) continue;
    if (isFile) return _ChatImageSource.file(value);
    if (_safeImageUri(value) != null) return _ChatImageSource.network(value);
  }
  return null;
}

void _openImagePreview(BuildContext context, ImageMessagePayload payload) {
  final source = _previewSource(payload);
  final l10n = AppLocalizations.of(context);
  if (source == null) {
    RoomKitToast.show(
      context,
      message: l10n.roomChatMediaUnavailable,
      type: RoomKitToastType.error,
    );
    return;
  }
  RoomKitDialog.show<void>(
    context,
    title: l10n.roomChatImagePreview,
    width: 720,
    confirmText: '',
    cancelText: '',
    body: _ImagePreview(source: source),
  );
}

class _ChatImageSource {
  const _ChatImageSource.file(this.value) : isFile = true;

  const _ChatImageSource.network(this.value) : isFile = false;

  final String value;
  final bool isFile;
}

class _ImagePreview extends StatelessWidget {
  const _ImagePreview({required this.source});

  final _ChatImageSource source;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final viewport = MediaQuery.sizeOf(context).height;
    var height = viewport * 0.7;
    if (height > 560) height = 560;
    final fitted = viewport - 132;
    if (fitted > 0 && height > fitted) height = fitted;

    return ClipRRect(
      borderRadius: BorderRadius.circular(tokens.radii.control),
      child: ColoredBox(
        color: tokens.colors.backgroundSurfaceSecondary,
        child: SizedBox(
          width: double.infinity,
          height: height,
          child: InteractiveViewer(
            minScale: 1,
            maxScale: 5,
            trackpadScrollCausesScale: true,
            child: Image(
              image: source.isFile
                  ? FileImage(File(source.value))
                  : NetworkImage(source.value),
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) => Center(child: _imageIcon(tokens)),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _imageIcon(RoomKitTokens tokens) {
  return RoomKitIcon(
    name: RoomKitIconName.image,
    size: 28,
    color: tokens.colors.foregroundTertiary,
  );
}

Uri? _safeImageUri(String? value) {
  final uri = Uri.tryParse(value ?? '');
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.host == 'localhost' ||
      uri.host.endsWith('.local') ||
      InternetAddress.tryParse(uri.host) != null) {
    return null;
  }
  return uri;
}
