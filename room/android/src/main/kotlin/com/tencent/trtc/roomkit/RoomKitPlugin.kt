package com.tencent.trtc.roomkit

import android.app.Activity
import android.view.WindowManager
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class RoomKitPlugin : FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private var foregroundServiceChannel: MethodChannel? = null
    private var activity: Activity? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(binding.binaryMessenger, "room_kit/screen_wake_lock").apply {
            setMethodCallHandler(this@RoomKitPlugin)
        }
        val context = binding.applicationContext
        foregroundServiceChannel = MethodChannel(binding.binaryMessenger, "room_kit/foreground_service").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> RoomForegroundService.start(context)
                    "stop" -> RoomForegroundService.stop(context)
                    else -> return@setMethodCallHandler result.notImplemented()
                }
                result.success(null)
            }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        foregroundServiceChannel?.setMethodCallHandler(null)
        foregroundServiceChannel = null
        RoomForegroundService.stop(binding.applicationContext)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val window = activity?.window
        if (window == null) {
            result.error("NO_ACTIVITY", "Please call it after the Flutter activity is attached.", null)
            return
        }
        when (call.method) {
            "enable" -> window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
            "disable" -> window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
            else -> {
                result.notImplemented()
                return
            }
        }
        result.success(null)
    }
}
