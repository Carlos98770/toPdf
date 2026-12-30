package com.example.to_pdf

import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "to_pdf/content_uri")
            .setMethodCallHandler { call, result ->
                if (call.method != "copyToCache") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }

                val rawUri = call.argument<String>("uri")
                if (rawUri.isNullOrBlank()) {
                    result.error("INVALID_URI", "A URI do documento está vazia.", null)
                    return@setMethodCallHandler
                }

                try {
                    val uri = Uri.parse(rawUri)
                    val fileName = call.argument<String>("fileName")
                        ?.replace(Regex("[^A-Za-z0-9._-]"), "_")
                        ?: "scan_${System.currentTimeMillis()}.pdf"
                    val destination = File(cacheDir, fileName)
                    val input = contentResolver.openInputStream(uri)
                        ?: throw IllegalStateException("Não foi possível abrir o PDF digitalizado.")

                    input.use { source ->
                        destination.outputStream().use { output -> source.copyTo(output) }
                    }
                    result.success(destination.absolutePath)
                } catch (error: Exception) {
                    result.error("COPY_FAILED", error.message, null)
                }
            }
    }
}
