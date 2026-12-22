import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

@immutable
class SharePickerItem {
  const SharePickerItem({
    required this.id,
    required this.label,
    this.thumb,
    this.appId,
  });

  final String id;
  final String label;

  final ImageProvider? thumb;

  final String? appId;
}

@immutable
class SharePickerApp {
  const SharePickerApp({
    required this.id,
    required this.label,
    this.svg,
    this.image,
  });

  final String id;
  final String label;

  final String? svg;
  final ImageProvider? image;
}

@immutable
class SharePickerResult {
  const SharePickerResult({required this.item});

  final SharePickerItem item;
}
