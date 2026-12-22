package com.tencent.cloud.tuikit.flutter.tuichatkit.filepicker.impl
import android.content.Intent
import com.tencent.cloud.tuikit.flutter.tuichatkit.basecomponent.utils.ContextProvider
import com.tencent.cloud.tuikit.flutter.tuichatkit.filepicker.FilePickerConfig
import com.tencent.cloud.tuikit.flutter.tuichatkit.filepicker.FilePickerListener

class SystemFilePicker {

    companion object {
        internal var filePickerListener: FilePickerListener? = null
        internal var filePickerConfig: FilePickerConfig? = null
    }

    fun pickFiles(config: FilePickerConfig, listener: FilePickerListener) {
        filePickerListener = listener
        filePickerConfig = config

        val context = ContextProvider.appContext
        val intent = Intent(context, FilePickerBridgeActivity::class.java).apply {
            if (context !is android.app.Activity) {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
        }
        context.startActivity(intent)
    }
}
