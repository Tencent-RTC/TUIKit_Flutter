import 'dart:math' as math;

/// A preset primary color offered by the theme color picker (WeChat palette, design 06-05).
/// Each preset carries hand-tuned own-message bubble colors; any other primary color derives
/// them with [OwnBubbleColorDeriver].
class ThemeColorPreset {
  const ThemeColorPreset({
    required this.nameKey,
    required this.primaryHex,
    required this.ownBubbleLightHex,
    required this.ownBubbleDarkHex,
  });

  final String nameKey;
  final String primaryHex;
  final String ownBubbleLightHex;
  final String ownBubbleDarkHex;
}

class ThemeColorPresets {
  ThemeColorPresets._();

  /// WeChat brand green. Choosing it means "not customized": the built-in WeChat scheme is used.
  static const String defaultPrimaryHex = '#07C160';

  static const List<ThemeColorPreset> all = [
    ThemeColorPreset(nameKey: 'red', primaryHex: '#FA5151', ownBubbleLightHex: '#FFC2BD', ownBubbleDarkHex: '#EE6964'),
    ThemeColorPreset(nameKey: 'orange', primaryHex: '#FA9D3B', ownBubbleLightHex: '#FFC896', ownBubbleDarkHex: '#E58A2E'),
    ThemeColorPreset(nameKey: 'yellow', primaryHex: '#FFC300', ownBubbleLightHex: '#FFDD6B', ownBubbleDarkHex: '#D6A71A'),
    ThemeColorPreset(nameKey: 'green', primaryHex: defaultPrimaryHex, ownBubbleLightHex: '#97EC68', ownBubbleDarkHex: '#2CB562'),
    ThemeColorPreset(nameKey: 'blue', primaryHex: '#2782D7', ownBubbleLightHex: '#B3D7FF', ownBubbleDarkHex: '#3D9BF5'),
    ThemeColorPreset(nameKey: 'purple', primaryHex: '#9270CA', ownBubbleLightHex: '#D9C8FF', ownBubbleDarkHex: '#AA7EEF'),
  ];

  static ThemeColorPreset? presetFor(String? primaryHex) {
    if (primaryHex == null) return null;
    final upper = primaryHex.trim().toUpperCase();
    for (final preset in all) {
      if (preset.primaryHex == upper) return preset;
    }
    return null;
  }

  /// Own-message bubble color for a custom primary color: the preset value, or a derived one.
  static String ownBubbleHex(String primaryHex, {required bool isLight}) {
    final preset = presetFor(primaryHex);
    if (preset != null) return isLight ? preset.ownBubbleLightHex : preset.ownBubbleDarkHex;
    return OwnBubbleColorDeriver.derive(primaryHex, isLight: isLight);
  }
}

/// Derives a WeChat-like own-message bubble from any primary color: keeps the lightness and
/// colorfulness of the WeChat bubble (#97EC68 / #2CB562) and takes the hue of the primary color,
/// in OKLCH. Yellows are softened (light) / lifted (dark) so they do not turn muddy, cyans are
/// softened, and low-chroma primaries give a proportionally neutral bubble.
/// Same algorithm and constants on every platform; keep them in sync.
class OwnBubbleColorDeriver {
  OwnBubbleColorDeriver._();

  static const double _lightLightness = 0.861;
  static const double _lightChroma = 0.186;
  static const double _darkLightness = 0.683;
  static const double _darkChroma = 0.166;

  static String derive(String primaryHex, {required bool isLight}) {
    final lch = _oklch(primaryHex);
    final chroma = lch[1];
    final hue = lch[2];
    final saturation = math.min(1.0, chroma / 0.12);
    final yellowWeight = math.max(0.0, 1 - _hueDistance(hue, 95) / 45);
    final cyanWeight = math.max(0.0, 1 - _hueDistance(hue, 195) / 30);
    double lightness;
    double targetChroma;
    if (isLight) {
      lightness = _lightLightness;
      targetChroma = math.min(
            _lightChroma * (1 - 0.35 * yellowWeight) * (1 - 0.45 * cyanWeight),
            0.9 * _maxChroma(lightness, hue),
          ) *
          saturation;
    } else {
      lightness = _darkLightness + 0.06 * yellowWeight;
      targetChroma = math.min(_darkChroma, 0.85 * _maxChroma(lightness, hue)) * saturation;
    }
    final rgb = _linearSrgb(lightness, targetChroma, hue);
    String hex(double v) => _encode(v).toRadixString(16).padLeft(2, '0').toUpperCase();
    return '#${hex(rgb[0])}${hex(rgb[1])}${hex(rgb[2])}';
  }

  static double _hueDistance(double a, double b) {
    final d = (a - b).abs() % 360;
    return math.min(d, 360 - d);
  }

  static double _cbrt(double v) => v < 0 ? -math.pow(-v, 1 / 3).toDouble() : math.pow(v, 1 / 3).toDouble();

  static List<double> _oklch(String hex) {
    final value = int.tryParse(hex.trim().replaceFirst('#', ''), radix: 16) ?? 0;
    final r = _decode(((value >> 16) & 0xFF).toDouble());
    final g = _decode(((value >> 8) & 0xFF).toDouble());
    final b = _decode((value & 0xFF).toDouble());
    final l = _cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
    final m = _cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
    final s = _cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
    final lightness = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s;
    final a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s;
    final bb = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s;
    var hue = math.atan2(bb, a) * 180 / math.pi;
    if (hue < 0) hue += 360;
    return [lightness, math.sqrt(a * a + bb * bb), hue];
  }

  static List<double> _linearSrgb(double lightness, double chroma, double hue) {
    final a = chroma * math.cos(hue * math.pi / 180);
    final b = chroma * math.sin(hue * math.pi / 180);
    final l = math.pow(lightness + 0.3963377774 * a + 0.2158037573 * b, 3).toDouble();
    final m = math.pow(lightness - 0.1055613458 * a - 0.0638541728 * b, 3).toDouble();
    final s = math.pow(lightness - 0.0894841775 * a - 1.2914855480 * b, 3).toDouble();
    return [
      4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
      -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
      -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s,
    ];
  }

  static double _maxChroma(double lightness, double hue) {
    var low = 0.0;
    var high = 0.4;
    for (var i = 0; i < 24; i++) {
      final mid = (low + high) / 2;
      final inGamut = _linearSrgb(lightness, mid, hue).every((c) => c >= -0.0001 && c <= 1.0001);
      if (inGamut) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return low;
  }

  static double _decode(double channel) {
    final c = channel / 255;
    return c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  static int _encode(double linear) {
    final c = linear.clamp(0.0, 1.0);
    final srgb = c <= 0.0031308 ? 12.92 * c : 1.055 * math.pow(c, 1 / 2.4) - 0.055;
    return (srgb * 255).round();
  }
}
