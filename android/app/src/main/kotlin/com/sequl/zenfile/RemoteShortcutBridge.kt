package com.sequl.zenfile

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.Toast
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

object RemoteShortcutBridge {
    private const val CHANNEL = "com.sequl.zenfile/remote_shortcut"
    const val ACTION_OPEN_REMOTE = "com.sequl.zenfile.OPEN_REMOTE"

    @Volatile
    private var channel: MethodChannel? = null

    @Volatile
    private var pendingPayload: Map<String, String>? = null

    fun onLaunchIntent(intent: Intent?, notifyDart: Boolean) {
        if (intent == null) return
        val payload = extractPayload(intent) ?: return
        pendingPayload = payload
        if (notifyDart) {
            channel?.invokeMethod("onOpenRemoteShortcut", payload)
        }
    }

    private fun extractPayload(intent: Intent): Map<String, String>? {
        val action = intent.action
        val data: Uri? = intent.data
        var connId = intent.getStringExtra("connection_id")
            ?: intent.getStringExtra("connectionId")
            ?: intent.getStringExtra("connection_name")
            ?: intent.getStringExtra("id")
            ?: intent.getStringExtra("name")
        var remotePath = intent.getStringExtra("remote_path")
            ?: intent.getStringExtra("remotePath")
            ?: intent.getStringExtra("path")

        if (data != null && data.scheme == "zenfile" && data.host == "open_remote") {
            if (connId.isNullOrBlank()) {
                connId = data.getQueryParameter("connection_id")
                    ?: data.getQueryParameter("connectionId")
                    ?: data.getQueryParameter("id")
                    ?: data.getQueryParameter("name")
            }
            if (remotePath.isNullOrBlank()) {
                remotePath = data.getQueryParameter("remote_path")
                    ?: data.getQueryParameter("remotePath")
                    ?: data.getQueryParameter("path")
            }
        }

        if (action == ACTION_OPEN_REMOTE || !connId.isNullOrBlank()) {
            val idVal = connId?.trim() ?: return null
            if (idVal.isEmpty()) return null
            val map = mutableMapOf("connectionId" to idVal)
            if (!remotePath.isNullOrBlank()) {
                map["remotePath"] = remotePath.trim()
            }
            return map
        }
        return null
    }

    fun registerChannel(activity: Activity, messenger: BinaryMessenger) {
        val ch = MethodChannel(messenger, CHANNEL)
        channel = ch
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "getPendingRemoteShortcut" -> {
                    result.success(pendingPayload)
                }
                "consumePendingRemoteShortcut" -> {
                    pendingPayload = null
                    result.success(true)
                }
                "createPinnedShortcut" -> {
                    val connId = call.argument<String>("connectionId") ?: ""
                    val title = call.argument<String>("title") ?: "Remote Storage"
                    val remotePath = call.argument<String>("remotePath")
                    if (connId.isEmpty()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    val ok = pinShortcut(activity, connId, title, remotePath)
                    result.success(ok)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun pinShortcut(context: Context, connId: String, title: String, remotePath: String?): Boolean {
        if (!ShortcutManagerCompat.isRequestPinShortcutSupported(context)) {
            Toast.makeText(context, "Launcher does not support pinned shortcuts", Toast.LENGTH_SHORT).show()
            return false
        }
        val launchIntent = Intent(context, MainActivity::class.java).apply {
            action = ACTION_OPEN_REMOTE
            putExtra("connection_id", connId)
            if (!remotePath.isNullOrBlank()) {
                putExtra("remote_path", remotePath)
            }
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }

        val shortcutId = "zenfile_remote_${connId.hashCode()}"
        val shortcut = ShortcutInfoCompat.Builder(context, shortcutId)
            .setShortLabel(title.take(24))
            .setLongLabel(title.take(48))
            .setIcon(IconCompat.createWithResource(context, R.drawable.ic_launcher_blue_gold))
            .setIntent(launchIntent)
            .build()

        return ShortcutManagerCompat.requestPinShortcut(context, shortcut, null)
    }
}