import 'dart:async';
import 'dart:ui' as ui;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/painting.dart';

import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

import 'share_picker_models.dart';

typedef SharePickerData = ({
  List<SharePickerItem> sources,
  List<SharePickerApp> apps,
  List<SharePickerItem> windows,
});

abstract final class SharePickerSource {
  static const _thumbSize = Size(480, 270);
  static const _iconSize = Size(64, 64);

  static Future<SharePickerData> load(AppLocalizations l10n) async {
    final list = await ScreenShareStore.shared.getShareSources(
      thumbnailSize: _thumbSize,
      iconSize: _iconSize,
    );
    final sources = <SharePickerItem>[];
    final apps = <String, SharePickerApp>{};
    final windows = <SharePickerItem>[];
    for (final item in list) {
      if (item.sourceId.isEmpty || item.isMinimizeWindow) {
        continue;
      }
      if (item.type == ShareSourceType.screen) {
        sources.add(
          SharePickerItem(
            id: 'screen-${item.sourceId}',
            label: _screenLabel(l10n, sources.length),
            thumb: item.thumbnail,
          ),
        );
        continue;
      }
      final icon = item.icon;
      final appId = await _appId(icon);
      if (appId != null && icon != null) {
        apps.putIfAbsent(
          appId,
          () => SharePickerApp(id: appId, label: item.sourceName, image: icon),
        );
      }
      windows.add(
        SharePickerItem(
          id: 'window-${item.sourceId}',
          label: item.sourceName,
          thumb: item.thumbnail,
          appId: appId,
        ),
      );
    }
    return (sources: sources, apps: apps.values.toList(), windows: windows);
  }

  static String _screenLabel(AppLocalizations l10n, int index) {
    return switch (index) {
      0 => l10n.screenShareScreen1,
      1 => l10n.screenShareScreen2,
      _ => '${l10n.screenShareScreen}${index + 1}',
    };
  }

  static Future<String?> _appId(ImageProvider? icon) async {
    final image = await _imageOf(icon);
    if (image == null) {
      return null;
    }
    final bytes = await image.toByteData();
    if (bytes == null) {
      return null;
    }
    return md5.convert(bytes.buffer.asUint8List()).toString();
  }

  static Future<ui.Image?> _imageOf(ImageProvider? icon) {
    if (icon == null) {
      return Future<ui.Image?>.value();
    }
    final done = Completer<ui.Image?>();
    final stream = icon.resolve(const ImageConfiguration());
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        stream.removeListener(listener);
        if (!done.isCompleted) {
          done.complete(info.image);
        }
      },
      onError: (_, _) {
        stream.removeListener(listener);
        if (!done.isCompleted) {
          done.complete(null);
        }
      },
    );
    stream.addListener(listener);
    return done.future;
  }
}
