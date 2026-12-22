import 'dart:ui';

/// Semantic color tokens. Defaults are the WeChat light values from the
/// "Chat 国内版 UI 设计" token table (00-03); [DarkSemanticScheme] holds the
/// matching dark values.
class SemanticColorScheme {
  // text & icon
  final Color textColorPrimary;
  final Color textColorSecondary;
  final Color textColorTertiary;
  final Color textColorDisable;
  final Color textColorButton;
  final Color textColorButtonDisabled;
  final Color textColorLink;
  final Color textColorLinkHover;
  final Color textColorLinkActive;
  final Color textColorLinkDisabled;
  final Color textColorAntiPrimary;
  final Color textColorAntiSecondary;
  final Color textColorWarning;
  final Color textColorSuccess;
  final Color textColorError;
  final Color textColorSummary;
  final Color textColorFloating;

  // background
  final Color bgColorTopBar;
  final Color bgColorOperate;
  final Color bgColorDialog;
  final Color bgColorDialogModule;
  final Color bgColorEntryCard;
  final Color bgColorFunction;
  final Color bgColorBottomBar;
  final Color bgColorInput;
  final Color bgColorBubbleReciprocal;
  final Color bgColorBubbleOwn;
  final Color bgColorDefault;
  final Color bgColorTagMask;
  final Color bgColorElementMask;
  final Color bgColorMask;
  final Color bgColorMaskDisappeared;
  final Color bgColorMaskBegin;
  final Color bgColorAvatar;
  final Color bgColorEmojiPanel;

  // border
  final Color strokeColorPrimary;
  final Color strokeColorSecondary;
  final Color strokeColorModule;

  // shadow
  final Color shadowColor;

  // status
  final Color listColorDefault;
  final Color listColorHover;
  final Color listColorFocused;

  // button
  final Color buttonColorPrimaryDefault;
  final Color buttonColorPrimaryHover;
  final Color buttonColorPrimaryActive;
  final Color buttonColorPrimaryDisabled;
  final Color buttonColorSecondaryDefault;
  final Color buttonColorSecondaryHover;
  final Color buttonColorSecondaryActive;
  final Color buttonColorSecondaryDisabled;
  final Color buttonColorAccept;
  final Color buttonColorHangupDefault;
  final Color buttonColorHangupDisabled;
  final Color buttonColorHangupHover;
  final Color buttonColorHangupActive;
  final Color buttonColorOn;
  final Color buttonColorOff;

  // dropdown
  final Color dropdownColorDefault;
  final Color dropdownColorHover;
  final Color dropdownColorActive;

  // scrollbar
  final Color scrollbarColorDefault;
  final Color scrollbarColorHover;

  // floating
  final Color floatingColorDefault;
  final Color floatingColorOperate;

  // checkbox
  final Color checkboxColorSelected;

  // toast
  final Color toastColorWarning;
  final Color toastColorSuccess;
  final Color toastColorError;
  final Color toastColorDefault;

  // tag
  final Color tagColorLevel1;
  final Color tagColorLevel2;
  final Color tagColorLevel3;
  final Color tagColorLevel4;

  // switch
  final Color switchColorOff;
  final Color switchColorOn;
  final Color switchColorButton;

  // slider
  final Color sliderColorFilled;
  final Color sliderColorEmpty;
  final Color sliderColorButton;

  // tab
  final Color tabColorSelected;
  final Color tabColorUnselected;
  final Color tabColorOption;

  // clear
  final Color clearColor;

  const SemanticColorScheme({
    // text & icon
    this.textColorPrimary = const Color(0xFF191919),
    this.textColorSecondary = const Color(0xFF707070),
    this.textColorTertiary = const Color(0xFFB2B2B2),
    this.textColorDisable = const Color(0xFFBEBEBE),
    this.textColorButton = const Color(0xFFFFFFFF),
    this.textColorButtonDisabled = const Color(0xE6FFFFFF),
    this.textColorLink = const Color(0xFF576B95),
    this.textColorLinkHover = const Color(0xFF6B7FA8),
    this.textColorLinkActive = const Color(0xFF46597F),
    this.textColorLinkDisabled = const Color(0xFFB5BDD0),
    this.textColorAntiPrimary = const Color(0xFF191919),
    this.textColorAntiSecondary = const Color(0x8C000000),
    this.textColorWarning = const Color(0xFFFA9D3B),
    this.textColorSuccess = const Color(0xFF06AD56),
    this.textColorError = const Color(0xFFFA5151),
    this.textColorSummary = const Color(0xFFA3A3A3),
    this.textColorFloating = const Color(0xFFFFFFFF),
    // background
    this.bgColorTopBar = const Color(0xFFEDEDED),
    this.bgColorOperate = const Color(0xFFFFFFFF),
    this.bgColorDialog = const Color(0xFFFFFFFF),
    this.bgColorDialogModule = const Color(0xFFF7F7F7),
    this.bgColorEntryCard = const Color(0xFFF7F7F7),
    this.bgColorFunction = const Color(0xFFFFFFFF),
    this.bgColorBottomBar = const Color(0xFFF6F6F6),
    this.bgColorInput = const Color(0xFFFFFFFF),
    this.bgColorBubbleReciprocal = const Color(0xFFFFFFFF),
    this.bgColorBubbleOwn = const Color(0xFF97EC68),
    this.bgColorDefault = const Color(0xFFEDEDED),
    this.bgColorTagMask = const Color(0x0D000000),
    this.bgColorElementMask = const Color(0x66000000),
    this.bgColorMask = const Color(0x80000000),
    this.bgColorMaskDisappeared = const Color(0x00FFFFFF),
    this.bgColorMaskBegin = const Color(0xFFFFFFFF),
    this.bgColorAvatar = const Color(0xFFDDDEE0),
    this.bgColorEmojiPanel = const Color(0xFFECECEC),
    // border
    this.strokeColorPrimary = const Color(0x1A000000),
    this.strokeColorSecondary = const Color(0x14000000),
    this.strokeColorModule = const Color(0x1F000000),
    // shadow
    this.shadowColor = const Color(0x1F000000),
    // status
    this.listColorDefault = const Color(0xFFFFFFFF),
    this.listColorHover = const Color(0xFFE6E6E6),
    this.listColorFocused = const Color(0xFFEFEFEF),
    // button
    this.buttonColorPrimaryDefault = const Color(0xFF07C160),
    this.buttonColorPrimaryHover = const Color(0xFF06AE56),
    this.buttonColorPrimaryActive = const Color(0xFF059B4C),
    this.buttonColorPrimaryDisabled = const Color(0xFF9DE0BB),
    this.buttonColorSecondaryDefault = const Color(0xFFF2F2F2),
    this.buttonColorSecondaryHover = const Color(0xFFEAEAEA),
    this.buttonColorSecondaryActive = const Color(0xFFE0E0E0),
    this.buttonColorSecondaryDisabled = const Color(0xFFF7F7F7),
    this.buttonColorAccept = const Color(0xFF07C160),
    this.buttonColorHangupDefault = const Color(0xFFFA5151),
    this.buttonColorHangupDisabled = const Color(0xFFFDB9B9),
    this.buttonColorHangupHover = const Color(0xFFF43E3E),
    this.buttonColorHangupActive = const Color(0xFFE03535),
    this.buttonColorOn = const Color(0xFFFFFFFF),
    this.buttonColorOff = const Color(0x66000000),
    // dropdown
    this.dropdownColorDefault = const Color(0xFFFFFFFF),
    this.dropdownColorHover = const Color(0xFFF2F2F2),
    this.dropdownColorActive = const Color(0xFFE6E6E6),
    // scrollbar
    this.scrollbarColorDefault = const Color(0x1F000000),
    this.scrollbarColorHover = const Color(0x40000000),
    // floating
    this.floatingColorDefault = const Color(0xFF4C4C4C),
    this.floatingColorOperate = const Color(0xFF5E5E5E),
    // checkbox
    this.checkboxColorSelected = const Color(0xFF07C160),
    // toast
    this.toastColorWarning = const Color(0xFFFA9D3B),
    this.toastColorSuccess = const Color(0xFF07C160),
    this.toastColorError = const Color(0xFFFA5151),
    this.toastColorDefault = const Color(0xB3111111),
    // tag
    this.tagColorLevel1 = const Color(0xFF2782D7),
    this.tagColorLevel2 = const Color(0xFFFA9D3B),
    this.tagColorLevel3 = const Color(0xFF9270CA),
    this.tagColorLevel4 = const Color(0xFF576B95),
    // switch
    this.switchColorOff = const Color(0xFFC5C5C7),
    this.switchColorOn = const Color(0xFF07C160),
    this.switchColorButton = const Color(0xFFFFFFFF),
    // slider
    this.sliderColorFilled = const Color(0xFF07C160),
    this.sliderColorEmpty = const Color(0xFFE5E5E5),
    this.sliderColorButton = const Color(0xFFFFFFFF),
    // tab
    this.tabColorSelected = const Color(0xFF07C160),
    this.tabColorUnselected = const Color(0xFF191919),
    this.tabColorOption = const Color(0xFFF7F7F7),
    this.clearColor = const Color(0x00FFFFFF),
  });
}

/// WeChat light scheme; the default light appearance of Chat UIKit.
const WechatLightSemanticScheme = SemanticColorScheme();

/// WeChat dark scheme; the default dark appearance of Chat UIKit.
const WechatDarkSemanticScheme = SemanticColorScheme(
  // text & icon
  textColorPrimary: Color(0xFFD5D5D5),
  textColorSecondary: Color(0xFF8F8F8F),
  textColorTertiary: Color(0xFF5F5F5F),
  textColorDisable: Color(0xFF393939),
  textColorButtonDisabled: Color(0x66FFFFFF),
  textColorLink: Color(0xFF7D90A9),
  textColorLinkHover: Color(0xFF93A4BA),
  textColorLinkActive: Color(0xFF6A7D96),
  textColorLinkDisabled: Color(0xFF3F4855),
  textColorAntiPrimary: Color(0xE6000000),
  textColorWarning: Color(0xFFC87D2F),
  textColorSummary: Color(0xFF626262),
  textColorFloating: Color(0xFFDADADA),
  // background
  bgColorTopBar: Color(0xFF111111),
  bgColorOperate: Color(0xFF191919),
  bgColorDialog: Color(0xFF191919),
  bgColorDialogModule: Color(0xFF1F1F1F),
  bgColorEntryCard: Color(0xFF1F1F1F),
  bgColorFunction: Color(0xFF191919),
  bgColorBottomBar: Color(0xFF1D1D1D),
  bgColorInput: Color(0xFF191919),
  bgColorBubbleReciprocal: Color(0xFF2C2C2C),
  bgColorBubbleOwn: Color(0xFF2CB562),
  bgColorDefault: Color(0xFF111111),
  bgColorTagMask: Color(0x14FFFFFF),
  bgColorMaskDisappeared: Color(0x00111111),
  bgColorMaskBegin: Color(0xFF111111),
  bgColorAvatar: Color(0xFF2C2C2C),
  bgColorEmojiPanel: Color(0xFF171717),
  // border
  strokeColorPrimary: Color(0x14FFFFFF),
  strokeColorSecondary: Color(0x0FFFFFFF),
  strokeColorModule: Color(0x26FFFFFF),
  // shadow
  // status
  listColorDefault: Color(0xFF191919),
  listColorHover: Color(0xFF3A3A3A),
  listColorFocused: Color(0xFF202020),
  // button
  buttonColorPrimaryDisabled: Color(0xFF1D5E3C),
  buttonColorSecondaryDefault: Color(0xFF2C2C2C),
  buttonColorSecondaryHover: Color(0xFF333333),
  buttonColorSecondaryActive: Color(0xFF3A3A3A),
  buttonColorSecondaryDisabled: Color(0xFF1F1F1F),
  buttonColorHangupDisabled: Color(0xFF6B2A2A),
  buttonColorOff: Color(0x66FFFFFF),
  // dropdown
  dropdownColorDefault: Color(0xFF191919),
  dropdownColorHover: Color(0xFF2C2C2C),
  dropdownColorActive: Color(0xFF3A3A3A),
  // scrollbar
  scrollbarColorDefault: Color(0x24FFFFFF),
  scrollbarColorHover: Color(0x40FFFFFF),
  // floating
  floatingColorDefault: Color(0xFF404040),
  floatingColorOperate: Color(0xFF4C4C4C),
  // checkbox
  // toast
  // tag
  tagColorLevel4: Color(0xFF7D90A9),
  // switch
  switchColorOff: Color(0xFF58585A),
  // slider
  sliderColorEmpty: Color(0xFF3A3A3A),
  // tab
  tabColorUnselected: Color(0xFFD5D5D5),
  tabColorOption: Color(0xFF1F1F1F),
);

const LightSemanticScheme = WechatLightSemanticScheme;

const DarkSemanticScheme = WechatDarkSemanticScheme;
