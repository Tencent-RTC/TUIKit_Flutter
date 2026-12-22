package com.tencent.trtc.roomkit

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.Process

class RoomForegroundService : Service() {

    companion object {
        private const val CHANNEL_ID = "roomkit_foreground_service"
        private const val NOTIFICATION_ID = 1001
        private const val EXTRA_TYPE = "foreground_service_type"

        private var runningType = 0

        fun start(context: Context) {
            val type = serviceType(context)
            if (type == 0 || type == runningType) return
            val intent = Intent(context, RoomForegroundService::class.java).putExtra(EXTRA_TYPE, type)
            runCatching {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
            }.onSuccess { runningType = type }
        }

        fun stop(context: Context) {
            if (runningType == 0) return
            runningType = 0
            context.stopService(Intent(context, RoomForegroundService::class.java))
        }

        private fun serviceType(context: Context): Int {
            val camera = hasPermission(context, Manifest.permission.CAMERA)
            val microphone = hasPermission(context, Manifest.permission.RECORD_AUDIO)
            return when {
                camera && microphone ->
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_CAMERA or ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE

                camera -> ServiceInfo.FOREGROUND_SERVICE_TYPE_CAMERA
                microphone -> ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE
                else -> 0
            }
        }

        private fun hasPermission(context: Context, permission: String): Boolean =
            context.checkPermission(permission, Process.myPid(), Process.myUid()) ==
                PackageManager.PERMISSION_GRANTED
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val type = intent?.getIntExtra(EXTRA_TYPE, 0) ?: 0
        val notification = buildNotification()
        val isForeground = runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && type != 0) {
                startForeground(NOTIFICATION_ID, notification, type)
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
        }.isSuccess
        if (!isForeground) runningType = 0
        if (runningType == 0) stopSelf()
        return START_NOT_STICKY
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        super.onTaskRemoved(rootIntent)
        runningType = 0
        stopSelf()
    }

    private fun buildNotification(): Notification {
        val appName = applicationInfo.loadLabel(packageManager).toString()
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, appName, NotificationManager.IMPORTANCE_LOW)
            )
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setSmallIcon(applicationInfo.icon)
            .setContentTitle(appName)
            .build()
    }
}
