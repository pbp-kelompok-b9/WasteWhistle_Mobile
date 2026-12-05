package com.example.wastewhistle_mobile

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    private val pickCode = 6421
    private var pending: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wastewhistle/reporting/photo")
            .setMethodCallHandler { call, result ->
                when {
                    call.method != "pick" -> result.notImplemented()
                    pending != null -> result.error("busy", "Pemilih foto masih terbuka.", null)
                    else -> {
                        pending = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "image/*"
                        }
                        try {
                            startActivityForResult(intent, pickCode)
                        } catch (e: Exception) {
                            pending = null
                            result.error("picker", "Galeri tidak tersedia.", null)
                        }
                    }
                }
            }
    }

    @Deprecated("FlutterActivity forwards platform activity results")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != pickCode) return
        val result = pending ?: return
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        Thread {
            try {
                val bytes = contentResolver.openInputStream(uri)?.use { input ->
                    val output = ByteArrayOutputStream()
                    val block = ByteArray(8192)
                    while (true) {
                        val size = input.read(block)
                        if (size < 0) break
                        require(output.size() + size <= 20 * 1024 * 1024)
                        output.write(block, 0, size)
                    }
                    output.toByteArray()
                } ?: throw IllegalArgumentException()
                runOnUiThread { result.success(bytes) }
            } catch (e: Exception) {
                runOnUiThread { result.error("photo", "Pilih gambar yang dapat dibaca, maksimal 20 MiB.", null) }
            }
        }.start()
    }
}
