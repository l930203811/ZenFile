package com.sequl.zenfile

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import android.net.Uri
import android.webkit.MimeTypeMap
import androidx.core.content.FileProvider
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/// 原生分享通道：修复 vivo（OriginOS 智慧小窗）等中间层转发分享 Intent 后
/// 目标应用丢失 content URI 读取授权的问题。
///
/// 根因（用户反馈：iQOO 小窗分享到 QQ 选好友时发送失败，后表现为选好友页黑屏）：
/// share_plus 12.0.2 的 Share.kt 只设置 EXTRA_STREAM 并逐包 grantUriPermission，
/// **不设置 ClipData**。vivo 智慧小窗把分享 Intent 转发给 QQ/微信时由中间层
/// 重新构建 Intent，逐包授权不会随之复制 —— 目标应用拿不到文件内容，表现为
/// 发送静默失败或会话选择界面渲染异常（黑屏）。
///
/// 修复（2026-12-08 与开发者确认的方案①）：自写 ACTION_SEND(_MULTIPLE)，除
/// FLAG_GRANT_READ_URI_PERMISSION 外同时设置 **ClipData** —— Android 系统对
/// chooser 及转发链路会按 ClipData 携带的 URI 自动重新授权目标包读取权限，
/// 授权随 ClipData 传播不会丢（这是官方文档给出的多 URI 授权标准做法）。
object ShareHelper {
    private const val CHANNEL = "com.sequl.zenfile/share"

    fun register(activity: Activity, flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "shareFiles" -> {
                    val paths = call.argument<List<String>>("paths") ?: emptyList()
                    val text = call.argument<String?>("text")
                    try {
                        shareFiles(activity, paths, text)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("share_failed", e.message ?: e.toString(), null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    /// 按 Android 分享惯例构造并发送分享 Intent。
    ///
    /// - 单文件走 ACTION_SEND、多文件走 ACTION_SEND_MULTIPLE；
    /// - mime 由扩展名推断后归并：全同 → 具体 mime；主类型一致 → 主类型/*；否则 */*；
    /// - 文件必须真实存在（Dart 侧已过滤，这里再兜一层）。
    private fun shareFiles(activity: Activity, paths: List<String>, text: String?) {
        val uris = ArrayList<Uri>()
        val mimeTypes = ArrayList<String>()
        for (path in paths) {
            val file = File(path)
            if (!file.exists() || !file.isFile) continue
            uris.add(
                FileProvider.getUriForFile(
                    activity,
                    "${activity.packageName}.fileprovider",
                    file,
                ),
            )
            mimeTypes.add(guessMimeType(file.name))
        }
        if (uris.isEmpty()) throw IllegalArgumentException("no shareable files")

        val multiple = uris.size > 1
        val intent = Intent(
            if (multiple) Intent.ACTION_SEND_MULTIPLE else Intent.ACTION_SEND,
        ).apply {
            this.type = mergeMimeType(mimeTypes)
            if (multiple) {
                putParcelableArrayListExtra(Intent.EXTRA_STREAM, uris)
            } else {
                putExtra(Intent.EXTRA_STREAM, uris[0])
            }
            if (!text.isNullOrEmpty()) putExtra(Intent.EXTRA_TEXT, text)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            // ── 双保险核心 ──
            // ClipData 携带全部 stream URI：startActivity 时系统按 ClipData 自动
            // 授予目标包读取权限；chooser / OEM 中间层（vivo 智慧小窗）转发时
            // ClipData 原样传递，授权语义随之复制，不再依赖逐包授权。
            val clip = ClipData.newRawUri("zenfile_share", uris[0])
            for (i in 1 until uris.size) {
                clip.addItem(ClipData.Item(uris[i]))
            }
            clipData = clip
        }
        activity.startActivity(Intent.createChooser(intent, null))
    }

    /// 扩展名 → mime（MimeTypeMap 覆盖不到的常用格式手动补齐）。
    private fun guessMimeType(name: String): String {
        val ext = name.substringAfterLast('.', "").lowercase()
        if (ext.isEmpty()) return "*/*"
        MimeTypeMap.getSingleton().getMimeTypeFromExtension(ext)?.let { return it }
        return when (ext) {
            "apk" -> "application/vnd.android.package-archive"
            "7z" -> "application/x-7z-compressed"
            "rar" -> "application/x-rar-compressed"
            "mkv" -> "video/x-matroska"
            "flac" -> "audio/flac"
            "opus" -> "audio/ogg"
            "md", "log", "lrc" -> "text/plain"
            else -> "*/*"
        }
    }

    /// mime 归并：全同 → 具体 mime；主类型一致 → 主类型/*；否则 */*。
    private fun mergeMimeType(mimes: List<String>): String {
        val distinct = mimes.toSet()
        if (distinct.size == 1) return distinct.first()
        val groups = distinct.map { it.substringBefore('/') }.toSet()
        return if (groups.size == 1) "${groups.first()}/*" else "*/*"
    }
}
