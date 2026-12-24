package com.eslamy.eslamy

import android.content.ContentProvider
import android.content.ContentValues
import android.content.res.AssetFileDescriptor
import android.database.Cursor
import android.net.Uri
import android.os.ParcelFileDescriptor
import java.io.File
import java.io.FileNotFoundException

/**
 * Hands the downloaded adhans (written by lib/core/notifications/
 * adhan_downloads.dart) to the system, which plays a notification's sound
 * itself and can't read the app's files. Exported rather than a FileProvider,
 * whose grants are gone after a reboot: read-only, and nothing but adhan
 * recordings can be opened.
 *
 * If a recording is missing, e.g. in a phone restored from a backup, the
 * bundled adhan plays instead of nothing.
 */
class AdhanSoundProvider : ContentProvider() {
    override fun onCreate() = true

    override fun openAssetFile(uri: Uri, mode: String): AssetFileDescriptor {
        val name = uri.lastPathSegment ?: ""
        if (mode != "r" || !RECORDING.matches(name)) throw FileNotFoundException("$uri")
        val context = context ?: throw FileNotFoundException("$uri")
        val file = File(context.filesDir, "adhan/$name")
        if (file.isFile) {
            val descriptor = ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
            return AssetFileDescriptor(descriptor, 0, AssetFileDescriptor.UNKNOWN_LENGTH)
        }
        val bundled =
            if (name.endsWith("_takbeer.mp3")) R.raw.adhan_alafasy_takbeer else R.raw.adhan_full
        return context.resources.openRawResourceFd(bundled)
    }

    override fun getType(uri: Uri) = "audio/mpeg"

    override fun query(
        uri: Uri, projection: Array<String>?, selection: String?,
        selectionArgs: Array<String>?, sortOrder: String?,
    ): Cursor? = null

    override fun insert(uri: Uri, values: ContentValues?): Uri? = null

    override fun update(
        uri: Uri, values: ContentValues?, selection: String?, selectionArgs: Array<String>?,
    ) = 0

    override fun delete(uri: Uri, selection: String?, selectionArgs: Array<String>?) = 0

    private companion object {
        val RECORDING = Regex("[a-z0-9]+(_takbeer)?\\.mp3")
    }
}
