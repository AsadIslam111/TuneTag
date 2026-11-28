package com.tunetag.mp3tageditor

import android.app.Activity
import android.app.RecoverableSecurityException
import android.content.ContentUris
import android.content.ContentValues
import android.content.Intent
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.DocumentsContract
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

class MainActivity : FlutterActivity() {
    private val channelName = "com.tunetag.mp3tageditor/media_scanner"
    private val requestCodeWrite = 9401
    private val requestCodePickTree = 9402

    private var pendingWriteCallback: ((Boolean) -> Unit)? = null
    private var pendingTreePickResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).setMethodCallHandler { call, result ->
            when (call.method) {
                "scanFile" -> {
                    val path = call.argument<String>("path")
                    if (path != null) {
                        try {
                            MediaScannerConnection.scanFile(context, arrayOf(path), null, null)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("SCAN_ERROR", e.localizedMessage, null)
                        }
                    } else {
                        result.error("INVALID_PATH", "Path is null", null)
                    }
                }

                "pickSafDirectory" -> {
                    val initialPath = call.argument<String>("initialPath")
                    launchSafDirectoryPicker(initialPath, result)
                }

                "renameMediaFile" -> {
                    val oldPath = call.argument<String>("oldPath")
                    val newName = call.argument<String>("newName")
                    if (oldPath == null || newName == null) {
                        result.error("INVALID_ARGS", "oldPath and newName are required", null)
                        return@setMethodCallHandler
                    }
                    handleRenameMediaFile(oldPath, newName, result)
                }

                "batchRenameMediaFiles" -> {
                    val items = call.argument<List<Map<String, String>>>("items")
                    if (items == null) {
                        result.error("INVALID_ARGS", "items list is required", null)
                        return@setMethodCallHandler
                    }
                    handleBatchRenameMediaFiles(items, result)
                }

                "overwriteMediaFile" -> {
                    val targetPath = call.argument<String>("targetPath")
                    val sourcePath = call.argument<String>("sourcePath")
                    if (targetPath == null || sourcePath == null) {
                        result.error("INVALID_ARGS", "targetPath and sourcePath are required", null)
                        return@setMethodCallHandler
                    }
                    handleOverwriteMediaFile(targetPath, sourcePath, result)
                }

                else -> result.notImplemented()
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == requestCodeWrite) {
            val callback = pendingWriteCallback
            pendingWriteCallback = null
            callback?.invoke(resultCode == Activity.RESULT_OK)
        } else if (requestCode == requestCodePickTree) {
            val channelResult = pendingTreePickResult
            pendingTreePickResult = null
            if (channelResult == null) return

            if (resultCode != Activity.RESULT_OK || data?.data == null) {
                channelResult.success(null)
                return
            }

            val treeUri = data.data!!
            try {
                val takeFlags = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                contentResolver.takePersistableUriPermission(treeUri, takeFlags)
            } catch (_: Exception) {
                // Continue even if provider didn't support persistable flag
            }

            val resolvedPath = resolveTreeUriToFilePath(treeUri)
            if (resolvedPath != null) {
                channelResult.success(mapOf("path" to resolvedPath, "treeUri" to treeUri.toString()))
            } else {
                channelResult.success(null)
            }
        }
    }

    private fun launchSafDirectoryPicker(initialPath: String?, result: MethodChannel.Result) {
        if (pendingTreePickResult != null) {
            result.error("BUSY", "Another folder picker is already open", null)
            return
        }

        try {
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                addFlags(
                    Intent.FLAG_GRANT_READ_URI_PERMISSION or
                        Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                        Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or
                        Intent.FLAG_GRANT_PREFIX_URI_PERMISSION
                )
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    val initialUri = initialPath?.let { filePathToInitialDocumentUri(it) }
                    if (initialUri != null) {
                        putExtra(DocumentsContract.EXTRA_INITIAL_URI, initialUri)
                    }
                }
            }
            pendingTreePickResult = result
            startActivityForResult(intent, requestCodePickTree)
        } catch (e: Exception) {
            pendingTreePickResult = null
            result.error("PICKER_ERROR", e.localizedMessage, null)
        }
    }

    private fun filePathToInitialDocumentUri(path: String): Uri? {
        val primaryRoot = Environment.getExternalStorageDirectory().absolutePath.trimEnd('/')
        if (path == primaryRoot || path.startsWith("$primaryRoot/")) {
            val relative = path.removePrefix(primaryRoot).trimStart('/')
            val docId = if (relative.isEmpty()) "primary:" else "primary:$relative"
            return DocumentsContract.buildDocumentUri("com.android.externalstorage.documents", docId)
        }
        return null
    }

    private fun resolveTreeUriToFilePath(treeUri: Uri): String? {
        return try {
            val docId = DocumentsContract.getTreeDocumentId(treeUri)
            docIdToFilePath(docId)
        } catch (_: Exception) {
            null
        }
    }

    private fun docIdToFilePath(docId: String): String? {
        if (docId.startsWith("raw:")) {
            return docId.removePrefix("raw:")
        }
        val colonIndex = docId.indexOf(':')
        if (colonIndex < 0) return null

        val volumeId = docId.substring(0, colonIndex)
        val relativePath = docId.substring(colonIndex + 1).trimStart('/')

        val volumeRoot = if (volumeId == "primary") {
            Environment.getExternalStorageDirectory().absolutePath.trimEnd('/')
        } else {
            // Check app external dirs to locate real mount point for SD card / USB volume
            val matchedMount = getExternalFilesDirs(null)
                .filterNotNull()
                .mapNotNull { dir ->
                    val marker = "/Android/data/"
                    val idx = dir.absolutePath.indexOf(marker)
                    if (idx > 0) dir.absolutePath.substring(0, idx) else null
                }
                .firstOrNull { root -> File(root).name == volumeId || root.endsWith("/$volumeId") }

            matchedMount ?: "/storage/$volumeId"
        }

        return if (relativePath.isEmpty()) volumeRoot else "$volumeRoot/$relativePath"
    }

    private fun findSafDocumentUri(filePath: String): Uri? {
        val normalizedTarget = filePath.trimEnd('/')
        val persisted = contentResolver.persistedUriPermissions
            .filter { it.isReadPermission && it.isWritePermission }

        for (perm in persisted) {
            val treeUri = perm.uri
            val treeRoot = resolveTreeUriToFilePath(treeUri)?.trimEnd('/') ?: continue
            if (!normalizedTarget.startsWith("$treeRoot/")) continue

            val relative = normalizedTarget.substring(treeRoot.length + 1)
            if (relative.isEmpty()) continue

            // Fast path for ExternalStorageProvider: build document ID directly and verify existence
            try {
                val treeDocId = DocumentsContract.getTreeDocumentId(treeUri)
                val baseDocId = if (treeDocId.endsWith(":")) "$treeDocId$relative" else "$treeDocId/$relative"
                val candidateUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, baseDocId)
                if (safDocumentExists(candidateUri)) {
                    return candidateUri
                }
            } catch (_: Exception) {
            }

            // General traversal fallback for any SAF provider
            try {
                var currentDocId = DocumentsContract.getTreeDocumentId(treeUri)
                val segments = relative.split('/').filter { it.isNotEmpty() }
                var foundAll = true
                for (segment in segments) {
                    val nextDocId = findChildDocumentId(treeUri, currentDocId, segment)
                    if (nextDocId == null) {
                        foundAll = false
                        break
                    }
                    currentDocId = nextDocId
                }
                if (foundAll) {
                    return DocumentsContract.buildDocumentUriUsingTree(treeUri, currentDocId)
                }
            } catch (_: Exception) {
            }
        }
        return null
    }

    private fun safDocumentExists(docUri: Uri): Boolean {
        return try {
            contentResolver.query(
                docUri,
                arrayOf(DocumentsContract.Document.COLUMN_DOCUMENT_ID),
                null,
                null,
                null
            )?.use { it.moveToFirst() } == true
        } catch (_: Exception) {
            false
        }
    }

    private fun findChildDocumentId(treeUri: Uri, parentDocId: String, targetDisplayName: String): String? {
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, parentDocId)
        val projection = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME
        )
        contentResolver.query(childrenUri, projection, null, null, null)?.use { cursor ->
            while (cursor.moveToNext()) {
                val id = cursor.getString(0)
                val name = cursor.getString(1)
                if (name == targetDisplayName) {
                    return id
                }
            }
        }
        return null
    }

    private fun performSafRename(docUri: Uri, oldPath: String, newName: String): String? {
        val renamedUri = DocumentsContract.renameDocument(contentResolver, docUri, newName) ?: return null
        var finalName = newName
        try {
            contentResolver.query(
                renamedUri,
                arrayOf(DocumentsContract.Document.COLUMN_DISPLAY_NAME),
                null,
                null,
                null
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val queriedName = cursor.getString(0)
                    if (!queriedName.isNullOrBlank()) {
                        finalName = queriedName
                    }
                }
            }
        } catch (_: Exception) {
        }

        val finalPath = File(File(oldPath).parentFile, finalName).absolutePath
        MediaScannerConnection.scanFile(context, arrayOf(oldPath, finalPath), null, null)
        return finalPath
    }

    private fun handleRenameMediaFile(oldPath: String, newName: String, result: MethodChannel.Result) {
        Thread {
            // 1. Primary (Zero-Popup): Persistent SAF folder access
            try {
                val safUri = findSafDocumentUri(oldPath)
                if (safUri != null) {
                    val renamedPath = performSafRename(safUri, oldPath, newName)
                    if (renamedPath != null) {
                        runOnUiThread {
                            result.success(mapOf("success" to true, "newPath" to renamedPath))
                        }
                        return@Thread
                    }
                }
            } catch (_: Exception) {
                // Fall through to MediaStore fallback
            }

            // 2. Fallback: MediaStore.createWriteRequest()
            val uri = resolveMediaStoreUri(oldPath)
            if (uri == null) {
                runOnUiThread {
                    result.success(mapOf("success" to false, "error" to "File is not indexed in Android MediaStore."))
                }
                return@Thread
            }

            try {
                val updatedPath = performMediaStoreRename(uri, oldPath, newName)
                runOnUiThread {
                    if (updatedPath != null) {
                        result.success(mapOf("success" to true, "newPath" to updatedPath))
                    } else {
                        result.success(mapOf("success" to false, "error" to "MediaStore refused to rename this file."))
                    }
                }
            } catch (sec: SecurityException) {
                requestPermissionForUris(listOf(uri), sec) { granted ->
                    if (!granted) {
                        runOnUiThread {
                            result.success(mapOf("success" to false, "cancelled" to true, "error" to "Storage write permission was not granted."))
                        }
                        return@requestPermissionForUris
                    }
                    Thread {
                        try {
                            val updatedPath = performMediaStoreRename(uri, oldPath, newName)
                            runOnUiThread {
                                if (updatedPath != null) {
                                    result.success(mapOf("success" to true, "newPath" to updatedPath))
                                } else {
                                    result.success(mapOf("success" to false, "error" to "Rename failed after authorization."))
                                }
                            }
                        } catch (e: Exception) {
                            runOnUiThread {
                                result.success(mapOf("success" to false, "error" to (e.localizedMessage ?: e.toString())))
                            }
                        }
                    }.start()
                }
            } catch (e: Exception) {
                runOnUiThread {
                    result.success(mapOf("success" to false, "error" to (e.localizedMessage ?: e.toString())))
                }
            }
        }.start()
    }

    private fun handleBatchRenameMediaFiles(items: List<Map<String, String>>, result: MethodChannel.Result) {
        Thread {
            val outcomes = mutableListOf<Map<String, Any>>()
            val fallbackQueue = mutableListOf<Triple<Map<String, String>, Uri?, String>>()
            val urisNeedingAuth = mutableListOf<Uri>()

            // 1. Primary (Zero-Popup): Rename any files covered by persisted SAF folder tree first
            for (item in items) {
                val id = item["id"] ?: item["oldPath"] ?: ""
                val oldPath = item["oldPath"]
                val newName = item["newName"]
                if (oldPath == null || newName.isNullOrEmpty()) {
                    outcomes.add(mapOf("id" to id, "success" to false))
                    continue
                }

                var safHandled = false
                try {
                    val safUri = findSafDocumentUri(oldPath)
                    if (safUri != null) {
                        val renamedPath = performSafRename(safUri, oldPath, newName)
                        if (renamedPath != null) {
                            outcomes.add(mapOf("id" to id, "success" to true, "newPath" to renamedPath))
                            safHandled = true
                        }
                    }
                } catch (_: Exception) {
                }

                if (!safHandled) {
                    val mediaUri = resolveMediaStoreUri(oldPath)
                    fallbackQueue.add(Triple(item, mediaUri, oldPath))
                    if (mediaUri != null) {
                        urisNeedingAuth.add(mediaUri)
                    }
                }
            }

            if (fallbackQueue.isEmpty()) {
                runOnUiThread {
                    result.success(mapOf("success" to true, "results" to outcomes))
                }
                return@Thread
            }

            // 2. Fallback: Authorize remaining files once with MediaStore.createWriteRequest()
            val executeFallbackRenames = {
                Thread {
                    for ((item, uri, oldPath) in fallbackQueue) {
                        val id = item["id"] ?: oldPath
                        val newName = item["newName"] ?: ""
                        if (uri == null || newName.isEmpty()) {
                            outcomes.add(mapOf("id" to id, "success" to false))
                            continue
                        }
                        try {
                            val updatedPath = performMediaStoreRename(uri, oldPath, newName)
                            if (updatedPath != null) {
                                outcomes.add(mapOf("id" to id, "success" to true, "newPath" to updatedPath))
                            } else {
                                outcomes.add(mapOf("id" to id, "success" to false))
                            }
                        } catch (_: Exception) {
                            outcomes.add(mapOf("id" to id, "success" to false))
                        }
                    }
                    runOnUiThread {
                        result.success(mapOf("success" to true, "results" to outcomes))
                    }
                }.start()
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && urisNeedingAuth.isNotEmpty()) {
                requestPermissionForUris(urisNeedingAuth, null) { granted ->
                    if (!granted) {
                        for ((item, _, oldPath) in fallbackQueue) {
                            outcomes.add(mapOf("id" to (item["id"] ?: oldPath), "success" to false))
                        }
                        runOnUiThread {
                            result.success(
                                mapOf(
                                    "success" to outcomes.any { it["success"] == true },
                                    "cancelled" to outcomes.none { it["success"] == true },
                                    "results" to outcomes
                                )
                            )
                        }
                    } else {
                        executeFallbackRenames()
                    }
                }
            } else {
                executeFallbackRenames()
            }
        }.start()
    }

    private fun handleOverwriteMediaFile(targetPath: String, sourcePath: String, result: MethodChannel.Result) {
        Thread {
            // 1. Primary (Zero-Popup): Persistent SAF folder access
            try {
                val safUri = findSafDocumentUri(targetPath)
                if (safUri != null && copyFileToUri(sourcePath, safUri, targetPath)) {
                    runOnUiThread { result.success(true) }
                    return@Thread
                }
            } catch (_: Exception) {
                // Fall through to MediaStore fallback
            }

            // 2. Fallback: MediaStore.createWriteRequest()
            val uri = resolveMediaStoreUri(targetPath)
            if (uri == null) {
                runOnUiThread { result.success(false) }
                return@Thread
            }

            try {
                val copied = copyFileToUri(sourcePath, uri, targetPath)
                runOnUiThread { result.success(copied) }
            } catch (sec: SecurityException) {
                requestPermissionForUris(listOf(uri), sec) { granted ->
                    if (!granted) {
                        runOnUiThread { result.success(false) }
                        return@requestPermissionForUris
                    }
                    Thread {
                        try {
                            val copied = copyFileToUri(sourcePath, uri, targetPath)
                            runOnUiThread { result.success(copied) }
                        } catch (_: Exception) {
                            runOnUiThread { result.success(false) }
                        }
                    }.start()
                }
            } catch (_: Exception) {
                runOnUiThread { result.success(false) }
            }
        }.start()
    }

    private fun requestPermissionForUris(
        uris: List<Uri>,
        securityException: SecurityException?,
        callback: (Boolean) -> Unit
    ) {
        runOnUiThread {
            if (pendingWriteCallback != null) {
                callback(false)
                return@runOnUiThread
            }

            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    val pendingIntent = MediaStore.createWriteRequest(contentResolver, uris)
                    pendingWriteCallback = callback
                    startIntentSenderForResult(pendingIntent.intentSender, requestCodeWrite, null, 0, 0, 0)
                } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && securityException is RecoverableSecurityException) {
                    pendingWriteCallback = callback
                    startIntentSenderForResult(
                        securityException.userAction.actionIntent.intentSender,
                        requestCodeWrite,
                        null,
                        0,
                        0,
                        0
                    )
                } else {
                    callback(false)
                }
            } catch (_: Exception) {
                pendingWriteCallback = null
                callback(false)
            }
        }
    }

    private fun performMediaStoreRename(uri: Uri, oldPath: String, newName: String): String? {
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, newName)
        }
        val updatedRows = contentResolver.update(uri, values, null, null)
        if (updatedRows <= 0) return null

        val queriedPath = getPathFromUri(uri)
        val expectedPath = File(File(oldPath).parentFile, newName).absolutePath
        val finalPath = if (queriedPath != null && File(queriedPath).exists()) queriedPath else expectedPath

        MediaScannerConnection.scanFile(context, arrayOf(oldPath, finalPath), null, null)
        return finalPath
    }

    private fun copyFileToUri(sourcePath: String, uri: Uri, targetPath: String): Boolean {
        val sourceFile = File(sourcePath)
        if (!sourceFile.exists()) return false

        val pfd = contentResolver.openFileDescriptor(uri, "rw")
            ?: contentResolver.openFileDescriptor(uri, "w")
            ?: return false

        pfd.use { descriptor ->
            FileInputStream(sourceFile).use { input ->
                FileOutputStream(descriptor.fileDescriptor).use { output ->
                    output.channel.truncate(0)
                    input.copyTo(output)
                    output.fd.sync()
                }
            }
        }
        MediaScannerConnection.scanFile(context, arrayOf(targetPath), null, null)
        return true
    }

    private fun resolveMediaStoreUri(filePath: String): Uri? {
        var uri = queryMediaStoreUri(filePath)
        if (uri != null) return uri

        val latch = CountDownLatch(1)
        MediaScannerConnection.scanFile(context, arrayOf(filePath), null) { _, scannedUri ->
            if (scannedUri != null) {
                uri = scannedUri
            }
            latch.countDown()
        }
        latch.await(3, TimeUnit.SECONDS)

        return uri ?: queryMediaStoreUri(filePath)
    }

    private fun queryMediaStoreUri(filePath: String): Uri? {
        val projections = arrayOf(MediaStore.MediaColumns._ID)
        val selection = "${MediaStore.MediaColumns.DATA} = ?"
        val selectionArgs = arrayOf(filePath)

        contentResolver.query(
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
            projections,
            selection,
            selectionArgs,
            null
        )?.use { cursor ->
            if (cursor.moveToFirst()) {
                val id = cursor.getLong(0)
                return ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id)
            }
        }

        contentResolver.query(
            MediaStore.Files.getContentUri("external"),
            projections,
            selection,
            selectionArgs,
            null
        )?.use { cursor ->
            if (cursor.moveToFirst()) {
                val id = cursor.getLong(0)
                return ContentUris.withAppendedId(MediaStore.Files.getContentUri("external"), id)
            }
        }

        return null
    }

    private fun getPathFromUri(uri: Uri): String? {
        contentResolver.query(
            uri,
            arrayOf(MediaStore.MediaColumns.DATA),
            null,
            null,
            null
        )?.use { cursor ->
            if (cursor.moveToFirst()) {
                return cursor.getString(0)
            }
        }
        return null
    }
}
