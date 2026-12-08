package com.sequl.zenfile

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.net.InetSocketAddress
import java.net.NetworkInterface
import java.net.Proxy
import java.net.Socket
import java.net.URL
import java.util.concurrent.Executors

object NativeTransferHelper {
    private const val CHANNEL = "com.sequl.zenfile/native_transfer"
    private val executor = Executors.newCachedThreadPool()

    /// MethodChannel.Result 必须在**平台主线程**上调用（官方约束，后台线程调用
    /// 行为未定义）。探测在 worker 线程跑，结果经 mainHandler 切回主线程再回包。
    private val mainHandler = android.os.Handler(android.os.Looper.getMainLooper())

    fun register(context: Context, flutterEngine: FlutterEngine) {
        val appContext = context.applicationContext
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "pingHttpUrl" -> {
                    val urlStr = call.argument<String>("url") ?: ""
                    val proxyHost = call.argument<String>("proxyHost")
                    val proxyPort = call.argument<Int>("proxyPort") ?: 1080
                    val timeoutMs = call.argument<Int>("timeoutMs") ?: 1600
                    executor.execute {
                        val ok = pingUrl(urlStr, proxyHost, proxyPort, timeoutMs)
                        mainHandler.post { result.success(ok) }
                    }
                }
                "isVpnActive" -> {
                    result.success(checkVpnActive(appContext))
                }
                "hasPhysicalLan" -> {
                    result.success(findPhysicalLanNetwork(appContext) != null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun checkVpnActive(context: Context): Boolean {
        return try {
            val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                for (net in cm.allNetworks) {
                    val caps = cm.getNetworkCapabilities(net)
                    if (caps != null && caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) {
                        return true
                    }
                }
            }
            val ifaces = NetworkInterface.getNetworkInterfaces() ?: return false
            for (iface in ifaces) {
                if (!iface.isUp || iface.isLoopback) continue
                val name = iface.name.lowercase()
                if (name.startsWith("tun") || name.startsWith("ppp") || name.startsWith("wg")) {
                    return true
                }
            }
            false
        } catch (_: Exception) {
            false
        }
    }

    /// 物理局域网检测：仅认 Wi-Fi / 以太网传输（排除 TRANSPORT_VPN）。
    ///
    /// 蜂窝数据 + 系统 VPN 场景下，NetworkInterface.list() 能看到 VPN 隧道
    /// 内网段（tun0 的 10.x / Tailscale 的 100.64.x CGNAT），Dart 侧按
    /// 「存在内网 IP」判定会有直连假阳性（绿色 LAN 徽标 + 白等 LAN 探测
    /// 超时）。此处经 ConnectivityManager 校验**物理**传输层，VPN 隧道
    /// 一律排除，供 Dart 侧 probe 前快速短路。
    private fun findPhysicalLanNetwork(context: Context): android.net.Network? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return null
        return try {
            val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            for (net in cm.allNetworks) {
                val caps = cm.getNetworkCapabilities(net) ?: continue
                if (caps.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) continue
                if (caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) ||
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET)
                ) {
                    return net
                }
            }
            null
        } catch (_: Exception) {
            null
        }
    }

    /// 路由可达性探测：TCP connect 成功即视为可达。
    ///
    /// 不做「写 OPTIONS 再等读」的协议级验证 —— SMB(445) 等服务端是
    /// 「先等客户端开口」的协议，write 后 read 会一直挂到 soTimeout，
    /// 导致 SMB 双路由的 LAN 探测永远假阴性、一直被切到备用路。
    /// TCP 三次握手成功本身就已证明「主机在线 + 端口开放」，对路由选择足够。
    private fun pingUrl(urlStr: String, proxyHost: String?, proxyPort: Int, timeoutMs: Int): Boolean {
        if (urlStr.isEmpty()) return false
        var socket: Socket? = null
        return try {
            val url = URL(urlStr)
            val host = url.host
            val port = if (url.port != -1) url.port else if (url.protocol == "https") 443 else 80
            val proxy = if (!proxyHost.isNullOrEmpty()) {
                Proxy(Proxy.Type.SOCKS, InetSocketAddress(proxyHost, proxyPort))
            } else {
                Proxy.NO_PROXY
            }
            socket = Socket(proxy)
            socket.connect(InetSocketAddress(host, port), timeoutMs)
            true
        } catch (_: Exception) {
            false
        } finally {
            try { socket?.close() } catch (_: Exception) {}
        }
    }
}