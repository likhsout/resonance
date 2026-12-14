package com.resonance.player.resonance

import android.app.Activity
import android.content.ContentUris
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.provider.MediaStore
import com.ryanheise.audioservice.AudioServiceFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceFragmentActivity() {
    companion object {
        private const val MEDIA_DELETE_CHANNEL = "com.resonance.player.resonance/media_delete"
        private const val REQ_DELETE_MEDIA = 4109
    }

    private var pendingDeleteResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Ensure small notification icon uses the monochrome vector icon,
        // preventing Android from displaying a solid square adaptive launcher icon.
        val prefs = applicationContext.getSharedPreferences("audio_service_preferences", Context.MODE_PRIVATE)
        prefs.edit().putString("androidNotificationIcon", "drawable/ic_music_notification").apply()

        prefs.registerOnSharedPreferenceChangeListener { sp, key ->
            if (key == "androidNotificationIcon" && sp.getString(key, null) == "mipmap/ic_launcher") {
                sp.edit().putString("androidNotificationIcon", "drawable/ic_music_notification").apply()
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, MEDIA_DELETE_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "deleteAudioTrack") {
                    val id = (call.arguments as? Map<*, *>)?.get("id")?.toString()?.toLongOrNull()
                    if (id == null || id <= 0L) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                        try {
                            val uri = ContentUris.withAppendedId(
                                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
                                id
                            )
                            val pendingIntent = MediaStore.createDeleteRequest(
                                contentResolver,
                                listOf(uri)
                            )
                            pendingDeleteResult?.success(false)
                            pendingDeleteResult = result
                            startIntentSenderForResult(
                                pendingIntent.intentSender,
                                REQ_DELETE_MEDIA,
                                null,
                                0,
                                0,
                                0
                            )
                        } catch (e: Exception) {
                            pendingDeleteResult = null
                            result.error("DELETE_FAILED", e.message, null)
                        }
                    } else {
                        result.success(false)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_DELETE_MEDIA) {
            pendingDeleteResult?.success(resultCode == Activity.RESULT_OK)
            pendingDeleteResult = null
        }
    }
}
