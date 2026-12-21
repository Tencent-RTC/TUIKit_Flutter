/// TUILiveKit Flutter 组件库对外导出入口。
///
/// 三个公开入口为 LiveListView、PlayerView、PusherView。
/// PlayerView 可独立使用，也由 Feed 容器复用；本文件只导出，不承载实现。
library tencent_live_uikit;

export 'src/common/key_metrics.dart';
export 'src/common/gift/display/gift_display_view.dart' show GiftDisplayConfig;
export 'src/live_list/live_list_view.dart';
export 'src/player/player_view.dart';
export 'src/player/videoview/player_video_view.dart';
export 'src/pusher/pusher_view.dart' show PusherView;
export 'src/voicelounge/settings/voice_lounge_settings.dart'
    show VoiceLoungeConfig, VoiceLoungeSeatLayout, VoiceLoungeSkin, VoiceLoungeBackground;
export 'src/voicelounge/voice_lounge_session.dart'
    show VoiceLoungeRole, VoiceLoungeStage;
export 'src/voicelounge/voice_lounge_view.dart' show VoiceLoungeView;
