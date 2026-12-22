package com.tencent.cloud.tuikit.flutter.tuichatkit.albumpicker

import android.content.ContentValues
import android.content.Context
import android.graphics.BitmapFactory
import android.media.MediaMetadataRetriever
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.webkit.MimeTypeMap
import java.io.File

internal object GallerySaver {
    fun save(context: Context, source: File, isVideo: Boolean): Boolean = runCatching {
        if (!source.isFile || source.length() == 0L) return false
        val mime = mediaType(source, isVideo) ?: return false
        val extension = MimeTypeMap.getSingleton().getExtensionFromMimeType(mime) ?: return false
        val directory = if (isVideo) Environment.DIRECTORY_MOVIES else Environment.DIRECTORY_PICTURES
        val album = context.applicationInfo.loadLabel(context.packageManager).toString().replace('/', '_')
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            val folder = File(Environment.getExternalStoragePublicDirectory(directory), album)
            if (!folder.isDirectory && !folder.mkdirs()) return false
            val file = File.createTempFile("Chat_", ".$extension", folder)
            try {
                file.outputStream().use { output -> source.inputStream().use { it.copyTo(output) } }
                MediaScannerConnection.scanFile(context, arrayOf(file.path), arrayOf(mime), null)
            } catch (e: Exception) {
                file.delete()
                throw e
            }
        } else {
            val resolver = context.contentResolver
            val collection = if (isVideo) MediaStore.Video.Media.EXTERNAL_CONTENT_URI else MediaStore.Images.Media.EXTERNAL_CONTENT_URI
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, "Chat_${System.currentTimeMillis()}.$extension")
                put(MediaStore.MediaColumns.MIME_TYPE, mime)
                put(MediaStore.MediaColumns.RELATIVE_PATH, "$directory/$album")
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
            val uri = resolver.insert(collection, values) ?: return false
            try {
                checkNotNull(resolver.openOutputStream(uri)).use { output -> source.inputStream().use { it.copyTo(output) } }
                values.clear()
                values.put(MediaStore.MediaColumns.IS_PENDING, 0)
                check(resolver.update(uri, values, null, null) == 1)
            } catch (e: Exception) {
                resolver.delete(uri, null, null)
                throw e
            }
        }
    }.isSuccess

    private fun mediaType(source: File, isVideo: Boolean): String? {
        if (!isVideo) {
            val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(source.path, options)
            return options.outMimeType
        }
        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(source.path)
            retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_MIMETYPE)?.takeIf { it.startsWith("video/") }
        } finally {
            retriever.release()
        }
    }
}
