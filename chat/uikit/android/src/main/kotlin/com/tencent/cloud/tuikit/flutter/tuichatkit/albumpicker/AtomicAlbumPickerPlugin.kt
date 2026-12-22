package com.tencent.cloud.tuikit.flutter.tuichatkit.albumpicker

import io.trtc.tuikit.atomicx.albumpicker.*
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File

/**
 * AtomicAlbumPickerPlugin module
 *
 * Intermediary layer between AtomicXPlugin and AlbumPickerHandler,
 * managing MethodChannels and EventChannels for the Flutter Plugin layer.
 */
class AtomicAlbumPickerPlugin(
    private val pluginBinding: FlutterPlugin.FlutterPluginBinding
) : MethodCallHandler, EventChannel.StreamHandler {

    companion object {
        private const val METHOD_CHANNEL_NAME = "tencent_chat_uikit/album_picker"
        private const val EVENT_CHANNEL_NAME = "tencent_chat_uikit/album_picker_events"
    }

    private var methodChannel: MethodChannel? = null
    private var eventChannel: EventChannel? = null
    private var eventSink: EventChannel.EventSink? = null
    private val saveScope = CoroutineScope(Dispatchers.Main)
    private val albumPickerHandler = AlbumPickerHandler(pluginBinding.flutterAssets) { event ->
        eventSink?.success(event)
    }

    init {
        methodChannel = MethodChannel(pluginBinding.binaryMessenger, METHOD_CHANNEL_NAME)
        methodChannel?.setMethodCallHandler(this)

        eventChannel = EventChannel(pluginBinding.binaryMessenger, EVENT_CHANNEL_NAME)
        eventChannel?.setStreamHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            "pickMedia" -> {
                albumPickerHandler.handlePickMedia(call, result)
            }
            "saveToAlbum" -> {
                val path = call.argument<String>("path")
                val isVideo = call.argument<Boolean>("isVideo")
                if (path.isNullOrBlank() || isVideo == null) {
                    result.success(false)
                    return
                }
                saveScope.launch {
                    val saved = withContext(Dispatchers.IO) {
                        GallerySaver.save(pluginBinding.applicationContext, File(path), isVideo)
                    }
                    result.success(saved)
                }
            }

            else -> {
                result.notImplemented()
            }
        }
    }

    // EventChannel.StreamHandler
    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    fun dispose() {
        saveScope.cancel()
        methodChannel?.setMethodCallHandler(null)
        methodChannel = null
        eventChannel?.setStreamHandler(null)
        eventChannel = null
        eventSink = null
    }
}
