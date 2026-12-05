package org.localsend.localsend_app

import android.content.ContentResolver
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.os.Build
import android.os.Environment
import android.provider.BaseColumns
import android.provider.MediaStore
import android.provider.OpenableColumns
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Small, user-readable diagnostics for the TV -> phone keyboard handoff.
 *
 * Android 10+ writes through MediaStore so the file is visible in the public
 * Download directory without requiring broad storage access. Older Android
 * versions use the same directory directly and fall back to app external files
 * when the public directory cannot be written.
 */
object TvInputDiagnosticLog {
    private const val DISPLAY_NAME = "tv-keyboard-diagnostic.log"
    private const val RELATIVE_PATH = "${Environment.DIRECTORY_DOWNLOADS}/LocalSend/"
    private const val MAX_BYTES = 512L * 1024L
    private const val MIME_TYPE = "text/plain"

    private val lock = Any()
    private val timestampFormat = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSSXXX", Locale.US)

    @Volatile
    private var lastPath: String? = null

    fun displayPath(): String = lastPath ?: "Download/LocalSend/$DISPLAY_NAME"

    fun append(context: Context, line: String): String {
        val safeLine = line.replace('\n', ' ').replace('\r', ' ').trim()
        if (safeLine.isEmpty()) return displayPath()

        synchronized(lock) {
            val record = "${timestampFormat.format(Date())} $safeLine\n"
            return try {
                val path = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    appendToMediaStore(context, record)
                } else {
                    appendToLegacyPublicFile(context, record)
                }
                lastPath = path
                path
            } catch (_: Exception) {
                try {
                    val path = appendToFallbackFile(context, record)
                    lastPath = path
                    path
                } catch (_: Exception) {
                    displayPath()
                }
            }
        }
    }

    private fun appendToMediaStore(context: Context, record: String): String {
        val resolver = context.contentResolver
        val uri = findMediaStoreFile(resolver) ?: createMediaStoreFile(resolver)
        val currentSize = querySize(resolver, uri)
        val mode = if (currentSize >= MAX_BYTES) "wt" else "wa"
        resolver.openOutputStream(uri, mode)?.use { output ->
            output.write(record.toByteArray(Charsets.UTF_8))
        } ?: throw IOException("Could not open diagnostic log")
        return displayPath()
    }

    private fun findMediaStoreFile(resolver: ContentResolver) =
        resolver.query(
            MediaStore.Downloads.EXTERNAL_CONTENT_URI,
            arrayOf(BaseColumns._ID),
            "${MediaStore.MediaColumns.DISPLAY_NAME}=? AND ${MediaStore.MediaColumns.RELATIVE_PATH}=?",
            arrayOf(DISPLAY_NAME, RELATIVE_PATH),
            null,
        )?.use { cursor ->
            if (!cursor.moveToFirst()) {
                null
            } else {
                ContentUris.withAppendedId(
                    MediaStore.Downloads.EXTERNAL_CONTENT_URI,
                    cursor.getLong(cursor.getColumnIndexOrThrow(BaseColumns._ID)),
                )
            }
        }

    private fun createMediaStoreFile(resolver: ContentResolver) =
        resolver.insert(
            MediaStore.Downloads.EXTERNAL_CONTENT_URI,
            ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, DISPLAY_NAME)
                put(MediaStore.MediaColumns.MIME_TYPE, MIME_TYPE)
                put(MediaStore.MediaColumns.RELATIVE_PATH, RELATIVE_PATH)
            },
        ) ?: throw IOException("Could not create diagnostic log")

    private fun querySize(resolver: ContentResolver, uri: android.net.Uri): Long {
        return resolver.query(uri, arrayOf(OpenableColumns.SIZE), null, null, null)?.use { cursor ->
            if (cursor.moveToFirst() && !cursor.isNull(0)) cursor.getLong(0) else 0L
        } ?: 0L
    }

    @Suppress("DEPRECATION")
    private fun appendToLegacyPublicFile(context: Context, record: String): String {
        val directory = File(
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
            "LocalSend",
        )
        if (!directory.exists() && !directory.mkdirs()) {
            throw IOException("Could not create public diagnostic directory")
        }
        val file = File(directory, DISPLAY_NAME)
        FileOutputStream(file, file.length() < MAX_BYTES).use { output ->
            output.write(record.toByteArray(Charsets.UTF_8))
        }
        return file.absolutePath
    }

    private fun appendToFallbackFile(context: Context, record: String): String {
        val directory = context.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS) ?: context.filesDir
        if (!directory.exists()) directory.mkdirs()
        val file = File(directory, DISPLAY_NAME)
        FileOutputStream(file, file.length() < MAX_BYTES).use { output ->
            output.write(record.toByteArray(Charsets.UTF_8))
        }
        return file.absolutePath
    }
}
