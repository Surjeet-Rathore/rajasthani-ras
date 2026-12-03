package com.beone.rajasthani_ras

import android.content.ClipData
import android.content.Intent
import android.graphics.BitmapFactory
import androidx.core.content.FileProvider
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.concurrent.TimeUnit

class MainActivity : FlutterActivity() {
    private val channelName = "com.beone.rajasthani_ras/whatsapp_share"
    private val whatsappPackage = "com.whatsapp"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method != "shareImage") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }

                val path = call.argument<String>("path")
                if (path == null) {
                    result.error("invalid_image", "Image path is missing.", null)
                    return@setMethodCallHandler
                }
                shareImage(path, result)
            }
    }

    private fun shareImage(path: String, result: MethodChannel.Result) {
        try {
            packageManager.getPackageInfo(whatsappPackage, 0)
        } catch (_: Exception) {
            result.error(
                "whatsapp_not_installed",
                "WhatsApp is not installed.",
                null,
            )
            return
        }

        try {
            val source = File(path)
            if (!source.isFile) {
                throw IOException("The generated image file is missing.")
            }

            val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(source.absolutePath, options)
            if (options.outWidth != 512 || options.outHeight != 512) {
                throw IOException("The generated image is not 512 × 512 pixels.")
            }
            if (options.outMimeType != "image/png") {
                throw IOException("The generated image is not a PNG.")
            }
            val shareDirectory = File(cacheDir, "share_images")
            removeExpiredExports(shareDirectory)

            val contentUri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                source,
            )
            val sendIntent = Intent(Intent.ACTION_SEND).apply {
                type = "image/png"
                setPackage(whatsappPackage)
                putExtra(Intent.EXTRA_STREAM, contentUri)
                clipData = ClipData.newUri(contentResolver, "Shared image", contentUri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(sendIntent)
            result.success(null)
        } catch (error: Exception) {
            result.error("share_failed", error.message ?: "Could not share the image.", null)
        }
    }

    private fun removeExpiredExports(directory: File) {
        val expiration = System.currentTimeMillis() - TimeUnit.DAYS.toMillis(1)
        directory.listFiles()
            ?.filter { it.name.startsWith("share-") && it.lastModified() < expiration }
            ?.forEach { it.delete() }
    }
}
