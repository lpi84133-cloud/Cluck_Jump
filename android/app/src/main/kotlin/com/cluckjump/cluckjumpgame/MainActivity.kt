package com.cluckjump.cluckjumpgame

import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// ============================================================
// MainActivity — WebView file-upload bridge
// ============================================================
// The gray-flow WebView needs to satisfy `<input type="file">` without
// pulling in the `file_picker` plugin (which is Kotlin-only from 10.x
// and clashes with Flutter's built-in KGP — see gray_part_pitfalls.md §1).
//
// Instead we bridge over a MethodChannel: PortalBarn calls "pick",
// this Activity launches the OS chooser, and returns the picked
// content:// URIs back. Camera + gallery are both offered by
// `ACTION_GET_CONTENT` chooser.
//
// [FINGERPRINT] The `channelName` string appears in the compiled Dart
// AND Kotlin binaries. Rename per project atomically with the
// `MethodChannel(...)` literal in `lib/barn/portal_barn.dart`.
// ============================================================
class MainActivity : FlutterActivity() {
    // Cluck-Jump-unique channel name. Keep in sync with PortalBarn.
    private val channelName = "coop/pick"
    private val pickCode = 0x7C11
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "pick") {
                    val multiple = call.argument<Boolean>("multiple") ?: false
                    val mimes = call.argument<List<String>>("mimeTypes") ?: emptyList()
                    startChooser(multiple, mimes, result)
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun startChooser(
        multiple: Boolean,
        mimes: List<String>,
        result: MethodChannel.Result,
    ) {
        // Resolve any abandoned request before starting a new one.
        pendingResult?.success(emptyList<String>())
        pendingResult = result

        val valid = mimes.filter { it.contains("/") }
        val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            putExtra(Intent.EXTRA_ALLOW_MULTIPLE, multiple)
            when {
                valid.isEmpty() -> type = "*/*"
                valid.size == 1 -> type = valid[0]
                else -> {
                    type = "*/*"
                    putExtra(Intent.EXTRA_MIME_TYPES, valid.toTypedArray())
                }
            }
        }

        try {
            startActivityForResult(Intent.createChooser(intent, null), pickCode)
        } catch (e: Exception) {
            pendingResult = null
            result.success(emptyList<String>())
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != pickCode) return

        val result = pendingResult
        pendingResult = null
        if (result == null) return

        if (resultCode != Activity.RESULT_OK || data == null) {
            result.success(emptyList<String>())
            return
        }

        val uris = ArrayList<String>()
        val clip = data.clipData
        if (clip != null) {
            for (i in 0 until clip.itemCount) {
                uris.add(clip.getItemAt(i).uri.toString())
            }
        } else {
            data.data?.let { uris.add(it.toString()) }
        }
        result.success(uris)
    }
}
