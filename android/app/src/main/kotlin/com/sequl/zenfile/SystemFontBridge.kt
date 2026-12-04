package com.sequl.zenfile

import android.content.Context
import android.graphics.Typeface
import android.os.Build
import android.util.Log
import android.util.Xml
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.xmlpull.v1.XmlPullParser
import java.io.File
import java.io.FileInputStream

/**
 * 读取「系统当前使用的字体」文件路径，供 Dart 侧用 FontLoader 注册。
 *
 * 背景：Flutter 用 Skia/Impeller 渲染文字，不走 Android 的 Typeface 系统，
 * 所以用户在系统设置 / 主题里更换的字体对 Flutter 无效，只会用出厂默认
 * （Roboto / Noto）——这正是「跟随系统字体」只跟到出厂默认的原因。
 *
 * 方案：拿到系统当前字体的 .ttf/.otf 路径，Dart 读字节注册为自定义 family，
 * 主题指向该 family，即可真正跟随系统主题字体。
 *
 * 探测链路（按优先级）：
 * 1. ROM 系统属性（华为 / 荣耀 / vivo / OPPO / 小米常见键名）；
 * 2. Typeface 实例/静态表反射出的当前 family 名；
 * 3. Android 12+ FontManagerService（支持 /data/fonts 动态主题字体）；
 * 4. 各分区静态字体配置：/product/etc/fonts_customization.xml、
 *    /system/etc/fonts.xml、/system/etc/fonts_vivo.xml、/data/fonts/fonts.xml 等；
 * 5. 最后才回退静态默认字体，避免华为机误判成「只跟出厂字体」。
 *
 * 另提供 [resolveFactoryCjkFont]：固定出厂 CJK 字体，作为应用内字体的显式
 * fallback，防止 vivo 把 sans-serif 也替换成主题字体后中文仍跟着主题变。
 *
 * 任何失败都返回 null，Dart 侧回退到系统默认字体（不会崩）。
 */
object SystemFontBridge {
    private const val CHANNEL = "com.sequl.zenfile/system_font"
    private const val TAG = "SystemFontBridge"

    private enum class SearchMode(val endTag: String, val files: List<String>) {
        PRODUCT(
            "fonts-modification",
            listOf(
                "/product/etc/fonts_customization.xml",
                "/vendor/etc/fonts_customization.xml",
                "/odm/etc/fonts_customization.xml",
            ),
        ),
        SYSTEM(
            "familyset",
            listOf("/system/etc/fonts.xml", "/product/etc/fonts.xml"),
        ),
        VIVO(
            "familyset",
            listOf("/system/etc/fonts_vivo.xml", "/vendor/etc/fonts_vivo.xml"),
        ),
        MIUI(
            "familyset",
            listOf("/system/etc/fonts_miui.xml", "/product/etc/fonts_miui.xml"),
        ),
        DATA(
            "familyset",
            listOf("/data/fonts/fonts.xml", "/data/fonts/font_fallback.xml"),
        ),
    }

    private data class RecurRes(val font: String?, val needResearch: Boolean = true)

    private val fontDirs = listOf(
        "/system/fonts",
        "/product/fonts",
        "/vendor/fonts",
        "/odm/fonts",
        "/data/fonts/files",
    )

    fun register(messenger: BinaryMessenger, context: Context) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call: MethodCall, result: MethodChannel.Result ->
            when (call.method) {
                "getFontPath" -> result.success(resolveCurrentFont(context))
                "getFontPaths" -> result.success(
                    mapOf<String, String?>(
                        "system" to resolveCurrentFont(context),
                        "cjkFallback" to resolveFactoryCjkFont(),
                    ),
                )
                else -> result.notImplemented()
            }
        }
    }

    // ---------------------------------------------------------------------
    // 当前系统主题字体
    // ---------------------------------------------------------------------

    private fun resolveCurrentFont(context: Context): String? {
        val candidates = LinkedHashSet<String>()
        candidates.addAll(propertyCandidates())
        candidates.addAll(typefaceFamilyNames())
        configBodyFamilyName(context)?.let { candidates.add(it) }
        // 常见别名兜底；放在最后，避免盖掉更精确的 ROM family 名。
        candidates.addAll(listOf("sans-serif", "body", "sans-serif-medium"))

        for (candidate in candidates) {
            val trimmed = candidate.trim()
            if (trimmed.isEmpty()) continue
            Log.d(TAG, "try candidate: $trimmed")
            val path = resolveCandidate(trimmed)
            if (path != null) {
                Log.i(TAG, "resolved current font: $path (from $trimmed)")
                return path
            }
        }

        // 静态配置默认字体：只有上面都拿不到主题字体时才使用。
        recursiveFontSearch(SearchMode.SYSTEM, null)?.let { name ->
            val path = resolveFileName(name)
            if (path != null) {
                Log.w(TAG, "fallback to static default font: $path")
                return path
            }
        }
        return null
    }

    /** 属性可能是完整路径 / 文件名 / family 名 / 别名，统一走这里解析。 */
    private fun resolveCandidate(candidate: String): String? {
        if (candidate.startsWith("/")) {
            return if (File(candidate).exists()) candidate else null
        }
        resolveFileName(candidate)?.let { return it }

        fontManagerPath(candidate)?.let { return it }

        for (mode in listOf(SearchMode.PRODUCT, SearchMode.SYSTEM, SearchMode.VIVO, SearchMode.MIUI, SearchMode.DATA)) {
            val found = recursiveFontSearch(mode, candidate)
            if (!found.isNullOrEmpty()) {
                resolveFileName(found)?.let { return it }
            }
        }
        return null
    }

    private fun resolveFileName(name: String): String? {
        for (dir in fontDirs) {
            val file = File(dir, name)
            if (file.exists()) return file.absolutePath
        }
        // 配置里偶尔写的是带目录的相对路径。
        if (name.contains("/")) {
            val file = File(name)
            if (file.exists()) return file.absolutePath
        }
        return null
    }

    /** 反射读取常见 ROM 字体属性；值可能是路径、文件名或 family 名。 */
    private fun propertyCandidates(): List<String> {
        val keys = listOf(
            "ro.sys.font.family", "persist.sys.font", "sys.font.family",
            "ro.config.font", "ro.config.fontfamily", "ro.product.font",
            "vendor.sys.font.family", "persist.sys.font.family", "persist.sys.font.path",
            // 华为 / 荣耀
            "ro.config.hw_font", "persist.hw.font.family", "ro.huawei.font.family",
            "sys.hw.font", "persist.sys.hw.font", "ro.config.hw_font_family",
            // vivo / OPPO / 小米
            "ro.vivo.font.family", "persist.vivo.font.family",
            "ro.oppo.font.family", "persist.oppo.font.family",
            "ro.miui.font.family", "persist.miui.font.family",
        )
        val out = LinkedHashSet<String>()
        for (key in keys) {
            val value = systemProperty(key) ?: continue
            // 有的 ROM 写成 "fontName|fontFile" 或逗号分隔。
            value.split('|', ',', ';').map { it.trim() }.filter { it.isNotEmpty() }.forEach { out.add(it) }
        }
        return out.toList()
    }

    private fun systemProperty(key: String): String? {
        return try {
            val cls = Class.forName("android.os.SystemProperties")
            val get = cls.getDeclaredMethod("get", String::class.java)
            get.isAccessible = true
            get.invoke(null, key) as? String
        } catch (_: Exception) {
            null
        }
    }

    /** 从 Typeface.DEFAULT 反射出当前正在用的 family 名（兼容 Android 12 以下）。 */
    private fun typefaceFamilyNames(): List<String> {
        val out = LinkedHashSet<String>()
        if (Build.VERSION.SDK_INT >= 34) {
            try {
                Typeface.DEFAULT.systemFontFamilyName?.toString()?.let { out.add(it) }
            } catch (e: Exception) {
                Log.w(TAG, "API34 systemFontFamilyName failed: ${e.message}")
            }
        }
        for (fieldName in listOf("mFamilyName", "mSystemFontFamilyName", "mFontFamilyName", "mFamily")) {
            try {
                val field = Typeface::class.java.getDeclaredField(fieldName)
                field.isAccessible = true
                when (val value = field.get(Typeface.DEFAULT)) {
                    is CharSequence -> out.add(value.toString())
                    is String -> out.add(value)
                }
            } catch (_: Exception) {
            }
        }
        // sSystemFontMap 的 key 是 family 名；找出 value 与 DEFAULT 同一个 native 实例的项。
        try {
            val field = Typeface::class.java.getDeclaredField("sSystemFontMap")
            field.isAccessible = true
            val map = field.get(null) as? Map<*, *> ?: emptyMap<Any?, Any?>()
            val defaultNative = nativeInstance(Typeface.DEFAULT)
            for ((key, value) in map) {
                val same = value === Typeface.DEFAULT ||
                    value === Typeface.DEFAULT_BOLD ||
                    (defaultNative != null && nativeInstance(value as? Typeface) == defaultNative)
                if (same && key != null) out.add(key.toString())
            }
        } catch (_: Exception) {
        }
        return out.toList()
    }

    private fun nativeInstance(typeface: Typeface?): Long? {
        if (typeface == null) return null
        for (fieldName in listOf("native_instance", "mNativeInstance")) {
            try {
                val field = Typeface::class.java.getDeclaredField(fieldName)
                field.isAccessible = true
                return when (val value = field.get(typeface)) {
                    is Number -> value.toLong()
                    else -> null
                }
            } catch (_: Exception) {
            }
        }
        return null
    }

    /** config_bodyFontFamily 通常是 sans-serif，但部分 ROM 会指向自定义 family。 */
    private fun configBodyFamilyName(context: Context): String? {
        return try {
            val cls = Class.forName("com.android.internal.R\$string")
            val field = cls.getDeclaredField("config_bodyFontFamily")
            field.isAccessible = true
            val id = field.get(null) as? Int ?: return null
            val name = context.resources.getString(id).trim()
            name.ifEmpty { null }
        } catch (_: Exception) {
            null
        }
    }

    /**
     * Android 12+ FontManagerService：动态安装的主题字体不写在 fonts.xml，
     * 只能从 FontManager / Font 对象反射出真实文件路径。
     */
    private fun fontManagerPath(familyName: String?): String? {
        try {
            val cls = Class.forName("android.graphics.fonts.FontManager")
            val getInstance = cls.getDeclaredMethod("getInstance")
            getInstance.isAccessible = true
            val manager = getInstance.invoke(null) ?: return null

            if (!familyName.isNullOrEmpty()) {
                for (methodName in listOf("getSystemFontFamily", "getFontFamily")) {
                    try {
                        val method = cls.getDeclaredMethod(methodName, String::class.java)
                        method.isAccessible = true
                        val family = method.invoke(manager, familyName)
                        val path = pathFromFontFamily(family)
                        if (!path.isNullOrEmpty()) return path
                    } catch (_: Exception) {
                    }
                }
            }

            try {
                val method = cls.getDeclaredMethod("getFamilies")
                method.isAccessible = true
                val families = method.invoke(manager) as? Iterable<*> ?: return null
                for (family in families) {
                    val name = familyNameOf(family)
                    if (!familyName.isNullOrEmpty()) {
                        if (name != familyName) continue
                    } else if (name != "sans-serif" && name != "body") {
                        continue
                    }
                    val path = pathFromFontFamily(family)
                    if (!path.isNullOrEmpty()) return path
                }
            } catch (_: Exception) {
            }
        } catch (_: Exception) {
        }
        return null
    }

    private fun familyNameOf(family: Any?): String? {
        if (family == null) return null
        return try {
            val method = family.javaClass.getDeclaredMethod("getName")
            method.isAccessible = true
            method.invoke(family) as? String
        } catch (_: Exception) {
            null
        }
    }

    private fun pathFromFontFamily(family: Any?): String? {
        if (family == null) return null
        val getFont = try {
            val method = family.javaClass.getDeclaredMethod("getFont", Int::class.javaPrimitiveType)
            method.isAccessible = true
            method
        } catch (_: Exception) {
            return null
        }
        for (index in 0 until 8) {
            val font = try {
                getFont.invoke(family, index)
            } catch (_: Exception) {
                break
            } ?: break
            for (methodName in listOf("getFile", "getPath", "getOriginalPath")) {
                try {
                    val method = font.javaClass.getDeclaredMethod(methodName)
                    method.isAccessible = true
                    when (val value = method.invoke(font)) {
                        is File -> if (value.exists()) return value.absolutePath
                        is CharSequence -> {
                            val path = value.toString()
                            if (path.isNotEmpty() && File(path).exists()) return path
                        }
                    }
                } catch (_: Exception) {
                }
            }
        }
        return null
    }

    // ---------------------------------------------------------------------
    // 固定出厂 CJK fallback
    // ---------------------------------------------------------------------

    /** 不跟随主题、不随 ROM 改写的出厂 CJK 字体，作为应用内字体的显式 fallback。 */
    private fun resolveFactoryCjkFont(): String? {
        val candidates = listOf(
            "/system/fonts/DroidSansFallback.ttf",
            "/system/fonts/DroidSansFallbackExt.ttf",
            "/system/fonts/NotoSansCJKsc-Regular.otf",
            "/system/fonts/NotoSansCJK-Regular.ttc",
            "/system/fonts/NotoSansCJKsc-VF.ttf",
            "/system/fonts/NotoSansSC-Regular.ttf",
            "/product/fonts/DroidSansFallback.ttf",
            "/product/fonts/NotoSansCJKsc-Regular.otf",
            "/product/fonts/NotoSansCJK-Regular.ttc",
            "/vendor/fonts/NotoSansCJK-Regular.ttc",
        )
        return candidates.firstOrNull { File(it).exists() }
    }

    // ---------------------------------------------------------------------
    // 字体配置 XML 解析（别名可能多级跳转）
    // ---------------------------------------------------------------------

    private fun recursiveFontSearch(mode: SearchMode, fontName: String?): String? {
        var res = RecurRes(fontName, needResearch = true)
        var guard = 0
        while (res.needResearch && guard++ < 16) {
            res = fontSearch(mode, res.font)
        }
        return res.font
    }

    private fun fontSearch(mode: SearchMode, fontName: String?): RecurRes {
        for (path in mode.files) {
            val file = File(path)
            if (!file.exists()) continue
            try {
                FileInputStream(file).use { stream ->
                    val parser = Xml.newPullParser()
                    parser.setFeature(XmlPullParser.FEATURE_PROCESS_NAMESPACES, false)
                    parser.setInput(stream, null)
                    parser.nextTag()
                    val res = fontsParser(parser, mode.endTag, fontName)
                    if (!res.font.isNullOrEmpty()) return res
                }
            } catch (e: Exception) {
                Log.w(TAG, "parse $path failed: ${e.message}")
            }
        }
        return RecurRes(null, needResearch = false)
    }

    private fun fontsParser(parser: XmlPullParser, endTag: String, fontName: String?): RecurRes {
        var rightFamily = false
        var guard = 0
        while (guard++ < 20000) {
            val eventType = try {
                parser.next()
            } catch (_: Exception) {
                return RecurRes(null, needResearch = false)
            }
            if (eventType == XmlPullParser.END_DOCUMENT) return RecurRes(null, needResearch = false)
            if (eventType != XmlPullParser.START_TAG && eventType != XmlPullParser.END_TAG) continue
            val name = parser.name ?: continue

            if (fontName != null && name == "alias" && eventType == XmlPullParser.START_TAG &&
                fontName == parser.getAttributeValue(null, "name")
            ) {
                val actual = parser.getAttributeValue(null, "to")
                if (!actual.isNullOrEmpty()) return RecurRes(actual, needResearch = true)
            } else if (fontName != null && name == "family" && eventType == XmlPullParser.START_TAG &&
                fontName == parser.getAttributeValue(null, "name")
            ) {
                rightFamily = true
            } else if (rightFamily && name == "family" && eventType == XmlPullParser.END_TAG) {
                rightFamily = false
            } else if ((fontName != null && rightFamily || fontName == null) &&
                name == "font" && eventType == XmlPullParser.START_TAG &&
                parser.getAttributeValue(null, "style") in listOf(null, "normal") &&
                (fontName != null || parser.getAttributeValue(null, "weight") == "400")
            ) {
                parser.next()
                val text = parser.text?.trim()
                if (!text.isNullOrEmpty()) return RecurRes(text, needResearch = false)
            } else if (name == endTag && eventType == XmlPullParser.END_TAG) {
                return RecurRes(null, needResearch = false)
            }
        }
        return RecurRes(null, needResearch = false)
    }
}
