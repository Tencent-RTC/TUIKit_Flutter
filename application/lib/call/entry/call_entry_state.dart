import 'package:atomic_x_core/atomicxcore.dart';

class CallEntrySelection {
  static const maxCallees = 8;
  static final idSeparators = RegExp(r'[\s,，;；、]+');

  CallMediaType media = CallMediaType.video;
  CallEntryResolution resolution = CallEntryResolution.hd;
  bool captions = true;
}

enum CallEntryResolution {
  sd('callQualitySd', VideoQuality.quality540P),
  hd('callQualityHd', VideoQuality.quality720P),
  fhd('callQualityFhd', VideoQuality.quality1080P);

  const CallEntryResolution(this.label, this.quality);

  final String label;
  final VideoQuality quality;
}
