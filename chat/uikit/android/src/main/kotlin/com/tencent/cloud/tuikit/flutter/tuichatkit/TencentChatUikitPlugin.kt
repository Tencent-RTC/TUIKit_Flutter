package com.tencent.cloud.tuikit.flutter.tuichatkit

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import com.tencent.cloud.tuikit.flutter.tuichatkit.audioplayer.AtomicAudioPlayerPlugin
import com.tencent.cloud.tuikit.flutter.tuichatkit.audiorecorder.AtomicAudioRecorderPlugin
import com.tencent.cloud.tuikit.flutter.tuichatkit.filepicker.AtomicFilePickerPlugin
import com.tencent.cloud.tuikit.flutter.tuichatkit.opusplayer.AtomicOpusPlayerPlugin
import com.tencent.cloud.tuikit.flutter.tuichatkit.realtimeaudio.AtomicRealtimeAudioPlugin
import com.tencent.cloud.tuikit.flutter.tuichatkit.videoplayer.AtomicVideoPlayerPlugin
import com.tencent.cloud.tuikit.flutter.tuichatkit.videorecorder.AtomicVideoRecorderPlugin
import com.tencent.cloud.tuikit.flutter.tuichatkit.albumpicker.AtomicAlbumPickerPlugin
import com.tencent.cloud.tuikit.flutter.tuichatkit.permission.Permission

/** TencentChatUikitPlugin
 *
 * Hosts the chat-business native handlers that were previously bundled inside
 * AtomicXPlugin. Module/handler ownership matches the Dart-side migration:
 *   audio_player, audio_recorder, file_picker, video_player, video_recorder,
 *   realtime_audio, opus_player, permission, album_picker.
 */
class TencentChatUikitPlugin : FlutterPlugin, ActivityAware {
  companion object {
    private const val TAG = "TencentChatUikitPlugin"
  }

  private var audioPlayerPlugin: AtomicAudioPlayerPlugin? = null
  private var audioRecorderPlugin: AtomicAudioRecorderPlugin? = null
  private var filePickerPlugin: AtomicFilePickerPlugin? = null
  private var videoPlayerPlugin: AtomicVideoPlayerPlugin? = null
  private var videoRecorderPlugin: AtomicVideoRecorderPlugin? = null
  private var realtimeAudioPlugin: AtomicRealtimeAudioPlugin? = null
  private var opusPlayerPlugin: AtomicOpusPlayerPlugin? = null
  private var permission: Permission? = null
  private var albumPickerPlugin: AtomicAlbumPickerPlugin? = null

  override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
    permission = Permission(flutterPluginBinding)
    albumPickerPlugin = AtomicAlbumPickerPlugin(flutterPluginBinding)
    videoRecorderPlugin = AtomicVideoRecorderPlugin(flutterPluginBinding)
    audioRecorderPlugin = AtomicAudioRecorderPlugin(flutterPluginBinding)
    audioPlayerPlugin = AtomicAudioPlayerPlugin().also {
      it.onAttachedToEngine(flutterPluginBinding)
    }
    filePickerPlugin = AtomicFilePickerPlugin().also {
      it.onAttachedToEngine(flutterPluginBinding)
    }
    videoPlayerPlugin = AtomicVideoPlayerPlugin().also {
      it.onAttachedToEngine(flutterPluginBinding)
    }
    realtimeAudioPlugin = AtomicRealtimeAudioPlugin().also {
      it.onAttachedToEngine(flutterPluginBinding)
    }
    opusPlayerPlugin = AtomicOpusPlayerPlugin().also {
      it.onAttachedToEngine(flutterPluginBinding)
    }
  }

  override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    permission?.dispose()
    permission = null
    albumPickerPlugin?.dispose()
    albumPickerPlugin = null
    videoRecorderPlugin?.dispose()
    videoRecorderPlugin = null
    audioRecorderPlugin?.dispose()
    audioRecorderPlugin = null
    audioPlayerPlugin?.onDetachedFromEngine(binding)
    audioPlayerPlugin = null
    filePickerPlugin?.onDetachedFromEngine(binding)
    filePickerPlugin = null
    videoPlayerPlugin?.onDetachedFromEngine(binding)
    videoPlayerPlugin = null
    realtimeAudioPlugin?.onDetachedFromEngine(binding)
    realtimeAudioPlugin = null
    opusPlayerPlugin?.onDetachedFromEngine(binding)
    opusPlayerPlugin = null
  }

  override fun onAttachedToActivity(binding: ActivityPluginBinding) {
    audioRecorderPlugin?.attachToActivity(binding.activity)
    permission?.onAttachedToActivity(binding)
  }

  override fun onDetachedFromActivityForConfigChanges() {
    permission?.onDetachedFromActivityForConfigChanges()
  }

  override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
    permission?.onReattachedToActivityForConfigChanges(binding)
  }

  override fun onDetachedFromActivity() {
    audioRecorderPlugin?.detachFromActivity()
    permission?.onDetachedFromActivity()
  }
}
