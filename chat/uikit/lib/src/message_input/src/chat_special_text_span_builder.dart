import 'package:tencent_chat_uikit/src/base_component/base_component.dart';
import 'package:tencent_chat_uikit/src/common/utils/uikit_util.dart';
import 'package:tencent_chat_uikit/src/emoji_picker/emoji_picker_data.dart';
import 'package:tencent_chat_uikit/src/third_party/extended_text/extended_text.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

class ChatSpecialTextSpanBuilder extends SpecialTextSpanBuilder {
  final ValueChanged<String> onTapUrl;
  SemanticColorScheme colorScheme;

  ChatSpecialTextSpanBuilder({
    this.showAtBackground = false,
    required this.onTapUrl,
    required this.colorScheme,
    this.emojiSize = 22,
  });

  final bool showAtBackground;

  final double emojiSize;

  @override
  SpecialText? createSpecialText(String flag,
      {TextStyle? textStyle, SpecialTextGestureTapCallback? onTap, int? index}) {
    if (flag == '') {
      return null;
    }

    ///index is end index of start flag, so text start index should be index-(flag.length-1)
    if (isStart(flag, HttpText.flag)) {
      return HttpText(
          colorScheme: colorScheme, textStyle, onTap, onTapUrl: onTapUrl, start: index! - (HttpText.flag.length - 1));
    } else if (isStart(flag, EmojiText.flag)) {
      return EmojiText(
        colorScheme: colorScheme,
        textStyle,
        start: index! - (EmojiText.flag.length - 1),
        size: emojiSize,
      );
    }
    return null;
  }
}

class EmojiText extends SpecialText {
  static const String flag = '[TUIEmoji_';
  final int? start;
  final double size;
  SemanticColorScheme colorScheme;

  EmojiText(
    TextStyle? textStyle, {
    this.start,
    required this.colorScheme,
    this.size = 22,
  }) : super(EmojiText.flag, ']', textStyle);

  @override
  InlineSpan finishText() {
    final String key = toString();
    String res = "";
    if (emojiPickerDataDefault.containsValue(key)) {
      emojiPickerDataDefault.forEach((emojiAssets, value) {
        if (value == key) {
          res = emojiAssets;
        }
      });
    }
    // Unknown code: keep it as plain text rather than an empty image.
    if (res.isEmpty) {
      return TextSpan(text: key, style: textStyle);
    }

    return ExtendedWidgetSpan(
      child: InlineEmojiImage(asset: res, size: size),
      actualText: key,
      start: start!,
      alignment: PlaceholderAlignment.middle,
      deleteAll: true,
    );
  }
}

/// Inline emoji image with the asset's transparent padding and soft glow edge
/// cropped, so the visible face fills the slot and neighbouring emoji sit
/// almost edge to edge (WeChat on-device: face ≈ 1.3x CJK glyph, advance ≈ 1.4x).
class InlineEmojiImage extends StatelessWidget {
  const InlineEmojiImage({super.key, required this.asset, required this.size});

  final String asset;
  final double size;

  /// Shared emoji assets have ~5% fully transparent margin plus ~7% soft glow.
  static const double _defaultTrimRatio = 0.12;

  /// Crop window [x, y, width, height] as fractions of the asset.
  static const List<double> _defaultCrop = [
    _defaultTrimRatio,
    _defaultTrimRatio,
    1 - 2 * _defaultTrimRatio,
    1 - 2 * _defaultTrimRatio,
  ];

  /// Assets whose decorations (sweat drops, "Zz", sparks) reach the edge: the
  /// window keeps the same size and is only shifted to include the artwork, so
  /// these faces are not drawn smaller than the others. Shared with iOS /
  /// Android / Harmony.
  static const Map<String, List<double>> _cropOverrides = {
    'emoji_11': [0.175, 0.087, 0.7625, 0.7578],
    'emoji_17': [0.1375, 0.1056, 0.7625, 0.7578],
    'emoji_32': [0.1111, 0.1111, 0.7639, 0.7639],
    'emoji_39': [0.1181, 0.1184, 0.7639, 0.7237],
    'emoji_41': [0.1842, 0.0519, 0.7632, 0.7532],
    'emoji_43': [0.12, 0.1, 0.76, 0.7125],
    'emoji_44': [0.125, 0.0921, 0.7639, 0.7237],
    'emoji_53': [0.1974, 0.0563, 0.7632, 0.725],
    'emoji_60': [0.1754, 0.0886, 0.7135, 0.7722],
  };

  static List<double> cropFor(String asset) {
    final name = asset.split('/').last.split('.').first;
    return _cropOverrides[name] ?? _defaultCrop;
  }

  @override
  Widget build(BuildContext context) {
    final crop = cropFor(asset);
    final imageWidth = size / crop[2];
    final imageHeight = size / crop[3];
    return SizedBox(
      width: size,
      height: size,
      child: ClipRect(
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              left: -crop[0] * imageWidth,
              top: -crop[1] * imageHeight,
              width: imageWidth,
              height: imageHeight,
              child: Image.asset(
                asset,
                package: 'tencent_chat_uikit',
                width: imageWidth,
                height: imageHeight,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HttpText extends SpecialText {
  static const String flag = '!@TURL#*&\$';
  final int? start;
  SemanticColorScheme colorScheme;

  HttpText(TextStyle? textStyle, SpecialTextGestureTapCallback? onTap,
      {required this.colorScheme, required this.onTapUrl, this.start})
      : super(flag, flag, textStyle, onTap: onTap);
  final ValueChanged<String> onTapUrl;

  @override
  InlineSpan finishText() {
    final String text = getContent();
    final isValidUrl = UIKitUtil.urlReg.hasMatch(text);
    return isValidUrl
        ? SpecialTextSpan(
            text: text,
            actualText: toString(),
            start: start!,

            ///caret can move into special text
            deleteAll: true,
            style: TextStyle(color: colorScheme.textColorLink),
            recognizer: TapGestureRecognizer()
              ..onTap = () {
                onTapUrl(text);
              },
          )
        : TextSpan(text: toString(), style: textStyle);
  }
}

String getMarkDownStringData({
  String? text,
}) {
  String formattedText = _addSpaceAfterLeftBracket(_addSpaceBeforeHttp(_replaceSingleNewlineWithTwo(text ?? "")));
  RegExp emojiExp = RegExp(r"\[TUIEmoji_(\w{2,})\]");
  formattedText = formattedText.replaceAllMapped(emojiExp, (match) {
    String emojiName = match.group(0) ?? "";
    if (emojiName.isNotEmpty) {
      if (emojiPickerDataDefault.containsValue(emojiName)) {
        emojiPickerDataDefault.forEach((emojiAssets, value) {
          if (value == emojiName) {
            emojiName = '![$value](resource:$emojiAssets#30x30)';
          }
        });
      }
    }

    return emojiName;
  });

  return formattedText;
}

String _addSpaceAfterLeftBracket(String inputText) {
  return inputText.splitMapJoin(
    RegExp(r'<\w+[^<>]*>'),
    onMatch: (match) {
      return match.group(0)!.replaceFirst('<', '< ');
    },
    onNonMatch: (text) => text,
  );
}

String _replaceSingleNewlineWithTwo(String inputText) {
  return inputText.split('\n').join('\n\n');
}

String _addSpaceBeforeHttp(String inputText) {
  return inputText.splitMapJoin(
    RegExp(r'http'),
    onMatch: (match) {
      return ' http';
    },
    onNonMatch: (text) => text,
  );
}