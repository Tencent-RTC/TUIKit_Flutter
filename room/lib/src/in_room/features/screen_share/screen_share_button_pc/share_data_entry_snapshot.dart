import 'dart:typed_data';

enum ShareSourceTypeFlutter { screen, window }

class ShareDataEntrySnapshot {
  final String sourceId;
  final ShareSourceTypeFlutter type;
  final String sourceName;

  final Uint8List? thumbnailPng;

  final int width;
  final int height;
  final bool isMainScreen;

  const ShareDataEntrySnapshot({
    required this.sourceId,
    required this.type,
    required this.sourceName,
    required this.thumbnailPng,
    required this.width,
    required this.height,
    required this.isMainScreen,
  });
}
