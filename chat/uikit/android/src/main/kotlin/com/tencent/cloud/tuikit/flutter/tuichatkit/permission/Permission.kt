package com.tencent.cloud.tuikit.flutter.tuichatkit.permission

import android.content.Intent
import android.os.Build
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry

/**
 * Manages MethodChannel communication and delegates to PermissionHandler.
 */
class Permission(
    private val pluginBinding: FlutterPlugin.FlutterPluginBinding,
) : ActivityAware, PluginRegistry.ActivityResultListener {

    companion object {
        private const val CHANNEL_NAME = "tencent_chat_uikit/permission"
    }

    private val methodChannel: MethodChannel = MethodChannel(
        pluginBinding.binaryMessenger,
        CHANNEL_NAME,
    )
    private val handler: PermissionHandler = PermissionHandler(pluginBinding)
    private var activityBinding: ActivityPluginBinding? = null

    init {
        methodChannel.setMethodCallHandler(::onMethodCall)
    }

    private fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "requestPermissions" -> {
                call.argument<List<String>>("permissions")?.takeIf { it.isNotEmpty() }?.let {
                    handler.requestPermissions(it, result)
                } ?: result.error("INVALID_ARGUMENT", "Permissions are required", null)
            }
            "openAppSettings" -> result.success(handler.openAppSettings())
            "getAndroidSdkInt" -> result.success(Build.VERSION.SDK_INT)
            "checkPermissionStatus" -> {
                call.argument<String>("permission")?.let {
                    result.success(handler.checkPermissionStatus(it))
                } ?: result.error("INVALID_ARGUMENT", "Permission is required", null)
            }
            else -> result.notImplemented()
        }
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        attachActivity(binding)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        detachActivity()
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        attachActivity(binding)
    }

    override fun onDetachedFromActivity() {
        detachActivity()
    }

    private fun attachActivity(binding: ActivityPluginBinding) {
        activityBinding = binding
        handler.setActivity(binding.activity)
        binding.addRequestPermissionsResultListener(handler)
        binding.addActivityResultListener(this)
    }

    private fun detachActivity() {
        activityBinding?.removeRequestPermissionsResultListener(handler)
        activityBinding?.removeActivityResultListener(this)
        handler.setActivity(null)
        activityBinding = null
    }
    
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        return handler.onActivityResult(requestCode, resultCode, data)
    }

    fun dispose() {
        detachActivity()
        methodChannel.setMethodCallHandler(null)
        handler.dispose()
    }
}
