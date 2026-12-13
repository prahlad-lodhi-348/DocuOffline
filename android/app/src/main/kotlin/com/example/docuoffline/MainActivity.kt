package com.example.docuoffline

import android.content.ActivityNotFoundException
import android.content.Intent
import android.os.Build
import android.net.Uri
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "docuoffline/files"
    private val saveFileRequestCode = 0xD0C
    private var pendingSaveResult: MethodChannel.Result? = null
    private var pendingSaveBytes: ByteArray? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "uriExists" -> {
                        val uri = call.argument<String>("uri")?.let(Uri::parse)
                        result.success(uri != null && uriExists(uri))
                    }
                    "openFile" -> openFile(call, result)
                    "shareFile" -> shareFile(call, result)
                    "readUri" -> readUri(call, result)
                    "openWordSearch" -> openWordSearch(result)
                    "saveSafFile" -> saveSafFile(call, result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun saveSafFile(
        call: io.flutter.plugin.common.MethodCall,
        result: MethodChannel.Result,
    ) {
        if (pendingSaveResult != null) {
            result.error("save_in_progress", "A save is already in progress.", null)
            return
        }
        val fileName = call.argument<String>("fileName")
        val mimeType = call.argument<String>("mimeType") ?: "*/*"
        val bytes = call.argument<ByteArray>("bytes")
        if (fileName == null || bytes == null) {
            result.error("invalid_save_request", "File data is missing.", null)
            return
        }

        pendingSaveResult = result
        pendingSaveBytes = bytes
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType(mimeType)
            .putExtra(Intent.EXTRA_TITLE, fileName)
        try {
            startActivityForResult(intent, saveFileRequestCode)
        } catch (_: ActivityNotFoundException) {
            pendingSaveResult = null
            pendingSaveBytes = null
            result.error("save_unavailable", "No document picker is available.", null)
        }
    }

    @Deprecated("Deprecated in Android API Activity; retained for SAF picker result.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == saveFileRequestCode) {
            val result = pendingSaveResult
            val bytes = pendingSaveBytes
            pendingSaveResult = null
            pendingSaveBytes = null
            if (result == null) return
            val uri = data?.data
            if (resultCode != RESULT_OK || uri == null || bytes == null) {
                result.success(null)
                return
            }
            try {
                contentResolver.openOutputStream(uri, "wt")?.use { output ->
                    output.write(bytes)
                    output.flush()
                } ?: throw java.io.IOException("Could not write the selected file.")
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT) {
                    try {
                        contentResolver.takePersistableUriPermission(
                            uri,
                            Intent.FLAG_GRANT_READ_URI_PERMISSION or
                                Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
                        )
                    } catch (_: SecurityException) {
                        // The app-private cache remains available if this grant is transient.
                    } catch (_: IllegalArgumentException) {
                        // Some document providers do not offer persistable URI grants.
                    }
                }
                result.success(uri.toString())
            } catch (_: java.io.IOException) {
                result.error("save_failed", "The selected file could not be saved.", null)
            } catch (_: SecurityException) {
                result.error("save_failed", "The selected file could not be saved.", null)
            }
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    private fun openFile(
        call: io.flutter.plugin.common.MethodCall,
        result: MethodChannel.Result,
    ) {
        val path = call.argument<String>("path")
        val savedUri = call.argument<String>("uri")
        val mimeType = call.argument<String>("mimeType") ?: "*/*"
        val file = path?.let(::File)
        val uri = if (file != null && file.exists()) {
            FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
        } else {
            savedUri?.let(Uri::parse)
        }
        if (uri == null || !uriExists(uri)) {
            result.success("missing")
            return
        }

        val intent = Intent(Intent.ACTION_VIEW)
            .setDataAndType(uri, mimeType)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        if (intent.resolveActivity(packageManager) == null) {
            result.success("noApp")
            return
        }
        try {
            startActivity(intent)
            result.success("opened")
        } catch (_: ActivityNotFoundException) {
            result.success("noApp")
        }
    }

    private fun shareFile(
        call: io.flutter.plugin.common.MethodCall,
        result: MethodChannel.Result,
    ) {
        val path = call.argument<String>("path")
        val file = path?.let(::File)
        val savedUri = call.argument<String>("uri")?.let(Uri::parse)
        val uri = if (file != null && file.exists()) {
            FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
        } else {
            savedUri
        }
        if (uri == null || !uriExists(uri)) {
            result.success(false)
            return
        }
        val mimeType = call.argument<String>("mimeType") ?: "*/*"
        val sendIntent = Intent(Intent.ACTION_SEND)
            .setType(mimeType)
            .putExtra(Intent.EXTRA_STREAM, uri)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        startActivity(Intent.createChooser(sendIntent, file?.name ?: "Share file"))
        result.success(true)
    }

    private fun readUri(
        call: io.flutter.plugin.common.MethodCall,
        result: MethodChannel.Result,
    ) {
        val uri = call.argument<String>("uri")?.let(Uri::parse)
        if (uri == null) {
            result.error("missing_uri", "The saved file is unavailable.", null)
            return
        }
        try {
            val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() }
            if (bytes == null) {
                result.error("file_missing", "The saved file is unavailable.", null)
            } else {
                result.success(bytes)
            }
        } catch (_: java.io.FileNotFoundException) {
            result.error("file_missing", "The saved file is unavailable.", null)
        } catch (_: SecurityException) {
            result.error("file_unavailable", "The saved file is unavailable.", null)
        }
    }

    private fun uriExists(uri: Uri): Boolean {
        return try {
            contentResolver.openFileDescriptor(uri, "r")?.use { true } ?: false
        } catch (_: java.io.FileNotFoundException) {
            false
        } catch (_: SecurityException) {
            false
        }
    }

    private fun openWordSearch(result: MethodChannel.Result) {
        val storeSearch = Uri.parse("market://search?q=Microsoft%20Word")
        try {
            startActivity(Intent(Intent.ACTION_VIEW, storeSearch))
        } catch (_: ActivityNotFoundException) {
            startActivity(
                Intent(
                    Intent.ACTION_VIEW,
                    Uri.parse("https://play.google.com/store/search?q=Microsoft%20Word"),
                ),
            )
        }
        result.success(null)
    }
}
