library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../../common/live_kit_resources.dart';
import '../../voice_lounge_session.dart';
import '../../../common/ui/voice_lounge_ui.dart';
import '../../settings/theme/voice_lounge_theme.dart';

class _MusicTrack {
  const _MusicTrack(this.name, this.source, this.cover, this.duration);

  final String name;
  final String source;
  final String cover;
  final String duration;
}

const List<_MusicTrack> _musicTracks = <_MusicTrack>[
  _MusicTrack('happy', 'https://dldir1.qq.com/hudongzhibo/TUIKit/resource/music/PositiveHappyAdvertising.mp3',
      'livekit_voicefx_r_loud.jpg', '5:45'),
  _MusicTrack('sad', 'https://dldir1.qq.com/hudongzhibo/TUIKit/resource/music/SadCinematicPiano.mp3',
      'livekit_voicefx_r_deep.jpg', '6:06'),
  _MusicTrack('wonder', 'https://dldir1.qq.com/hudongzhibo/TUIKit/resource/music/WonderWorld.mp3',
      'livekit_voicefx_r_ktv.jpg', '2:05'),
  _MusicTrack('rain', 'assets/livekit_voicebgm_rain.mp3', 'livekit_voicebgm_cover_rain.png', '5:15'),
];

enum VoiceLoungeMusicMode { order, single, shuffle }

class VoiceLoungeMusicView extends StatefulWidget {
  const VoiceLoungeMusicView({super.key});

  static double get panelHeight => 104 + _musicTracks.length * 54 + 44;

  @override
  State<VoiceLoungeMusicView> createState() => _VoiceLoungeMusicViewState();
}

class VoiceLoungeMusicController extends ChangeNotifier implements VoiceLoungeMusicPlayback {
  VoiceLoungeMusicController({required this.music, required this.onError}) {
    activate();
  }

  final MusicStore music;
  final ValueChanged<String> onError;
  final math.Random _random = math.Random();
  final List<int> _history = <int>[];
  late final MusicListener _listener = _PanelMusicListener(_onCompleted);
  int _trackIndex = 0;
  int _request = 0;
  int? _preparingIndex;
  String? _completedURL;
  VoiceLoungeMusicMode _mode = VoiceLoungeMusicMode.order;
  bool _active = false;
  bool _suspended = false;
  String? _resumeURL;

  int get trackIndex => _trackIndex;
  VoiceLoungeMusicMode get mode => _mode;

  @override
  void activate() {
    if (_active) return;
    _active = true;
    music.addMusicListener(_listener);
    music.musicState.playURL.addListener(_syncState);
    music.musicState.playStatus.addListener(_syncState);
    _syncState();
  }

  @override
  void deactivate() {
    if (!_active) return;
    _active = false;
    _request++;
    _suspended = false;
    _resumeURL = null;
    _completedURL = null;
    music.removeMusicListener(_listener);
    music.musicState.playURL.removeListener(_syncState);
    music.musicState.playStatus.removeListener(_syncState);
    music.stopPlay();
    _trackIndex = 0;
    _preparingIndex = null;
    _history.clear();
    notifyListeners();
  }

  @override
  void setSuspended(bool suspended) {
    if (!_active || _suspended == suspended) return;
    _suspended = suspended;
    final MusicPlayStatus status = music.musicState.playStatus.value;
    if (suspended) {
      _resumeURL = status == MusicPlayStatus.playing || status == MusicPlayStatus.loading
          ? music.musicState.playURL.value
          : null;
      if (_resumeURL != null) music.pausePlay();
    } else {
      final bool resume =
          _resumeURL != null && _resumeURL == music.musicState.playURL.value && status == MusicPlayStatus.paused;
      _resumeURL = null;
      if (resume) music.resumePlay();
    }
  }

  int? _indexFor(String? path) {
    if (path == null || path.isEmpty) return null;
    final int index = _musicTracks.indexWhere(
        (track) => track.source == path || track.name == 'rain' && path.endsWith('/livekit_voicebgm_rain.mp3'));
    return index < 0 ? null : index;
  }

  void _syncState() {
    if (!_active) return;
    _trackIndex = _indexFor(music.musicState.playURL.value) ?? _trackIndex;
    if (_suspended && music.musicState.playStatus.value == MusicPlayStatus.playing) {
      music.pausePlay();
    }
    notifyListeners();
    _advanceCompletedTrack();
  }

  Future<String> _sourceFor(_MusicTrack track) async {
    if (!track.source.startsWith('assets/')) return track.source;
    final Directory directory = await getTemporaryDirectory();
    final File file = File('${directory.path}/livekit_voicebgm_rain.mp3');
    if (!await file.exists() || await file.length() == 0) {
      final ByteData bytes = await rootBundle.load('packages/tencent_live_uikit/${track.source}');
      await file.writeAsBytes(bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes), flush: true);
    }
    return file.path;
  }

  Future<void> _startTrack(int index) async {
    if (!_active || _suspended) return;
    final int request = ++_request;
    _trackIndex = index;
    _preparingIndex = index;
    _completedURL = null;
    notifyListeners();
    try {
      final String path = await _sourceFor(_musicTracks[index]);
      if (!_active || _suspended || request != _request) return;
      if (music.musicState.playStatus.value != MusicPlayStatus.idle) {
        music.stopPlay();
      }
      music.setPitch(0.0);
      music.setMusicVolume(music.musicState.musicVolume.value);
      final CompletionHandler result = await music.startPlay(AudioMusicParam(path: path));
      if (!result.isSuccess && _active && request == _request) {
        _showError(result.errorMessage ?? '${result.errorCode}');
      }
    } on Exception catch (error) {
      if (_active && request == _request) _showError('$error');
    } on FlutterError catch (error) {
      if (_active && request == _request) _showError('$error');
    } finally {
      if (_active && request == _request) {
        _preparingIndex = null;
        notifyListeners();
      }
    }
  }

  void _showError(String detail) => onError(vlFormat('tuilivekit.voicelounge.bgm.play_error', <String>[detail]));

  void toggle(int index) {
    if (!_active || _suspended || _preparingIndex == index) return;
    if (_indexFor(music.musicState.playURL.value) == index) {
      switch (music.musicState.playStatus.value) {
        case MusicPlayStatus.playing:
        case MusicPlayStatus.loading:
          music.pausePlay();
          return;
        case MusicPlayStatus.paused:
          music.resumePlay();
          return;
        case MusicPlayStatus.idle:
          break;
      }
    }
    if (index != _trackIndex) _history.add(_trackIndex);
    unawaited(_startTrack(index));
  }

  void step(int direction) {
    if (!_active || _suspended) return;
    int index = (_trackIndex + direction + _musicTracks.length) % _musicTracks.length;
    if (_mode == VoiceLoungeMusicMode.shuffle) {
      if (direction < 0) {
        if (_history.isNotEmpty) index = _history.removeLast();
      } else {
        _history.add(_trackIndex);
        index = (_trackIndex + 1 + _random.nextInt(_musicTracks.length - 1)) % _musicTracks.length;
      }
    }
    unawaited(_startTrack(index));
  }

  void cycleMode() {
    _mode = VoiceLoungeMusicMode.values[(_mode.index + 1) % VoiceLoungeMusicMode.values.length];
    notifyListeners();
  }

  void _onCompleted(String url) {
    if (!_active || _suspended || _indexFor(url) != _trackIndex) return;
    _completedURL = url;
    _advanceCompletedTrack();
  }

  void _advanceCompletedTrack() {
    final String? url = _completedURL;
    if (url == null || !_active || _suspended) return;
    if (_indexFor(url) != _trackIndex) {
      _completedURL = null;
      return;
    }
    if (music.musicState.playStatus.value != MusicPlayStatus.idle) return;
    _completedURL = null;
    if (_mode == VoiceLoungeMusicMode.single) {
      unawaited(_startTrack(_trackIndex));
    } else {
      step(1);
    }
  }

  @override
  void dispose() {
    deactivate();
    super.dispose();
  }
}

class _VoiceLoungeMusicViewState extends State<VoiceLoungeMusicView> {
  VoiceLoungeMusicController? _controller;

  MusicStore? get _music => _controller?.music;
  int get _trackIndex => _controller?.trackIndex ?? 0;
  VoiceLoungeMusicMode get _mode => _controller?.mode ?? VoiceLoungeMusicMode.order;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final MusicStore? music = session.stores?.music;
    if (music == null) return;
    final VoiceLoungeMusicPlayback? playback = session.musicPlayback;
    if (playback is VoiceLoungeMusicController) {
      _controller = playback;
    } else {
      _controller = VoiceLoungeMusicController(music: music, onError: session.showToast);
      session.musicPlayback = _controller;
    }
    final AppLifecycleState? state = WidgetsBinding.instance.lifecycleState;
    _controller?.setSuspended(
        state == AppLifecycleState.paused || state == AppLifecycleState.hidden || state == AppLifecycleState.detached);
  }

  int? _indexFor(String? path) => _controller?._indexFor(path);
  void _toggle(int index) => _controller?.toggle(index);
  void _step(int direction) => _controller?.step(direction);

  Widget _toolbar(MusicStore music, Color accent) => Padding(
        key: const ValueKey<String>('voice_lounge_music_toolbar'),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
            height: 26,
            child: Row(children: <Widget>[
              Text(vl('tuilivekit.voicelounge.bgm.volume'), style: const TextStyle(color: Colors.white60, fontSize: 9)),
              const SizedBox(width: 8),
              Expanded(
                  child: VoiceLoungeVolumeSlider(
                      value: music.musicState.musicVolume.value,
                      color: accent,
                      thumbRadius: 9,
                      onChanged: music.setMusicVolume)),
              const SizedBox(width: 10),
              TextButton(
                key: const ValueKey<String>('voice_lounge_music_mode'),
                style: TextButton.styleFrom(
                    minimumSize: const Size(0, 24),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    backgroundColor: accent.withAlpha(31),
                    foregroundColor: const Color(0xB8FFFFFF),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0x14FFFFFF)))),
                onPressed: _controller?.cycleMode,
                child: Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
                  Image.asset('assets/livekit_voicebgm_${_mode.name}.png',
                      package: 'tencent_live_uikit', width: 12, height: 12, color: const Color(0xB8FFFFFF)),
                  const SizedBox(width: 4),
                  Text(vl('tuilivekit.voicelounge.bgm.mode_${_mode.name}'), style: const TextStyle(fontSize: 9)),
                ]),
              ),
              const SizedBox(width: 6),
              _MusicStepButton(
                  key: const ValueKey<String>('voice_lounge_music_previous'),
                  asset: 'livekit_voicebgm_prev',
                  label: vl('tuilivekit.voicelounge.bgm.prev'),
                  onTap: () => _step(-1)),
              const SizedBox(width: 6),
              _MusicStepButton(
                  key: const ValueKey<String>('voice_lounge_music_next'),
                  asset: 'livekit_voicebgm_next',
                  label: vl('tuilivekit.voicelounge.bgm.next'),
                  onTap: () => _step(1)),
            ])),
      );

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final MusicStore? music = _music;
    final Color accent = VoiceLoungeTheme(session.config.skin).mid;
    return SizedBox(
      key: const ValueKey<String>('voice_lounge_music_fixed_height'),
      height: VoiceLoungeMusicView.panelHeight,
      child: SafeArea(
          top: false,
          child: Column(children: <Widget>[
            Padding(
                padding: const EdgeInsets.only(top: 10),
                child: VoiceLoungeSheetHeader(
                    key: const ValueKey<String>('voice_lounge_music_header'),
                    title: vl('tuilivekit.voicelounge.bgm.title'),
                    showClose: false)),
            if (music == null)
              const Expanded(child: SizedBox.shrink())
            else
              Expanded(
                  child: ListenableBuilder(
                listenable: Listenable.merge(<Listenable?>[
                  _controller,
                  music.musicState.musicVolume,
                ]),
                builder: (context, child) => Column(children: <Widget>[
                  _toolbar(music, accent),
                  const SizedBox(height: 8),
                  Expanded(
                      child: ListView.separated(
                    key: const ValueKey<String>('voice_lounge_music_list'),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _musicTracks.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 2),
                    itemBuilder: (context, index) {
                      final bool current = index == _trackIndex;
                      final bool playing = _indexFor(music.musicState.playURL.value) == index &&
                          (music.musicState.playStatus.value == MusicPlayStatus.playing ||
                              music.musicState.playStatus.value == MusicPlayStatus.loading);
                      return _MusicTrackRow(
                          key: ValueKey<String>('voice_lounge_music_track_$index'),
                          track: _musicTracks[index],
                          index: index,
                          current: current,
                          playing: playing,
                          accent: accent,
                          onTap: () => _toggle(index));
                    },
                  )),
                ]),
              )),
          ])),
    );
  }
}

class _PanelMusicListener extends MusicListener {
  _PanelMusicListener(this.onCompleted);

  final ValueChanged<String> onCompleted;

  @override
  void onPlayCompleted(String playURL) => onCompleted(playURL);
}

class _MusicStepButton extends StatelessWidget {
  const _MusicStepButton({super.key, required this.asset, required this.label, required this.onTap});

  final String asset;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
      label: label,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: const Color(0x0DFFFFFF),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0x14FFFFFF))),
            child: Image.asset('assets/$asset.png',
                package: 'tencent_live_uikit', width: 13, height: 13, color: const Color(0xB8FFFFFF))),
      ));
}

class _MusicTrackRow extends StatelessWidget {
  const _MusicTrackRow(
      {super.key,
      required this.track,
      required this.index,
      required this.current,
      required this.playing,
      required this.accent,
      required this.onTap});

  final _MusicTrack track;
  final int index;
  final bool current;
  final bool playing;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        label: vl('tuilivekit.voicelounge.bgm.track_${track.name}'),
        selected: current,
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            height: 52,
            decoration: BoxDecoration(
                color: current ? accent.withAlpha(31) : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: current ? accent.withAlpha(82) : Colors.transparent)),
            child: Stack(children: <Widget>[
              Positioned(
                left: 6,
                top: 0,
                bottom: 0,
                width: 22,
                child: Center(
                  child: current
                      ? _MusicEqualizer(playing: playing, color: accent)
                      : Text('${index + 1}'.padLeft(2, '0'),
                          style: const TextStyle(color: Color(0x73FFFFFF), fontSize: 11)),
                ),
              ),
              Positioned(
                left: 36,
                top: 6,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset('assets/${track.cover}',
                      package: 'tencent_live_uikit', width: 40, height: 40, fit: BoxFit.cover),
                ),
              ),
              Positioned(
                left: 86,
                right: 56,
                top: 0,
                bottom: 0,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(vl('tuilivekit.voicelounge.bgm.track_${track.name}'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: current ? const Color(0xB8FFFFFF) : Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w500)),
                ),
              ),
              if (!current)
                Positioned(
                  right: 4,
                  top: 0,
                  bottom: 0,
                  width: 44,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(track.duration, style: const TextStyle(color: Color(0x73FFFFFF), fontSize: 11)),
                  ),
                ),
              if (current)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Semantics(
                      label: vl(playing ? 'tuilivekit.voicelounge.bgm.pause' : 'tuilivekit.voicelounge.bgm.play'),
                      button: true,
                      child: Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: <Color>[accent, Color.lerp(accent, Colors.black, 0.25)!])),
                          child: Image.asset('assets/livekit_voicebgm_${playing ? 'pause' : 'play'}.png',
                              package: 'tencent_live_uikit', width: 16, height: 16, color: Colors.white))),
                ),
            ]),
          ),
        ),
      );
}

class _MusicEqualizer extends StatefulWidget {
  const _MusicEqualizer({required this.playing, required this.color});

  final bool playing;
  final Color color;

  @override
  State<_MusicEqualizer> createState() => _MusicEqualizerState();
}

class _MusicEqualizerState extends State<_MusicEqualizer> with TickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
  late final AnimationController _blend =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 220));

  @override
  void initState() {
    super.initState();
    if (widget.playing) {
      _blend.value = 1;
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(_MusicEqualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playing == widget.playing) return;
    if (widget.playing) {
      _controller.repeat();
      _blend.forward();
    } else {
      _controller.stop();
      _blend.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _blend.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        key: const ValueKey<String>('voice_lounge_music_equalizer'),
        width: 14,
        height: 16,
        child: AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[_controller, _blend]),
          builder: (context, child) => CustomPaint(
            painter: _MusicEqualizerPainter(
              color: widget.color,
              progress: _controller.value,
              blend: _blend.value,
            ),
          ),
        ),
      );
}

class _MusicEqualizerPainter extends CustomPainter {
  const _MusicEqualizerPainter({required this.color, required this.progress, required this.blend});

  static const double _barWidth = 3;
  static const double _barGap = 2.5;
  static const double _maxHeight = 15;
  static const double _minScale = 5 / _maxHeight;
  static const double _halfCycle = 400;
  static const double _period = _halfCycle * 2;
  static const double _barDelay = 150;
  static const List<double> _restScales = <double>[6 / _maxHeight, 11 / _maxHeight, 8 / _maxHeight];

  final Color color;
  final double progress;
  final double blend;

  double _scaleFor(int index) {
    final double rest = _restScales[index];
    if (blend <= 0) return rest;
    final double local = (progress * _period - _barDelay * index) % _period;
    final double linear = local < _halfCycle ? local / _halfCycle : 1 - (local - _halfCycle) / _halfCycle;
    final double animated = _minScale + (1 - _minScale) * Curves.easeInOut.transform(linear);
    return rest + (animated - rest) * blend;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..color = color;
    const double totalWidth = 3 * _barWidth + 2 * _barGap;
    double x = (size.width - totalWidth) / 2;
    for (int index = 0; index < 3; index++) {
      final double height = _maxHeight * _scaleFor(index);
      final Rect rect = Rect.fromLTRB(x, size.height - height, x + _barWidth, size.height);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(1.5)), paint);
      x += _barWidth + _barGap;
    }
  }

  @override
  bool shouldRepaint(_MusicEqualizerPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.progress != progress || oldDelegate.blend != blend;
}
