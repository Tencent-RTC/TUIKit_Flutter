/// UIKit metrics from the "Chat 国内版 UI 设计" spec (00-04), in logical pixels
/// on a 375 × 812 reference screen.
const MetricsScheme = SemanticMetricsScheme();

class SemanticMetricsScheme {
  /// Page horizontal padding.
  final double screenPaddingH;
  final double navBarH;
  final double tabBarH;
  final double convItemH;
  final double convAvatar;
  final double contactItemH;
  final double contactAvatar;
  final double settingCellH;
  /// Gap between grouped list sections.
  final double groupGap;
  final double searchBarH;
  final double searchBarRadius;
  final double avatarRadius;
  final double chatAvatar;
  final double chatAvatarSpacing;
  final double chatCellSpacing;
  final double chatBubbleRadius;
  final double chatBubbleTailW;
  final double chatBubblePaddingV;
  final double chatBubblePaddingH;
  final double chatBubbleMaxW;
  /// Inline emoji ([TUIEmoji_xxx]) inside text bubbles and the input field.
  /// Matches WeChat on-device proportions: the visible face is ~1.3x the CJK
  /// glyph (about 20pt under 17pt body text) with a ~22pt advance, so emoji
  /// sit almost edge to edge (9 per row in a 240pt bubble). The asset's
  /// transparent padding is cropped (see [InlineEmojiImage]), and 22pt stays
  /// inside the 24pt line so it never stretches the line.
  final double chatBubbleEmojiSize;
  final double inputBarMinH;
  final double inputFieldMinH;
  final double inputFieldRadius;
  final double inputIconSize;
  final double morePanelItemSize;
  final double morePanelItemRadius;
  final double buttonH;
  final double buttonW;
  final double buttonRadius;
  final double smallButtonH;
  final double smallButtonRadius;
  final double dialogW;
  final double dialogRadius;
  final double sheetRadius;
  final double badgeH;
  final double menuItemSize;
  /// Hairline divider; list dividers are inset to the text start.
  final double dividerThickness;

  const SemanticMetricsScheme({
    this.screenPaddingH = 16.0,
    this.navBarH = 44.0,
    this.tabBarH = 49.0,
    this.convItemH = 72.0,
    this.convAvatar = 48.0,
    this.contactItemH = 56.0,
    this.contactAvatar = 40.0,
    this.settingCellH = 56.0,
    this.groupGap = 8.0,
    this.searchBarH = 36.0,
    this.searchBarRadius = 6.0,
    this.avatarRadius = 4.0,
    this.chatAvatar = 40.0,
    this.chatAvatarSpacing = 10.0,
    this.chatCellSpacing = 16.0,
    this.chatBubbleRadius = 4.0,
    this.chatBubbleTailW = 6.0,
    this.chatBubblePaddingV = 9.0,
    this.chatBubblePaddingH = 12.0,
    this.chatBubbleMaxW = 240.0,
    this.chatBubbleEmojiSize = 22.0,
    this.inputBarMinH = 56.0,
    this.inputFieldMinH = 40.0,
    this.inputFieldRadius = 4.0,
    this.inputIconSize = 30.0,
    this.morePanelItemSize = 64.0,
    this.morePanelItemRadius = 12.0,
    this.buttonH = 48.0,
    this.buttonW = 184.0,
    this.buttonRadius = 8.0,
    this.smallButtonH = 30.0,
    this.smallButtonRadius = 4.0,
    this.dialogW = 300.0,
    this.dialogRadius = 12.0,
    this.sheetRadius = 12.0,
    this.badgeH = 18.0,
    this.menuItemSize = 64.0,
    this.dividerThickness = 0.5,
  });
}
