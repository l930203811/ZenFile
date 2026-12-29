package com.sequl.zenfile

import android.util.Log
import com.hierynomus.msdtyp.AccessMask
import com.hierynomus.msfscc.fileinformation.FileIdBothDirectoryInformation
import com.hierynomus.msfscc.fileinformation.FileStandardInformation
import com.hierynomus.mssmb2.SMB2CreateDisposition
import com.hierynomus.mssmb2.SMB2CreateOptions
import com.hierynomus.mssmb2.SMB2Dialect
import com.hierynomus.mssmb2.SMB2ImpersonationLevel
import com.hierynomus.mssmb2.SMB2ShareAccess
import com.hierynomus.mssmb2.SMBApiException
import com.hierynomus.mssmb2.messages.SMB2ReadResponse
import com.hierynomus.smbj.SMBClient
import com.hierynomus.smbj.SmbConfig
import com.hierynomus.smbj.auth.AuthenticationContext
import com.hierynomus.smbj.connection.Connection
import com.hierynomus.smbj.common.SMBRuntimeException
import com.hierynomus.smbj.session.Session
import com.hierynomus.smbj.share.DiskShare
import com.hierynomus.smbj.share.File
import com.hierynomus.smbj.share.NamedPipe
import com.hierynomus.smbj.share.PipeShare
import com.rapid7.client.dcerpc.io.PacketInput
import com.rapid7.client.dcerpc.mssrvs.ServerService
import com.rapid7.client.dcerpc.mssrvs.messages.NetrShareEnumRequest
import com.rapid7.client.dcerpc.mssrvs.messages.NetrShareEnumResponse
import com.rapid7.client.dcerpc.mssrvs.objects.ShareEnumStruct
import com.rapid7.client.dcerpc.mssrvs.objects.ShareInfo1
import com.rapid7.client.dcerpc.mssrvs.objects.ShareInfoContainer
import com.rapid7.client.dcerpc.transport.SMBTransportFactories
import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.EnumSet
import java.util.UUID
import java.lang.reflect.Method
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import java.util.concurrent.Future
import java.util.concurrent.TimeUnit

/**
 * smbj 的 [com.hierynomus.smbj.share.File.readAsync] 是**包私有**方法，本应用不在该包内，
 * 无法直接调用。它是 smbj 内部实现 SMB2「多请求在途读」（流水线化）的入口，而公有无异步读 API，
 * 因此这里用反射调用它来解锁下载侧流水线，把飞牛 NAS 等场景下 SMB 下载从单飞 30-40MB/s 提升到满速。
 * 通过 ProGuard 规则（-keep）保证 release 混淆后方法名不被改掉。
 */
private val smbReadAsyncMethod: Method by lazy {
    var c: Class<*>? = com.hierynomus.smbj.share.File::class.java
    while (c != null) {
        try {
            // 必须用基本类型 long.class / int.class 才能匹配 readAsync(long, int) 签名；
            // 用装箱类型（javaObjectType）会匹配不到，导致运行时 NoSuchMethodException。
            return@lazy c.getDeclaredMethod(
                "readAsync",
                Long::class.javaPrimitiveType,
                Int::class.javaPrimitiveType
            ).also { it.isAccessible = true }
        } catch (_: NoSuchMethodException) {
            c = c.superclass
        }
    }
    throw NoSuchMethodException("com.hierynomus.smbj.share.File#readAsync(long,int) not found")
}

@Suppress("UNCHECKED_CAST")
private fun smbFileReadAsync(
    file: com.hierynomus.smbj.share.File,
    offset: Long,
    length: Int
): Future<com.hierynomus.mssmb2.messages.SMB2ReadResponse> {
    return smbReadAsyncMethod.invoke(file, offset, length)
        as Future<com.hierynomus.mssmb2.messages.SMB2ReadResponse>
}

/**
 * Native SMB client backed by smbj. Exposes a small set of operations that are
 * dispatched from [MainActivity] through the `com.sequl.zenfile/smb` MethodChannel.
 *
 * Each session is identified by a UUID and holds the underlying [SMBClient],
 * [Connection], [Session] and a cache of connected [DiskShare] instances keyed
 * by share name. Paths coming from Dart use forward slashes and are translated
 * to backslash-separated paths before being handed to smbj.
 */
class SmbService {

    private class SmbSessionEntry(
        val client: SMBClient,
        // connection/session 用 var：传输中断线（Broken pipe / Connection reset）
        // 后 reconnectSession() 会重建并原地替换，Dart 侧 sessionId 保持不变。
        @Volatile var connection: Connection,
        @Volatile var session: Session,
        val username: String,
        val host: String,
        val port: Int,
        // 认证上下文原样保留，重连时直接复用（密码已在本进程内存中，
        // 与 Session 持有的凭据生命周期一致，不新增攻击面）。
        val auth: AuthenticationContext,
        val shares: ConcurrentHashMap<String, DiskShare> = ConcurrentHashMap(),
        @Volatile var cachedShares: List<Map<String, Any>>? = null,
        @Volatile var sharesCacheTimeMs: Long = 0L,
        // 共享枚举的取证信息（2026-11-04，issue #55）。
        // 此前三级降级的失败原因只写 logcat：无 adb 的用户在反馈里只能描述
        // 「连上了但看不到内容」，我们拿不到任何现场。这里把整轮枚举过程串成
        // 一段可读文本，由 Dart 侧落盘 / 随反馈附件上传。
        @Volatile var lastShareEnumDiag: String? = null,
        @Volatile var shareEnumFailed: Boolean = false,
        // 传输降级记忆（2026-12-17）：一旦检测到服务器拒收 >64KB 大块（在途
        // 响应超时根因，如 OpenWrt ksmbd 无 LargeMTU），本会话后续所有传输
        // 直接用 64KB 合规块起步。否则每个新文件（哪怕几 KB）都先撞一次
        // 「大块被拒 → 白等 20s 在途超时 → force 重连」的完整循环，体感是
        // 速率掉到 B 级、小文件也要等几分钟。reconnectSession 原地替换
        // connection/session 时 entry 对象保留，标记自然跨重连存活。
        @Volatile var legacyChunks: Boolean = false
    )

    private val sessions = ConcurrentHashMap<String, SmbSessionEntry>()
    private val cancelFlags = ConcurrentHashMap<String, Boolean>()
    // 按主机记录降级状态（应用内重连/重连候选链会新建 sessionId，会话级
    // 记忆会丢失）：同一主机只需学一次「拒收大 PDU」，后续会话直接合规起步。
    private val legacyHosts = ConcurrentHashMap<String, Boolean>()
    // 记录每个会话当前「上传」已写入的字节数，供 Dart 侧安全轮询进度。
    // 关键：避免像之前那样并发调用原生 getFileSize（与上传共用同一 smbj 会话），
    // 否则会阻塞/死锁会话导致上传 future 永不返回（进度卡在 100%）。
    private val transferProgress = ConcurrentHashMap<String, Long>()

    companion object {
        val instance: SmbService = SmbService()

        // FILE_ATTRIBUTE_DIRECTORY bit (0x10) used to inspect FileIdBothDirectoryInformation.
        private const val FILE_ATTRIBUTE_DIRECTORY_BIT = 0x10L

        // 流水线传输中每个在途请求等待响应的超时。部分轻 NAS 固件（如路由器
        // 自带 SMB）在传输尾段停止回响应（含 SMB2 CLOSE / 读响应 / 写确认），
        // smbj 的同步等待默认永不超时 —— 数据其实已全部落盘，进度框却卡在
        // 99% 挂死（外部用户实测复现）。
        // 2026-12-17 用户复测：60s 检测仍让每次停滞白等 1 分钟，降到 20s 加快
        // 进入重连+续传恢复链路（LAN 单笔 1MB 读取正常 <1s，20s 余量充足）。
        private const val SMB_PENDING_TIMEOUT_MS = 20_000L

        // CLOSE 看门狗专用超时（比在途请求宽裕：close 已后台化，不阻塞返回）。
        private const val SMB_CLOSE_WATCHDOG_MS = 60_000L

        // CLOSE 看门狗线程池：超时后强断连接以解锁挂死的 close()，线程为
        // 守护线程，不阻止进程退出。
        private val closeWatchdogExecutor = Executors.newCachedThreadPool { r ->
            Thread(r).apply { isDaemon = true; name = "smb-close-watchdog" }
        }

        // SMB NTSTATUS codes for "share exists but current credentials can't access it".
        // These are handled in listSharesViaProbing as "accessible but access denied"
        // so the user knows the share is there even if they can't open it.
        private val ACCESS_EXISTS_STATUS_CODES = setOf(
            0xC0000022L,  // STATUS_ACCESS_DENIED
            0xC00000CAL,  // STATUS_NETWORK_ACCESS_DENIED
            0xC000006DL,  // STATUS_LOGON_FAILURE
            0xC000006AL,  // STATUS_WRONG_PASSWORD
            0xC000006EL,  // STATUS_ACCOUNT_RESTRICTION
            0xC000006FL,  // STATUS_INVALID_LOGON_HOURS
            0xC0000070L,  // STATUS_INVALID_WORKSTATION
            0xC0000071L,  // STATUS_PASSWORD_EXPIRED
            0xC0000072L,  // STATUS_ACCOUNT_DISABLED
            0xC0000193L,  // STATUS_LOGON_TYPE_NOT_GRANTED
        )

        private const val STYPE_PRINTQ = 0x00000001
        private const val STYPE_DEVICE = 0x00000002
        private const val STYPE_IPC = 0x00000003

        // Share enumeration results are cached for this duration to avoid
        // re-running the expensive 3-tier enumeration on every root navigation.
        // Shares on a server rarely change during a session, so 60s is a
        // reasonable balance between responsiveness and freshness.
        private const val SHARES_CACHE_TTL_MS = 60_000L

        // 「枚举结果为空」时的缓存时长，短于上面的正常 TTL（2026-11-04）。
        // 目的不是让用户看旧数据，而是**别让失败场景反复空转**：Windows 拒绝
        // NetShareEnum 且探测全 miss 时，一轮三级枚举要跑 200+ 个名字，实测
        // 能拖几十秒。30s 窗口足够挡住「返回上一级再进来」这类连续操作，
        // 又不至于让用户新开的共享长时间看不到。
        private const val EMPTY_SHARES_CACHE_TTL_MS = 30_000L
    }

    /**
     * Builds the share-access set that allows concurrent read/write/delete so
     * that other clients (and our own listing calls) do not get locked out.
     */
    private fun allShareAccess(): Set<SMB2ShareAccess> = EnumSet.of(
        SMB2ShareAccess.FILE_SHARE_READ,
        SMB2ShareAccess.FILE_SHARE_WRITE,
        SMB2ShareAccess.FILE_SHARE_DELETE
    )

    /**
     * Establishes a new SMB session against [host]:[port] using the supplied
     * credentials. When [username] is blank an anonymous context is used.
     *
     * @return a freshly generated sessionId that must be passed to subsequent calls.
     */
    fun connect(
        host: String,
        port: Int,
        username: String,
        password: String?,
        domain: String?,
        proxyHost: String? = null,
        proxyPort: Int? = null,
        proxyUsername: String? = null,
        proxyPassword: String? = null,
    ): String {
        if (username.isNotEmpty()) {
            return connectInternal(host, port, username, password, domain, smb2Only = false,
                proxyHost = proxyHost, proxyPort = proxyPort,
                proxyUsername = proxyUsername, proxyPassword = proxyPassword)
        }
        // 匿名（空用户名）：smbj 0.14.0 走 NTLMSSP_NEGOTIATE_ANONYMOUS 规范握手，
        // 合规服务器会在 SESSION_SETUP 响应里打 IS_NULL 标志，SMB3 下跳过会话密钥
        // 派生；但 MS-SMB2 里该标志只是 SHOULD —— 对不打标志的非合规服务器，
        // smbj 会在 deriveKeys() 里对 null sessionKey 调 getEncoded() 抛 NPE。
        // SMB2 方言根本不派生会话密钥，因此命中该 NPE 时用 SMB2-only 方言重试，
        // 把「依赖服务器合规」变成确定性成功。
        return try {
            connectInternal(host, port, username, password, domain, smb2Only = false,
                proxyHost = proxyHost, proxyPort = proxyPort,
                proxyUsername = proxyUsername, proxyPassword = proxyPassword)
        } catch (e: Exception) {
            if (!isAnonymousSessionKeyNpe(e)) throw e
            Log.w("SmbService", "anonymous SMB3 session-key NPE against ${host}:${port}, retrying with SMB2-only dialects")
            connectInternal(host, port, username, password, domain, smb2Only = true,
                proxyHost = proxyHost, proxyPort = proxyPort,
                proxyUsername = proxyUsername, proxyPassword = proxyPassword)
        }
    }

    /** 匿名路径特有的 NPE：SMB3 派生密钥时 sessionKey 为 null（服务器未打 IS_NULL 标志）。 */
    private fun isAnonymousSessionKeyNpe(e: Throwable): Boolean {
        var cur: Throwable? = e
        while (cur != null) {
            if (cur is NullPointerException && cur.message?.contains("getEncoded") == true) return true
            cur = cur.cause
        }
        return false
    }

    private fun connectInternal(
        host: String,
        port: Int,
        username: String,
        password: String?,
        domain: String?,
        smb2Only: Boolean,
        proxyHost: String? = null,
        proxyPort: Int? = null,
        proxyUsername: String? = null,
        proxyPassword: String? = null,
    ): String {
        try {
            val builder = SmbConfig.builder()
                .withSoTimeout(60, TimeUnit.SECONDS)
                .withDfsEnabled(true)
                // 让 SMB2 读/写缓冲大小由服务端协商到其支持的最大值
                // （SMB2/3 大 MTU 通常可达 8MB），相比默认 1MB 进一步减少
                // 每次请求的 RTT 往返次数，在高速局域网下可显著跑满带宽。
                // 实际生效值取「本端上限」与「服务端上限」的较小者，对不支持
                // 大 MTU 的服务器会自动降级，不会请求超出其能力的数据。
                .withNegotiatedBufferSize()
                // issue #122：withNegotiatedBufferSize() 内部是 withBufferSize(Int.MAX_VALUE)，
                // 会连带把 transactBufferSize（命名管道 IOCTL 用）也设成 2GB-1。rapid7 的
                // SRVSVC 枚举要经 IPC$\srvsvc 命名管道打开 srvsvc 接口，smbj 按这个超大值
                // 构造 SMB2 IOCTL，服务端直接回 STATUS_INVALID_PARAMETER(0xC000000D)，
                // 第一级 DCE/RPC 枚举恒失败 → 退回名称探测 → 只列 C$/D/D$/Temp 等探测表项。
                // 本机 Java 用同款 smbj 0.14.0 + rapid7 0.12.13 实测：
                //   开 negotiatedBuffer  → shares1 抛 SMB2_IOCTL 3221225485
                //   再单独把 transact 设 64K → shares1 正常返回全部 15 个共享
                // 保留大读/写缓冲（传输性能不回退），仅把命名管道事务缓冲收敛到 64K。
                .withTransactBufferSize(64 * 1024)
            if (smb2Only) {
                builder.withDialects(SMB2Dialect.SMB_2_1, SMB2Dialect.SMB_2_0_2)
            }
            // 逐连接 SOCKS5 代理（访问虚拟内网里的 SMB 服务器）。
            // SMB 是纯 TCP（445），无法走 HTTP-CONNECT 这类 HTTP 代理；SOCKS5 才能
            // 隧道任意 TCP。仅当代理主机非空且端口有效时注入自建 Socks5SocketFactory
            // （JDK 内建 SOCKS 不支持用户名/口令鉴权，故自实现）。
            if (!proxyHost.isNullOrEmpty() && proxyPort != null && proxyPort > 0) {
                builder.withSocketFactory(
                    Socks5SocketFactory(
                        proxyHost,
                        proxyPort,
                        proxyUser = if (proxyUsername.isNullOrEmpty()) null else proxyUsername,
                        proxyPass = proxyPassword,
                    )
                )
            }
            val config = builder.build()
            val client = SMBClient(config)
            val connection = client.connect(host, port)
            var established = false
            try {
                val authContext = if (username.isEmpty()) {
                    // 标准匿名：空用户名 + 空密码（NTLMSSP anonymous）。
                    //
                    // ⚠️ 绝不能硬编码 "guest"：用户名一旦非空，smbj 就走普通 NTLM
                    // 认证，而各家固件的 Samba 匿名账号名并不统一（OpenWrt 上常见
                    // guest / anonymous / nobody），提交错名字会被 STATUS_LOGON_FAILURE
                    // 直接拒绝 —— 表现为「别的文件管理器能匿名登入，ZenFile 不行」。
                    // 需要字面用户名的服务器，交由 Dart 侧 LanClient 的匿名候选链
                    // （kSmbAnonymousUsernames）逐个重试覆盖。
                    AuthenticationContext("", CharArray(0), null)
                } else {
                    AuthenticationContext(username, password?.toCharArray(), domain)
                }
                val session = connection.authenticate(authContext)
                Log.d("SmbService", "SMB negotiated maxWrite=${connection.getNegotiatedProtocol().getMaxWriteSize()} maxRead=${connection.getNegotiatedProtocol().getMaxReadSize()}")
                val sessionId = UUID.randomUUID().toString()
                sessions[sessionId] = SmbSessionEntry(client, connection, session, username, host, port, authContext)
                established = true
                return sessionId
            } finally {
                // 匿名候选链会对同一主机多次 connect，认证失败时若不关掉这条半开
                // 连接，就会一路泄漏 socket。
                if (!established) {
                    try { connection.close() } catch (_: Throwable) {}
                    try { client.close() } catch (_: Throwable) {}
                }
            }
        } catch (e: Exception) {
            throw Exception("Failed to connect to SMB server '${host}:${port}': ${e.message}", e)
        }
    }

    /**
     * Lists the contents of [path] within the session identified by [sessionId].
     *
     * When [path] is "/" (root), all available shares on the server are
     * enumerated and returned as directory entries. The user does not need
     * to specify a share name — the server is probed automatically.
     *
     * For paths like "/{share}/{dir}/...", the contents within that share
     * are listed. Each returned entry exposes: name, path (forward-slash form
     * for Dart), isDirectory, size (bytes), modified (epoch millis).
     */
    fun listDirectory(sessionId: String, path: String, forceRefresh: Boolean = false): List<Map<String, Any>> {
        val entry = sessions[sessionId] ?: throw Exception("Invalid or disconnected session id")
        if (path.isEmpty() || path == "/") {
            // Root listing: enumerate available shares on the server
            return listShares(sessionId, forceRefresh)
        }

        val (shareName, pathInShare) = resolveShareAndPath(path)
        if (shareName.isEmpty()) return emptyList()

        return try {
            val share = getShare(entry, shareName)
            val listing = listPathInShare(share, shareName, pathInShare)
            val items = mutableListOf<Map<String, Any>>()
            val basePath = path.trimEnd('/')

            for (info in listing) {
                val name = info.fileName
                if (name == "." || name == "..") continue

                val isDirectory = (info.fileAttributes and FILE_ATTRIBUTE_DIRECTORY_BIT) != 0L
                val size = info.endOfFile
                val modified = try {
                    info.lastWriteTime?.toEpochMillis() ?: 0L
                } catch (e: Exception) {
                    0L
                }

                items.add(
                    mapOf(
                        "name" to name,
                        "path" to "$basePath/$name",
                        "isDirectory" to isDirectory,
                        "size" to size,
                        "modified" to modified,
                        // FILE_ATTRIBUTE_HIDDEN (0x2)：Windows 的 System Volume
                        // Information / $RECYCLE.BIN / 桌面.ini 等都带此属性。
                        // 是否隐藏由 Dart 侧按「显示隐藏文件」偏好统一裁决。
                        "hidden" to (info.fileAttributes and 0x2L != 0L)
                    )
                )
            }
            items
        } catch (e: Exception) {
            throw Exception("Failed to list directory '$path': ${e.message}", e)
        }
    }

    private fun listPathInShare(
        share: DiskShare,
        shareName: String,
        pathInShare: String
    ): List<FileIdBothDirectoryInformation> {
        val candidates = mutableListOf<String>()
        if (pathInShare.isEmpty()) {
            candidates.add("\\")
            candidates.add("")
            candidates.add(".")
        } else {
            val normalized = pathInShare.replace('/', '\\')
            candidates.add(normalized)
            if (!normalized.startsWith("\\")) {
                candidates.add("\\$normalized")
            }
            candidates.add(normalized.trimStart('\\'))
        }

        var lastError: Exception? = null
        for (candidate in candidates) {
            try {
                return share.list(candidate)
            } catch (e: Exception) {
                lastError = e
                Log.w("SmbService", "share.list failed for '$candidate': ${e.message}")
            }
        }
        throw Exception("Failed to list path '$pathInShare' in share '$shareName'", lastError)
    }

    /**
     * Lists the available shares on the connected SMB server.
     *
     * Uses a three-tier fallback strategy:
     * 1. Rapid7 DCE/RPC SRVSVC transport (same as MaterialFiles) — the most
     *    compatible approach, works on Windows, Samba, and most NAS devices.
     * 2. Hand-crafted DCE/RPC via IPC$ named pipe (NetShareEnumAll) — fallback
     *    for servers where the rapid7 transport fails to bind.
     * 3. Brute-force probing of a comprehensive list of common share names —
     *    last resort when IPC$ is inaccessible or RPC is rejected.
     */
    fun listShares(sessionId: String, forceRefresh: Boolean = false): List<Map<String, Any>> {
        val entry = sessions[sessionId] ?: throw Exception("Invalid or disconnected session id")

        // Return cached result if still fresh (avoids re-running the expensive
        // 3-tier enumeration on every root navigation)
        if (!forceRefresh) {
            val cached = entry.cachedShares
            val cacheAge = System.currentTimeMillis() - entry.sharesCacheTimeMs
            // 空结果也走缓存，但 TTL 更短（2026-11-04）：
            // 以前只在「非空」时写缓存 ⇒ 枚举失败的机器每次进根目录都要把
            // 三级全跑一遍（200 个名字 × 8 线程 × 5s 超时，实测能转几十秒），
            // 用户看到的就是「进去转半天啥也没有」。给空结果一个较短 TTL，
            // 既能挡住这种重复空转，又不会让用户新开的共享长时间看不到。
            val ttl = if (cached != null && cached.isEmpty()) {
                EMPTY_SHARES_CACHE_TTL_MS
            } else {
                SHARES_CACHE_TTL_MS
            }
            if (cached != null && cacheAge < ttl) {
                Log.i("SmbService", "Returning cached shares (${cached.size} items, age=${cacheAge}ms) for ${entry.host}")
                return cached
            }
        }

        val diag = StringBuilder()
        val startedAt = System.currentTimeMillis()
        val userLabel = entry.username.ifEmpty { "<空/匿名>" }
        diag.append("host=${entry.host}  user=$userLabel\n")

        // Tier 1 + Tier 2: DCE/RPC enumeration (rapid7 SRVSVC → legacy manual)
        try {
            Log.i("SmbService", "Enumerating shares via DCE/RPC for ${entry.host}")
            val rpcResult = listSharesViaRpc(entry)
            diag.append("T1 DCE/RPC(SRVSVC+legacy) → ${rpcResult.size} 个共享\n")
            if (rpcResult.isNotEmpty()) {
                entry.cachedShares = rpcResult
                entry.sharesCacheTimeMs = System.currentTimeMillis()
                entry.shareEnumFailed = false
                entry.lastShareEnumDiag = finishDiag(diag, startedAt, "成功（DCE/RPC 枚举）")
                return rpcResult
            }
            Log.i("SmbService", "DCE/RPC returned empty, trying probing")
        } catch (e: Exception) {
            Log.w("SmbService", "DCE/RPC failed, falling back to probing: ${e.message}")
            diag.append("T1 DCE/RPC → 异常: ${e.message}\n")
        }
        // Tier 3: brute-force probing
        Log.i("SmbService", "Enumerating shares via probing for ${entry.host}")
        val probeResult = listSharesViaProbing(entry, diag)
        diag.append("T3 名称探测 → ${probeResult.size} 个共享\n")

        // 空结果同样写缓存（短 TTL），避免每次进根目录重跑三级枚举
        entry.cachedShares = probeResult
        entry.sharesCacheTimeMs = System.currentTimeMillis()
        entry.shareEnumFailed = probeResult.isEmpty()
        entry.lastShareEnumDiag = finishDiag(
            diag,
            startedAt,
            if (probeResult.isEmpty()) {
                "无法枚举共享：服务端拒绝枚举且探测表未命中（可由用户手填共享名绕过）"
            } else {
                "成功（名称探测命中）"
            }
        )
        return probeResult
    }

    /// 把枚举过程收尾成一段完整文本（含总耗时），供 Dart 落盘/上报。
    private fun finishDiag(diag: StringBuilder, startedAt: Long, conclusion: String): String {
        diag.append("结论: $conclusion\n")
        diag.append("耗时: ${System.currentTimeMillis() - startedAt}ms")
        val text = diag.toString()
        Log.i("SmbService", "[shareEnum] $text")
        return text
    }

    /**
     * 返回最近一次共享枚举的取证信息（issue #55 排查用）。
     *
     * 返回 `{failed: Boolean, diag: String, cachedCount: Int}`：
     * * `failed` —— 枚举跑完但一个共享都没拿到（根目录会是空的）；
     * * `diag` —— 三级降级每一步的结果/异常、耗时、结论；
     * * `cachedCount` —— 当前缓存里的共享数，-1 表示还没枚举过。
     *
     * 本方法不触发枚举，只读内存，Dart 侧可随时调用（含空结果缓存命中的场景）。
     */
    fun shareEnumDiag(sessionId: String): Map<String, Any> {
        val entry = sessions[sessionId] ?: throw Exception("Invalid or disconnected session id")
        return mapOf(
            "failed" to entry.shareEnumFailed,
            "diag" to (entry.lastShareEnumDiag ?: "尚未枚举（本次会话还没进入过根目录）"),
            "cachedCount" to (entry.cachedShares?.size ?: -1)
        )
    }

    /**
     * Enumerates shares via DCE/RPC NetShareEnumAll (opnum 15) on the
     * `srvsvc` named pipe accessed through `IPC$`.
     *
     * Returns empty list on any failure so the caller can fall back to probing.
     */
    private fun listSharesViaRpc(entry: SmbSessionEntry): List<Map<String, Any>> {
        val transportResult = listSharesViaRpcTransport(entry)
        if (transportResult.isNotEmpty()) {
            return transportResult
        }
        Log.i("SmbService", "SRVSVC transport enumeration returned empty, trying legacy manual RPC")
        return listSharesViaLegacyRpc(entry)
    }

    private fun listSharesViaRpcTransport(entry: SmbSessionEntry): List<Map<String, Any>> {
        try {
            val transport = SMBTransportFactories.SRVSVC.getTransport(entry.session)
            val serverService = ServerService(transport)
            val netShareInfos = serverService.shares1
            val items = mutableListOf<Map<String, Any>>()

            for (info in netShareInfos) {
                val shareType = info.type
                if (shareType.hasBits(STYPE_PRINTQ) || shareType.hasBits(STYPE_DEVICE) || shareType.hasBits(STYPE_IPC)) {
                    continue
                }

                val name = info.netName?.trim().orEmpty()
                if (name.isEmpty()) continue

                items.add(
                    mapOf(
                        "name" to name,
                        "path" to "/$name",
                        "isDirectory" to true,
                        "size" to 0L,
                        "modified" to 0L
                    )
                )
            }

            items.sortBy { (it["name"] as String).lowercase() }
            Log.i("SmbService", "SRVSVC transport enumeration found ${items.size} shares")
            return items
        } catch (e: java.io.IOException) {
            Log.w("SmbService", "SRVSVC transport enumeration failed: ${e.message}")
            return emptyList()
        } catch (e: SMBRuntimeException) {
            Log.w("SmbService", "SRVSVC transport enumeration failed: ${e.message}")
            return emptyList()
        } catch (e: Exception) {
            Log.w("SmbService", "SRVSVC transport enumeration failed: ${e.message}")
            return emptyList()
        }
    }

    private fun listSharesViaLegacyRpc(entry: SmbSessionEntry): List<Map<String, Any>> {
        try {
            val ipcShare = entry.session.connectShare("IPC$")
            try {
                // smbj 0.13.0: PipeShare 直接暴露 open() 方法返回 NamedPipe
                // 不需要反射绕过（原反射代码有两处致命错误：
                //   1. TreeConnect 包路径错误（在 share 包，非 session 包）
                //   2. DiskShare 构造函数签名错误
                // ）
                val pipeShare = ipcShare as? PipeShare ?: run {
                    if (ipcShare is DiskShare) {
                        // 某些服务器会把 IPC$ 返回为 DiskShare，尝试用 openFile
                        Log.i("SmbService", "IPC$ is DiskShare, trying openFile")
                        val pipeHandle = ipcShare.openFile(
                            "\\srvsvc",
                            EnumSet.of(AccessMask.GENERIC_READ, AccessMask.GENERIC_WRITE),
                            null,
                            allShareAccess(),
                            SMB2CreateDisposition.FILE_OPEN,
                            null
                        )
                        try {
                            val input = pipeHandle.inputStream
                            val output = pipeHandle.outputStream
                            return listSharesViaDcerpcStream(entry, input, output)
                        } finally {
                            try { pipeHandle.close() } catch (_: Exception) {}
                        }
                    } else {
                        Log.w("SmbService", "IPC$ is ${ipcShare.javaClass.simpleName}, cannot open pipe")
                        return emptyList()
                    }
                }

                // 使用 PipeShare.open 获取 NamedPipe
                // 签名: open(name, impersonation, desiredAccess, fileAttributes, shareAccess, createDisposition, createOptions)
                val namedPipe = pipeShare.open(
                    "\\srvsvc",
                    SMB2ImpersonationLevel.Impersonation,
                    EnumSet.of(AccessMask.GENERIC_READ, AccessMask.GENERIC_WRITE),
                    null,
                    allShareAccess(),
                    SMB2CreateDisposition.FILE_OPEN,
                    EnumSet.noneOf(SMB2CreateOptions::class.java)
                )
                try {
                    // NamedPipe 没有 inputStream/outputStream，只有 read/write/transact
                    // 使用 write + read 完成 DCE/RPC 通信
                    val bindRequest = createDcerpcBindRequest()
                    namedPipe.write(bindRequest)

                    // 读取 bind ack（循环读取直到获取完整响应）
                    val bindAck = readNamedPipeResponse(namedPipe, 5000)
                    if (bindAck == null || bindAck.size < 68) {
                        Log.w("SmbService", "RPC bind ack too short or null")
                        return emptyList()
                    }
                    if (bindAck[2].toInt() and 0xFF != 12) {
                        Log.w("SmbService", "RPC unexpected response type: ${bindAck[2]}")
                        return emptyList()
                    }
                    if (!verifyBindAckResult(bindAck)) {
                        Log.w("SmbService", "RPC bind rejected by server")
                        return emptyList()
                    }

                    // 发送 NetShareEnumAll 请求
                    val serverName = "\\\\${entry.host}"
                    val enumRequest = createNetShareEnumAllRequest(serverName)
                    namedPipe.write(enumRequest)

                    // 读取响应
                    val response = readNamedPipeResponse(namedPipe, 15000)
                    if (response == null || response.size < 24) {
                        Log.w("SmbService", "RPC enum response too short or null")
                        return emptyList()
                    }
                    if (response[2].toInt() and 0xFF != 2) {
                        Log.w("SmbService", "RPC unexpected response type: ${response[2]}")
                        return emptyList()
                    }

                    return parseNetShareEnumAllResponse(response)
                } finally {
                    try { namedPipe.close() } catch (_: Exception) {}
                }
            } finally {
                try { ipcShare.close() } catch (_: Exception) {}
            }
        } catch (e: Exception) {
            Log.w("SmbService", "DCE/RPC enumeration via IPC$ failed: ${e.message}")
            return emptyList()
        }
    }

    private fun Int.hasBits(bits: Int): Boolean = this and bits == bits

    /**
     * 使用 InputStream/OutputStream 方式的 DCE/RPC 通信（DiskShare 路径）
     */
    private fun listSharesViaDcerpcStream(
        entry: SmbSessionEntry,
        input: java.io.InputStream,
        output: java.io.OutputStream
    ): List<Map<String, Any>> {
        val bindRequest = createDcerpcBindRequest()
        output.write(bindRequest)
        output.flush()

        val bindAck = readDcerpcResponse(input, 5000)
        if (bindAck == null || bindAck.size < 68) {
            Log.w("SmbService", "RPC bind ack too short or null")
            return emptyList()
        }
        if (bindAck[2].toInt() and 0xFF != 12) {
            Log.w("SmbService", "RPC unexpected response type: ${bindAck[2]}")
            return emptyList()
        }
        if (!verifyBindAckResult(bindAck)) {
            Log.w("SmbService", "RPC bind rejected by server")
            return emptyList()
        }

        val serverName = "\\\\${entry.host}"
        val enumRequest = createNetShareEnumAllRequest(serverName)
        output.write(enumRequest)
        output.flush()

        val response = readDcerpcResponse(input, 15000)
        if (response == null || response.size < 24) {
            Log.w("SmbService", "RPC enum response too short or null")
            return emptyList()
        }
        if (response[2].toInt() and 0xFF != 2) {
            Log.w("SmbService", "RPC unexpected response type: ${response[2]}")
            return emptyList()
        }

        return parseNetShareEnumAllResponse(response)
    }

    /**
     * 从 NamedPipe 读取 DCE/RPC 响应（支持多分片）
     * NamedPipe 只有 read(byte[]) 方法，没有 InputStream
     */
    private fun readNamedPipeResponse(pipe: NamedPipe, timeoutMs: Int): ByteArray? {
        val bos = ByteArrayOutputStream()
        val startTime = System.currentTimeMillis()

        // 读取第一个分片
        val header = ByteArray(16)
        val headerRead = readNamedPipeFully(pipe, header, 16, startTime, timeoutMs)
        if (headerRead < 16) return null

        val fragLen = ((header[9].toInt() and 0xFF) shl 8) or (header[8].toInt() and 0xFF)
        if (fragLen < 16 || fragLen > 65536) {
            Log.w("SmbService", "RPC invalid frag length: $fragLen")
            return null
        }

        val body = ByteArray(fragLen - 16)
        val bodyRead = readNamedPipeFully(pipe, body, fragLen - 16, startTime, timeoutMs)
        if (bodyRead < fragLen - 16) return null

        bos.write(header, 0, 16)
        bos.write(body, 0, bodyRead)

        val flags = header[3].toInt() and 0xFF
        var isLast = (flags and 0x02) != 0

        while (!isLast) {
            if (System.currentTimeMillis() - startTime > timeoutMs) {
                Log.w("SmbService", "RPC multi-fragment read timeout")
                break
            }
            val nextHeader = ByteArray(16)
            val nextHeaderRead = readNamedPipeFully(pipe, nextHeader, 16, startTime, timeoutMs)
            if (nextHeaderRead < 16) break

            val nextFragLen = ((nextHeader[9].toInt() and 0xFF) shl 8) or (nextHeader[8].toInt() and 0xFF)
            if (nextFragLen < 16 || nextFragLen > 65536) break

            val nextBody = ByteArray(nextFragLen - 16)
            val nextBodyRead = readNamedPipeFully(pipe, nextBody, nextFragLen - 16, startTime, timeoutMs)
            if (nextBodyRead < nextFragLen - 16) break

            bos.write(nextBody, 0, nextBodyRead)

            val nextFlags = nextHeader[3].toInt() and 0xFF
            if ((nextFlags and 0x02) != 0) isLast = true
        }

        return bos.toByteArray()
    }

    /**
     * 从 NamedPipe 读取精确数量的字节
     */
    private fun readNamedPipeFully(pipe: NamedPipe, buf: ByteArray, len: Int, startTime: Long, timeoutMs: Int): Int {
        var totalRead = 0
        while (totalRead < len) {
            if (System.currentTimeMillis() - startTime > timeoutMs) {
                Log.w("SmbService", "RPC read timeout: $totalRead/$len bytes")
                return totalRead
            }
            val toRead = len - totalRead
            val chunk = if (toRead <= 8192) ByteArray(toRead) else ByteArray(8192)
            val read = pipe.read(chunk)
            if (read <= 0) {
                if (read < 0) {
                    Log.w("SmbService", "RPC stream EOF: $totalRead/$len bytes")
                    return totalRead
                }
                continue
            }
            System.arraycopy(chunk, 0, buf, totalRead, read)
            totalRead += read
        }
        return totalRead
    }

    /**
     * Creates a DCE/RPC Bind PDU for the srvsvc interface.
     *
     * Interface UUID: 4B324FC8-1670-01D3-1278-5A47BF6EE188 (srvsvc v3.0)
     *   —— [MS-SRVS] Appendix A 规范值。此前写成 12345788-1234-ABCD-EF00-0123456789AB
     *   （不是任何已知接口），服务端 bind 必被拒，导致 Tier2 手工枚举从未成功过（issue #106）。
     * Transfer syntax: 8a885d04-1ceb-11c9-9fe8-08002b104860 (NDR v2)
     */
    private fun createDcerpcBindRequest(): ByteArray {
        val buf = ByteBuffer.allocate(72).order(ByteOrder.LITTLE_ENDIAN)
        // RPC header
        buf.put(5)            // RPC version
        buf.put(0)            // RPC minor version
        buf.put(11)           // Packet type: Bind
        buf.put(0x03)         // Flags: First + Last fragment
        buf.put(0x10)         // Data rep: little-endian
        buf.put(0x00)
        buf.put(0x00)
        buf.put(0x00)
        buf.putShort(72)      // Frag length
        buf.putShort(0)       // Auth length
        buf.putInt(1)         // Call ID
        // Bind body
        buf.putShort(4280)    // Max transmit fragment
        buf.putShort(4280)    // Max receive fragment
        buf.putInt(0)         // Assoc group ID
        buf.put(1.toByte())   // Number of context elements
        buf.put(0)            // Padding
        buf.putShort(0)       // Padding
        buf.putShort(0)       // Context ID
        buf.put(1.toByte())   // Number of transfer syntaxes
        buf.put(0)            // Padding
        // Interface UUID (srvsvc): 4B324FC8-1670-01D3-1278-5A47BF6EE188 (v3.0)
        // UUID 前 3 段按 little-endian、后 8 字节按 big-endian 写入（NDR 混合序）：
        //   Data1=4B324FC8 → LE int；Data2=1670 → LE short；Data3=01D3 → LE short；
        //   Data4=12 78 5A 47 BF 6E E1 88 → 原序字节。
        buf.putInt(0x4B324FC8.toInt())
        buf.putShort(0x1670)
        buf.putShort(0x01D3)
        buf.put(0x12.toByte()); buf.put(0x78.toByte())
        buf.put(0x5A.toByte()); buf.put(0x47.toByte())
        buf.put(0xBF.toByte()); buf.put(0x6E.toByte())
        buf.put(0xE1.toByte()); buf.put(0x88.toByte())
        buf.putShort(3)       // Interface version
        buf.putShort(0)       // Interface version minor
        // Transfer syntax UUID (NDR): 8a885d04-1ceb-11c9-9fe8-08002b104860
        buf.putInt(0x045D888A.toInt())
        buf.putShort(0x1CEB.toShort())
        buf.putShort(0x11C9.toShort())
        buf.put(0x9F.toByte()); buf.put(0xE8.toByte())
        buf.put(0x08); buf.put(0x00); buf.put(0x2B); buf.put(0x10)
        buf.put(0x48); buf.put(0x60)
        buf.putInt(2)         // Transfer syntax version
        return buf.array()
    }

    /**
     * Creates a DCE/RPC Request PDU for NetShareEnumAll (opnum 15, info level 1).
     *
     * NDR stub 顺序按 [MS-SRVS] NetrShareEnum + rapid7 0.12.13
     * NetrShareEnumRequest.marshal 反编译逐字段核对（issue #106）：
     *   ServerName          : NULL（用本地 binding handle，无需传机器名）
     *   InfoStruct.Level    : 1（SHARE_INFO_1）
     *   ShareInfo.EntriesRead: 1（输入容器占位，rapid7 写入 infoLevel）
     *   ShareInfo.Buffer    : referent id（非 0）+ array max_count = 0（空数组入参）
     *   TotalEntries        : NULL（[out] 指针占位）
     *   PreferedMaximumLength: 0xFFFFFFFF（一次返回全部，避免分页遗漏共享）
     *   ResumeHandle        : NULL（从头枚举）
     *
     * 旧实现把 ServerName 写成非 NULL 字符串、漏掉 EntriesRead/Buffer/TotalEntries
     * 三个字段，服务端按 NDR 读到的全是从 PreferredMaxLength 开始的错位值，
     * 直接拒绝请求 ⇒ Tier2 手工枚举从未成功。
     */
    private fun createNetShareEnumAllRequest(serverName: String): ByteArray {
        // NDR stub 交给 rapid7 的官方 message 对象生成（issue #106）：
        // 手写版本曾漏掉 EntriesRead/Buffer/TotalEntries 三个字段，服务端按 NDR
        // 读到的是错位值 ⇒ Tier2 恒失败。MAX_PREFERRED_LENGTH 一次返回全部共享，
        // 避免 PreferredMaximumLength 太小时服务端只回前几项（"固定两个"的另一诱因）。
        val request = NetrShareEnumRequest.NetShareEnumRequest1(0xFFFFFFFFL, null)
        val stub = request.stub

        val fragLen = 24 + stub.size  // 24 = DCE/RPC header
        val buf = ByteBuffer.allocate(fragLen).order(ByteOrder.LITTLE_ENDIAN)
        // DCE/RPC header
        buf.put(5)            // RPC version
        buf.put(0)            // RPC minor version
        buf.put(0)            // Packet type: Request
        buf.put(0x03)         // Flags: First + Last fragment
        buf.put(0x10)         // Data rep: little-endian
        buf.put(0x00); buf.put(0x00); buf.put(0x00)
        buf.putShort(fragLen.toShort())  // Frag length
        buf.putShort(0)       // Auth length
        buf.putInt(2)         // Call ID
        buf.putInt(stub.size) // Alloc hint
        buf.putShort(0)       // Context ID
        buf.putShort(15)      // Opnum: NetrShareEnum
        buf.put(stub)
        return buf.array()
    }

    /**
     * Reads a DCE/RPC response PDU from the input stream.
     * Handles multi-fragment responses by reading and concatenating fragments.
     */
    private fun readDcerpcResponse(input: java.io.InputStream, timeoutMs: Int): ByteArray? {
        val bos = ByteArrayOutputStream()

        // Read first fragment
        // DCE/RPC header is 16 bytes; frag length is at offset 8-9
        val header = ByteArray(16)
        val headerRead = readFully(input, header, 0, 16, timeoutMs)
        if (headerRead < 16) return null

        val fragLen = ((header[9].toInt() and 0xFF) shl 8) or (header[8].toInt() and 0xFF)
        if (fragLen < 16 || fragLen > 65536) {
            Log.w("SmbService", "RPC invalid frag length: $fragLen")
            return null
        }

        // Read the rest of this fragment
        val body = ByteArray(fragLen - 16)
        val bodyRead = readFully(input, body, 0, fragLen - 16, timeoutMs)
        if (bodyRead < fragLen - 16) return null

        bos.write(header, 0, 16)
        bos.write(body, 0, bodyRead)

        // Check if there are more fragments (flags bit 0 = first, bit 1 = last)
        val flags = header[3].toInt() and 0xFF
        val isLast = (flags and 0x02) != 0

        while (!isLast) {
            // Read next fragment header
            val nextHeader = ByteArray(16)
            val nextHeaderRead = readFully(input, nextHeader, 0, 16, timeoutMs)
            if (nextHeaderRead < 16) break

            val nextFragLen = ((nextHeader[9].toInt() and 0xFF) shl 8) or (nextHeader[8].toInt() and 0xFF)
            if (nextFragLen < 16 || nextFragLen > 65536) break

            val nextBody = ByteArray(nextFragLen - 16)
            val nextBodyRead = readFully(input, nextBody, 0, nextFragLen - 16, timeoutMs)
            if (nextBodyRead < nextFragLen - 16) break

            bos.write(nextBody, 0, nextBodyRead)  // only body, header already in first fragment

            val nextFlags = nextHeader[3].toInt() and 0xFF
            if ((nextFlags and 0x02) != 0) break  // last fragment
        }

        return bos.toByteArray()
    }

    /**
     * Reads exactly [len] bytes from the input stream with a timeout.
     */
    private fun readFully(input: java.io.InputStream, buf: ByteArray, off: Int, len: Int, timeoutMs: Int): Int {
        var totalRead = 0
        val startTime = System.currentTimeMillis()
        while (totalRead < len) {
            if (System.currentTimeMillis() - startTime > timeoutMs) {
                Log.w("SmbService", "RPC read timeout: $totalRead/$len bytes")
                return totalRead
            }
            val read = input.read(buf, off + totalRead, len - totalRead)
            if (read < 0) {
                Log.w("SmbService", "RPC stream EOF: $totalRead/$len bytes")
                return totalRead
            }
            totalRead += read
        }
        return totalRead
    }

    /**
     * Verifies that the bind_ack response indicates acceptance.
     * Searches for result bytes (0x0000) in the bind_ack response.
     */
    private fun verifyBindAckResult(bindAck: ByteArray): Boolean {
        // The bind_ack has a variable-length secondary address before the result.
        // We search for the acceptance result pattern.
        // Result value of 0 (acceptance) followed by reason 0.
        for (i in 24 until bindAck.size - 3) {
            if (bindAck[i].toInt() and 0xFF == 0 &&
                bindAck[i + 1].toInt() and 0xFF == 0 &&
                bindAck[i + 2].toInt() and 0xFF == 0) {
                // Likely found the result section
                return true
            }
        }
        // If we can't find the pattern, assume success (some servers have
        // non-standard formats)
        return true
    }

    /**
     * Parses the NDR-encoded NetrShareEnum (opnum 15, level 1) response.
     *
     * Per [MS-SRVS], the stub after the 24-byte DCE/RPC header is:
     *   fixed part (top-level params, declaration order):
     *     +0  NET_API_STATUS status
     *     +4  LPSHARE_ENUM_STRUCT referent_id   (unique pointer)
     *     +8  TotalEntries                      ([out] DWORD* → inline value)
     *     +12 ResumeHandle referent_id          ([in,out] unique pointer)
     *   deferred part (in pointer-encounter order):
     *     +16 Level                             (must be 1)
     *     +20 EntriesRead                       ← real share count
     *     +24 Buffer referent_id                (conformant array of SHARE_INFO_1)
     *     +28 ResumeHandle pointee              (only when its referent_id != 0)
     *     ... array max_count, then count × 12 bytes:
     *         name referent (4) + type (4) + comment referent (4)
     *     ... deferred strings per entry (name then comment), each =
     *         max_count(4) + offset(4) + actual_count(4) + UTF-16LE + 4-byte pad
     *
     * 历史 bug（issue #106）：旧实现把 +4 的 referent 当 level、把 +12 的
     * ResumeHandle（请求里传 NULL，响应通常回 0）当 count ⇒ count=0 ⇒
     * RPC 枚举整层恒失败，只能退回名称探测，于是用户只看到探测表命中的
     * 固定两个共享（其他文件管理器能列全，因为它们走的是真正的 RPC）。
     */
    private fun parseNetShareEnumAllResponse(response: ByteArray): List<Map<String, Any>> {
        val items = mutableListOf<Map<String, Any>>()
        try {
            if (response.size <= 24) {
                Log.w("SmbService", "RPC enum response too short: ${response.size}")
                return emptyList()
            }
            // NDR stub 交给 rapid7 官方 response 对象解析（issue #106）：
            // RequestResponse.unmarshal 的顺序是 struct → totalEntries → resumeHandle
            // → **最后**才是 returnValue(status)，手写偏移极难对齐（旧实现把
            // ResumeHandle=0 当 count，导致整个 RPC 层恒失败）。
            val stub = response.copyOfRange(24, response.size)
            val parsed = NetrShareEnumResponse.NetShareEnumResponse1()
            parsed.unmarshal(PacketInput(java.io.ByteArrayInputStream(stub)))
            if (parsed.returnValue != 0) {
                Log.w("SmbService", "RPC NetShareEnumAll returned status: 0x${parsed.returnValue.toString(16)}")
                return emptyList()
            }

            @Suppress("UNCHECKED_CAST")
            val struct = parsed.shareEnumStruct as? ShareEnumStruct.ShareEnumStruct1
            val container = struct?.shareInfoContainer as? ShareInfoContainer.ShareInfo1Container
            val shares = container?.buffer ?: run {
                Log.w("SmbService", "RPC enum response has no share container")
                return emptyList()
            }
            for (share in shares) {
                val name = share.netName?.value?.trim().orEmpty()
                // 与旧实现一致仅排除 IPC$；隐藏管理共享（C$ 等）仍展示。
                if (name.isEmpty() || name == "IPC$") continue
                items.add(
                    mapOf(
                        "name" to name,
                        "path" to "/$name",
                        "isDirectory" to true,
                        "size" to 0L,
                        "modified" to 0L,
                    ),
                )
            }
            Log.i("SmbService", "RPC enum parsed ${items.size} shares (total=${parsed.totalEntries})")
        } catch (e: Exception) {
            Log.w("SmbService", "RPC response parse error: ${e.javaClass.simpleName}: ${e.message}")
        }

        items.sortBy { (it["name"] as String).lowercase() }
        return items
    }

    /**
     * Probes a comprehensive list of common share names by attempting to
     * connectShare each one. Uses a bounded thread pool (8 threads) to
     * avoid overwhelming SMB servers with too many concurrent tree-connect
     * requests, which can trigger rate-limiting or connection refusals on
     * some NAS firmware.
     *
     * The per-probe timeout is 5 seconds — most servers respond to an
     * invalid share name with STATUS_BAD_NETWORK_NAME within milliseconds;
     * the 5s ceiling only matters for slow or unresponsive servers.
     */
    private fun listSharesViaProbing(entry: SmbSessionEntry, diag: StringBuilder? = null): List<Map<String, Any>> {
        val commonNames = listOf(
            // Generic
            "share", "Shared", "Shares", "files", "Files", "data", "Data",
            "Public", "public", "Documents", "Docs", "doc",
            "Software", "Games", "work", "server", "fileshare",
            "project", "projects", "tmp", "Temp", "temp",
            "share1", "share2", "data1", "data2", "files1", "files2",
            // Media
            "Music", "music", "Videos", "videos", "Movies", "movies",
            "Photos", "photos", "Pictures", "pictures", "Images",
            "Media", "media", "TV", "Movie",
            "Anime", "anime", "Cartoons", "cartoons",
            "Documentaries", "documentaries", "Sports", "sports",
            // User
            "home", "Home", "homes", "Users", "users",
            "Downloads", "downloads", "Download", "Profile",
            // NAS / Storage
            "storage", "Storage", "backup", "Backup", "archive", "Archive",
            "NAS", "nas", "disk", "Disk", "cloud", "Cloud",
            "Volume1", "volume1", "Volume", "volume",
            "Volume2", "volume2", "Volume3", "volume3",
            "terramaster", "TerraMaster", "asustor", "Asustor",
            "buffalo", "Buffalo",
            // Common Samba defaults
            "everyone", "guest", "nobody", "root",
            // Synology defaults
            "video", "photo", "homes",
            // QNAP defaults
            "Multimedia", "Web", "Recordings",
            // WD My Cloud defaults
            "TimeMachineBackup", "SmartWare",
            // Chinese NAS common pinyin names
            "gongxiang", "gonggong", "xiazai", "yingyin",
            "yinyue", "tupian", "wenjian", "ziyuan",
            "shuju", "beifen", "yingshi", "boke",
            "ruanjian", "yingpan", "cangku",
            "jiankang", "shexiang", "shebei", "shequ",
            "bangong", "bangongwenjian", "xuexi", "xuexiziliao",
            "youxi", "youxianzhuang", "xiaoshuo", "xiaoshuowenjian",
            // Additional generic names
            "admin", "Admin", "administrator", "Administrator",
            "usb", "USB", "usb1", "USB1",
            "external", "External", "external1", "External1",
            "Sharing", "sharing",
            "film", "films", "audio", "picture", "image",
            "backups", "sync", "workspace",
        )

        // Windows 盘符共享（用户常直接共享整个盘，如 D 盘共享名就叫 "D"）
        // 以及盘符管理共享 C$ D$ 等。RPC 枚举失败时 probing 兜底用。
        val driveLetters = ('C'..'Z').map { it.toString() } +
            ('C'..'Z').map { "$it$" }
        val allNames = commonNames + driveLetters

        // Deduplicate case-insensitively, then build final list
        val tried = mutableSetOf<String>()
        val uniqueNames = mutableListOf<String>()

        for (name in allNames) {
            if (name.isNotEmpty() && tried.add(name.lowercase())) {
                uniqueNames.add(name)
            }
        }

        // Derive share names from the server hostname (e.g. "nas-server" → "nas", "server")
        val hostNameOnly = entry.host.split(".").firstOrNull()?.takeIf { it.isNotEmpty() } ?: ""
        if (hostNameOnly.isNotEmpty()) {
            val hostParts = hostNameOnly.split("-", "_", " ")
            for (part in hostParts) {
                val clean = part.trim().takeIf { it.isNotEmpty() && it.length >= 2 } ?: continue
                if (tried.add(clean.lowercase())) uniqueNames.add(clean)
            }
            if (tried.add(hostNameOnly.lowercase())) uniqueNames.add(hostNameOnly)
        }

        // Username as share name (common on Linux/Samba)
        val usernameShare = entry.username.ifEmpty { null }
        if (usernameShare != null && usernameShare.isNotEmpty() && tried.add(usernameShare.lowercase())) {
            uniqueNames.add(usernameShare)
        }

        Log.i("SmbService", "Probing ${uniqueNames.size} share names for ${entry.host}")
        diag?.append("  探测名单: ${uniqueNames.size} 个\n")

        // 「存在但当前账号无权限」的共享：命中它说明名字对了、凭据不够。
        // 这类项现在也会被塞进列表，用户点进去才失败；单独留痕以便区分
        // 「枚举不到名字」和「有名字但打不开」两种截然不同的故障。
        val deniedShares = java.util.Collections.synchronizedList(mutableListOf<String>())

        // Bounded thread pool: 8 concurrent probes is enough to saturate a
        // typical SMB server's tree-connect throughput without triggering
        // rate-limiting or connection refusals.
        val executor = Executors.newFixedThreadPool(8)
        try {
            // Return value: 0 = not found, 1 = accessible disk share, 2 = exists but access denied
            val futures = uniqueNames.map { name ->
                executor.submit<Pair<String, Int>> {
                    try {
                        val share = entry.session.connectShare(name)
                        val isDisk = share is DiskShare
                        try { share.close() } catch (_: Exception) {}
                        name to if (isDisk) 1 else 0
                    } catch (e: SMBApiException) {
                        val status = e.statusCode
                        if (status in ACCESS_EXISTS_STATUS_CODES) {
                            Log.i("SmbService", "Found share (access denied): $name (status=0x${status.toString(16)})")
                            deniedShares.add(name)
                            name to 2
                        } else {
                            // STATUS_BAD_NETWORK_NAME, STATUS_OBJECT_NAME_NOT_FOUND, etc.
                            name to 0
                        }
                    } catch (e: Exception) {
                        Log.w("SmbService", "Probing share '$name' failed: ${e.message}")
                        name to 0
                    }
                }
            }

            val items = mutableListOf<Map<String, Any>>()
            for ((future, name) in futures.zip(uniqueNames)) {
                try {
                    val (_, status) = future.get(5, TimeUnit.SECONDS)
                    if (status > 0) {
                        if (status == 1) {
                            Log.i("SmbService", "Found share: $name (accessible)")
                        }
                        items.add(mapOf(
                            "name" to name,
                            "path" to "/$name",
                            "isDirectory" to true,
                            "size" to 0L,
                            "modified" to 0L
                        ))
                    }
                } catch (e: java.util.concurrent.TimeoutException) {
                    Log.w("SmbService", "Probing share '$name' timed out after 5s")
                    future.cancel(true)
                } catch (e: Exception) {
                    Log.w("SmbService", "Probing share '$name' failed: ${e.message}")
                    future.cancel(true)
                }
            }

            items.sortBy { (it["name"] as String).lowercase() }
            Log.i("SmbService", "Probing found ${items.size} shares")
            if (deniedShares.isNotEmpty()) {
                val deniedLabel = deniedShares.take(10).joinToString(", ")
                diag?.append("  其中无权限(存在但被拒): $deniedLabel\n")
            }
            return items
        } finally {
            executor.shutdownNow()
        }
    }

    /**
     * Creates a directory at [path] inside the connected share.
     */
    fun createDirectory(sessionId: String, path: String): Boolean {
        val entry = sessions[sessionId] ?: throw Exception("Invalid or disconnected session id")
        var lastErr: Exception? = null
        for (attempt in 1..3) {
            try {
                val (shareName, pathInShare) = resolveShareAndPath(path)
                if (shareName.isEmpty()) throw Exception("Invalid path: no share name specified")
                val share = getShare(entry, shareName)
                share.mkdir(pathInShare)
                return true
            } catch (e: Exception) {
                lastErr = e
                // 协议级错误（如目录已存在 STATUS_OBJECT_NAME_COLLISION）不重试，
                // 保持原有「已存在视为成功」的上层判定语义。
                if (!isTransportFailure(e)) {
                    throw Exception("Failed to create directory '$path': ${e.message}", e)
                }
                Log.w("SmbService", "SMB createDirectory transport failure (attempt $attempt): ${e.message}")
                reconnectSession(sessionId, force = true)
            }
        }
        throw Exception("Failed to create directory '$path': ${lastErr?.message}", lastErr)
    }

    /**
     * Creates an empty regular file at [path] inside the connected share.
     * The file is opened with FILE_CREATE so the call fails if it already exists.
     */
    fun createFile(sessionId: String, path: String): Boolean {
        val entry = sessions[sessionId] ?: throw Exception("Invalid or disconnected session id")
        val (shareName, pathInShare) = resolveShareAndPath(path)
        if (shareName.isEmpty()) throw Exception("Invalid path: no share name specified")

        return try {
            val share = getShare(entry, shareName)
            val file = share.openFile(
                pathInShare,
                EnumSet.of(AccessMask.GENERIC_WRITE),
                null,
                allShareAccess(),
                SMB2CreateDisposition.FILE_CREATE,
                null
            )
            try {
                // nothing to write - the act of opening with FILE_CREATE produces an empty file
            } finally {
                file.close()
            }
            true
        } catch (e: Exception) {
            throw Exception("Failed to create file '$path': ${e.message}", e)
        }
    }

    /**
     * Deletes the entry at [path]. When [isDir] is true the deletion is performed
     * recursively so non-empty directories are also removed.
     *
     * 实现说明：
     * smbj 0.13.0 的 deleteOnClose() 在某些 SMB 服务器（Samba、部分 NAS）上不可靠，
     * 因为它依赖 FILE_DISPOSITION_INFORMATION + SetInformation，而某些服务器对此处理不正确。
     *
     * 本实现采用两步删除策略：
     * 1. 首选方式：使用 FILE_DELETE_ON_CLOSE disposition 直接在打开时标记删除
     * 2. 回退方式：若首选失败，使用 GENERIC_WRITE + deleteOnClose() 作为备选
     *
     * 这样能兼容绝大多数 SMB 服务器实现。
     */
    fun delete(sessionId: String, path: String, isDir: Boolean): Boolean {
        val entry = sessions[sessionId] ?: throw Exception("Invalid or disconnected session id")
        // 与 uploadFile / downloadFile 对称：轻 NAS / 路由器 SMB 固件在连续大文件
        // 操作后偶发对单条请求停止响应（smbj Promise.retrieve 抛
        // SMBRuntimeException: TimeoutException: Timeout expired），此时 TCP 往往
        // 仍 ESTABLISHED，必须强制重连后重试，否则一次停滞就直接把删除报给用户。
        var lastErr: Exception? = null
        for (attempt in 1..3) {
            try {
                val (shareName, pathInShare) = resolveShareAndPath(path)
                if (shareName.isEmpty()) throw Exception("Invalid path: no share name specified")
                val share = getShare(entry, shareName)
                val shareAccess = allShareAccess()
                if (isDir) {
                    deleteDirectoryRecursive(share, pathInShare, shareAccess)
                } else {
                    deleteFileReliable(share, pathInShare, shareAccess)
                }
                return true
            } catch (e: Exception) {
                lastErr = e
                if (!isTransportFailure(e)) {
                    throw Exception("Failed to delete '$path': ${e.message}", e)
                }
                Log.w("SmbService", "SMB delete transport failure (attempt $attempt): ${e.message}")
                reconnectSession(sessionId, force = true)
            }
        }
        throw Exception("Failed to delete '$path': ${lastErr?.message}", lastErr)
    }

    /**
     * 可靠的文件删除方法，采用两步策略兼容不同 SMB 服务器
     */
    private fun deleteFileReliable(
        share: DiskShare,
        pathInShare: String,
        shareAccess: Set<SMB2ShareAccess>
    ) {
        // 策略 1：使用 FILE_DELETE_ON_CLOSE disposition，打开时即标记删除
        // 这是最可靠的方式，直接在 SMB2 CREATE 请求中设置删除标记
        try {
            val file = share.openFile(
                pathInShare,
                EnumSet.of(AccessMask.DELETE, AccessMask.FILE_READ_ATTRIBUTES),
                null,
                shareAccess,
                SMB2CreateDisposition.FILE_OPEN,
                null
            )
            try {
                file.deleteOnClose()
            } finally {
                file.close()
            }
            return
        } catch (e: Exception) {
            // 传输层停滞/超时（Timeout expired、断线等）交给外层 delete 的
            // 强制重连重试，不要在策略 2 上再白等一个 60s SO 超时。
            if (isTransportFailure(e)) throw e
            // 策略 1 失败（多为协议级权限/掩码问题），尝试策略 2
        }

        // 策略 2：使用 GENERIC_WRITE + deleteOnClose()
        // 某些服务器要求 GENERIC_WRITE 而非 DELETE 访问掩码
        val file = share.openFile(
            pathInShare,
            EnumSet.of(AccessMask.GENERIC_WRITE, AccessMask.FILE_READ_ATTRIBUTES),
            null,
            shareAccess,
            SMB2CreateDisposition.FILE_OPEN,
            null
        )
        try {
            file.deleteOnClose()
        } finally {
            file.close()
        }
    }

    /**
     * Recursively deletes [pathInShare] and everything underneath it. Each
     * entry is opened with DELETE access and marked for delete-on-close.
     */
    private fun deleteDirectoryRecursive(
        share: DiskShare,
        pathInShare: String,
        shareAccess: Set<SMB2ShareAccess>
    ) {
        val listing: List<FileIdBothDirectoryInformation> = share.list(pathInShare)
        for (info in listing) {
            val name = info.fileName
            if (name == "." || name == "..") continue
            val childPath = if (pathInShare.isEmpty()) name else "$pathInShare\\$name"
            val isDirectory = (info.fileAttributes and FILE_ATTRIBUTE_DIRECTORY_BIT) != 0L
            if (isDirectory) {
                deleteDirectoryRecursive(share, childPath, shareAccess)
            } else {
                deleteFileReliable(share, childPath, shareAccess)
            }
        }
        // 删除目录本身
        val dir = share.openDirectory(
            pathInShare,
            EnumSet.of(AccessMask.DELETE, AccessMask.GENERIC_WRITE),
            null,
            shareAccess,
            SMB2CreateDisposition.FILE_OPEN,
            null
        )
        try {
            dir.deleteOnClose()
        } catch (e: Exception) {
            // 回退：尝试不带 GENERIC_WRITE
            dir.close()
            val dir2 = share.openDirectory(
                pathInShare,
                EnumSet.of(AccessMask.DELETE),
                null,
                shareAccess,
                SMB2CreateDisposition.FILE_OPEN,
                null
            )
            try {
                dir2.deleteOnClose()
            } finally {
                dir2.close()
            }
            return
        }
        dir.close()
    }

    /**
     * Renames [oldPath] to [newPath]. Both paths must live inside the same share.
     */
    fun rename(sessionId: String, oldPath: String, newPath: String): Boolean {
        val entry = sessions[sessionId] ?: throw Exception("Invalid or disconnected session id")
        val (oldShareName, oldPathInShare) = resolveShareAndPath(oldPath)
        val (newShareName, newPathInShare) = resolveShareAndPath(newPath)
        if (oldShareName.isEmpty()) throw Exception("Invalid old path: no share name specified")
        if (newShareName.isEmpty()) throw Exception("Invalid new path: no share name specified")
        if (oldShareName != newShareName) throw Exception("Cross-share rename is not supported")

        // SMB2 通过 SetInfo(FILE_RENAME_INFORMATION) 改名时，服务端要求打开句柄
        // 必须带 DELETE 访问权 —— 只开 GENERIC_WRITE 会被 Windows 共享 / Samba
        // 直接拒 STATUS_ACCESS_DENIED(0xc0000022)「SetInfo failed」，与账号权限
        // 无关。与 deleteFileReliable 同款双策略：极少数服务器拒 DELETE 掩码时
        // 退回 GENERIC_WRITE 再试一次。
        var lastError: Exception? = null
        for (access in listOf(
            EnumSet.of(AccessMask.DELETE, AccessMask.FILE_READ_ATTRIBUTES),
            EnumSet.of(AccessMask.GENERIC_WRITE, AccessMask.FILE_READ_ATTRIBUTES)
        )) {
            try {
                val share = getShare(entry, oldShareName)
                val diskEntry = share.open(
                    oldPathInShare,
                    access,
                    null,
                    allShareAccess(),
                    SMB2CreateDisposition.FILE_OPEN,
                    null
                )
                try {
                    diskEntry.rename(newPathInShare)
                } finally {
                    diskEntry.close()
                }
                return true
            } catch (e: Exception) {
                lastError = e
            }
        }
        throw Exception("Failed to rename '$oldPath' to '$newPath': ${lastError?.message}", lastError)
    }

    // ──────────────────────────────────────────────────────────────────────
    // 流水线化传输（SMB2 多请求在途，跑满千兆带宽）
    //
    // smbj 的同步 SmbFileOutputStream / SmbFileInputStream 每发一笔 SMB2
    // READ/WRITE 就等待服务端响应（单飞），有效吞吐 ≈ 单请求大小 / RTT。当 NAS 的
    // SMB MTU 上限为 64KB（未启用 Large MTU）时，单飞仅 ~30-40MB/s。改用底层
    // writeAsync / readAsync（返回 Future），以滑动窗口保持多笔请求在途，吞吐 ≈
    // 窗口数 × 单请求大小 / RTT，可轻松跑满 100MB/s。每笔请求带自身绝对 offset，
    // 顺序无关，SMB2 按 offset 落盘/读取。
    // ──────────────────────────────────────────────────────────────────────

    fun downloadFile(sessionId: String, remotePath: String, localPath: String, pipelined: Boolean = true): Boolean {
        // 逐连接「多线程传输」开关：关闭时直接用单连接顺序流，跳过 pipelined
        // 并行读（默认 pipelined=true 保持旧行为；旧 SMB 连接迁移已补 true）。
        if (!pipelined) {
            return downloadFileStreamed(sessionId, remotePath, localPath)
        }
        // 断线自动重连 + 断点续传（用户反馈：大文件传输中连接断开报 Broken pipe，
        // 数 GB 从头重来）。传输层失败（SocketException / TransportException /
        // 在途响应超时）时重建会话并从本地已下载字节数续传。
        // 2026-12-17：路由器轻 NAS 在传输尾段可能反复停滞（暂停响应刷盘），
        // 重试 1 次不够 —— 改为最多 3 次尝试（每次从更高的已落盘偏移续传，
        // 单调收敛）；取消状态优先，非传输层错误（SMBApiException 协议级）
        // 重试无意义，直接走 streamed 兜底。
        var lastErr: Exception? = null
        val entry = sessions[sessionId] ?: throw Exception("Invalid or disconnected session id")
        val hostKey = "${entry.host}:${entry.port}"
        // 降级记忆起步：本会话或本主机此前已确认「拒收大 PDU」时，直接用
        // 64KB 合规块传输，不再每个文件都先撞一次 20s 停滞超时（2026-12-17
        // 用户复测：几 KB 的文件也要等几分钟，速率掉到 B 级）。
        var legacy = entry.legacyChunks || (legacyHosts[hostKey] ?: false)
        for (attempt in 1..3) {
            // 取消检查前移：重连/重试都别在已取消的传输上继续空耗
            if (isCancelled(sessionId)) throw Exception("Cancelled")
            try {
                val resumeFrom = if (attempt == 1) 0L
                else java.io.File(localPath).takeIf { it.exists() }?.length() ?: 0L
                if (attempt > 1) {
                    Log.w("SmbService", "SMB download retry #$attempt resumeFrom=$resumeFrom legacy=$legacy")
                }
                return downloadFilePipelined(sessionId, remotePath, localPath, resumeFrom, legacyChunks = legacy)
            } catch (e: Exception) {
                lastErr = e
                if (isCancelled(sessionId)) throw e
                if (!isTransportFailure(e)) break
                Log.w("SmbService", "SMB download transport failure (attempt $attempt): ${e.message}")
                // 在途响应超时（服务器停滞）→ 降级 64KB 合规块重试；真断线保持原配置。
                // 同时写入会话/主机记忆，后续传输不再交这笔「学费」
                if (rootCauseIsTimeout(e) && !legacy) {
                    legacy = true
                    entry.legacyChunks = true
                    legacyHosts[hostKey] = true
                }
                // 强制重建连接：停滞时 TCP 仍存活，复用旧连接只会继续白等
                reconnectSession(sessionId, force = true)
            }
        }
        // 流式兜底前尽力重连一次（会话已死时 streamed 同样会失败，这里只是给它机会）
        try { reconnectSession(sessionId, force = true) } catch (_: Throwable) {}
        try {
            return downloadFileStreamed(sessionId, remotePath, localPath)
        } catch (e: Exception) {
            Log.w("SmbService", "streamed SMB download also failed: ${e.message}")
            // 保留首因 + 各次尝试信息，方便应用内诊断日志定位停滞环节
            throw Exception(
                "SMB download failed after retries: last=${e.message}, first=${lastErr?.message}",
                e
            )
        }
    }

    fun uploadFile(sessionId: String, localPath: String, remotePath: String): Boolean {
        // 使用流水线写入（window=4）替代单线程同步写入。
        //
        // 单线程 file.write() 的问题：每次 WRITE 请求需等待服务器响应后才发下一个，
        // 在高延迟网络（Wi-Fi RTT 2-5ms）下吞吐被限制在 ~200-500MB/s，无法跑满千兆。
        //
        // 流水线 window=4 允许 4 个 WRITE 请求同时在途（4MB 数据），理论吞吐提升 4 倍，
        // 同时避免 window=16 时服务器响应洪峰导致的带宽浪费（飞牛 NAS 实测 window=16
        // 时服务器上行被协议开销吞掉 90%）。
        //
        // 断线自动重连 + 断点续传（与 downloadFile 对称）：TCP 断开（Broken pipe /
        // Connection reset）时重建会话，以 FILE_OPEN_IF 打开远端残留文件查询已写入
        // 大小，从该偏移继续写；在途响应超时（服务器停滞）时降级 64KB 合规块重试。
        // 最多 3 次尝试，取消状态优先。
        var lastErr: Exception? = null
        val entry = sessions[sessionId] ?: throw Exception("Invalid or disconnected session id")
        val hostKey = "${entry.host}:${entry.port}"
        // 降级记忆起步（与 downloadFile 对称）：已知拒收大 PDU 的主机直接
        // 64KB 合规块上传，避免每个文件首试大块白等 20s
        var legacy = entry.legacyChunks || (legacyHosts[hostKey] ?: false)
        for (attempt in 1..3) {
            if (isCancelled(sessionId)) throw Exception("Cancelled")
            try {
                // -1 = 打开远端文件后查询实际已写入大小再决定续传起点
                val resume = if (attempt == 1) 0L else -1L
                if (attempt > 1) {
                    Log.w("SmbService", "SMB upload retry #$attempt legacy=$legacy")
                }
                return uploadFilePipelined(sessionId, localPath, remotePath, resume, legacyChunks = legacy)
            } catch (e: Exception) {
                lastErr = e
                if (isCancelled(sessionId) || !isTransportFailure(e)) throw e
                Log.w("SmbService", "SMB upload transport failure (attempt $attempt): ${e.message}")
                // 在途响应超时（服务器停滞）→ 降级 64KB 合规块重试，
                // 并写入会话/主机记忆，后续传输不再重交学费
                if (rootCauseIsTimeout(e) && !legacy) {
                    legacy = true
                    entry.legacyChunks = true
                    legacyHosts[hostKey] = true
                }
                reconnectSession(sessionId, force = true)
            }
        }
        throw lastErr ?: Exception("SMB upload failed")
    }

    private fun uploadFilePipelined(sessionId: String, localPath: String, remotePath: String, resumeFrom: Long = 0L, legacyChunks: Boolean = false): Boolean {
        val entry = sessions[sessionId] ?: throw Exception("Invalid or disconnected session id")
        val (shareName, pathInShare) = resolveShareAndPath(remotePath)
        if (shareName.isEmpty()) throw Exception("Invalid path: no share name specified")
        val localFile = java.io.File(localPath)
        if (!localFile.exists()) throw Exception("Local file does not exist: $localPath")
        val share = getShare(entry, shareName)
        // 续传模式（resumeFrom != 0）：先以 FILE_OPEN_IF 打开远端残留文件，
        // 查询服务端实际已落盘的大小。只有「远端 0 < 已写入 ≤ 本地大小」才值得
        // 从该偏移续写；远端为空、比本地还大（异常状态）等一律关闭句柄，
        // 走下面的 FILE_OVERWRITE_IF 截断重传，绝不可能产生错位内容。
        var resumed: File? = null
        var startOffset = 0L
        if (resumeFrom != 0L) {
            val probe = share.openFile(
                pathInShare,
                EnumSet.of(AccessMask.GENERIC_WRITE),
                null,
                allShareAccess(),
                SMB2CreateDisposition.FILE_OPEN_IF,
                null
            )
            val remoteSize = try {
                probe.getFileInformation(FileStandardInformation::class.java).endOfFile
            } catch (_: Exception) {
                0L
            }
            if (remoteSize in 1..localFile.length()) {
                startOffset = remoteSize
                resumed = probe
            } else {
                try { probe.close() } catch (_: Exception) {}
            }
        }
        val file: File = resumed ?: share.openFile(
            pathInShare,
            EnumSet.of(AccessMask.GENERIC_WRITE),
            null,
            allShareAccess(),
            SMB2CreateDisposition.FILE_OVERWRITE_IF,
            null
        )
        val maxWrite = entry.connection.getNegotiatedProtocol().getMaxWriteSize()
        // chunkSize 用 1MB。注意 smbj 0.14.0 的 SMB2MultiCreditPacket
        // 把每条 SMB2 消息钉死 64KB：每个 1MB writeAsync 内部拆成 16 条
        // 64KB 消息（与协商 Large MTU 无关）。
        val chunkSize = if (legacyChunks) 64 * 1024
                        else if (maxWrite < 1024 * 1024) maxWrite
                        else 1024 * 1024
        // window=4（4MB 在途 = 64 条 64KB 消息）。
        // legacyChunks=true（停滞降级模式）：64KB 标准块 × window=16，
        // 规避 smbj 无 LargeMTU 协商下 >64KB 消息被 ksmbd 类固件拒收的问题
        // （与 downloadFilePipelined 同因同策，见其注释）。
        // ⚠️ 2026-12-10 终端用户版本级 A/B 实测：本配置（window=4 + copyOf +
        // 2MB 预取）是上传最快版本；当日曾试过 window=6 + 缓冲池 + 4MB 预取，
        // 用户反馈为「负优化」（该 NAS 对在途消息数敏感：历史上 window=16 时
        // 上行被协议开销吞 90%；96 条并发比 64 条再退一档）。禁止盲目加深
        // window；如需再优化，必须提供与已知最优配置的 A/B 对比包。
        val window = if (legacyChunks) 16 else 4
        // RandomAccessFile 而非 InputStream：续传需要 seek 到已写入偏移。
        // 1MB 一块循环读，本地读取开销可忽略。
        val raf = java.io.RandomAccessFile(localFile, "r")
        if (startOffset > 0L) raf.seek(startOffset)
        val pending = java.util.ArrayDeque<Future<Long>>()
        val buf = ByteArray(chunkSize)
        var offset = startOffset
        var uploaded: Long = startOffset
        var cancelled = false
        transferProgress[sessionId] = startOffset
        try {
            while (true) {
                while (pending.size < window) {
                    val n = raf.read(buf)
                    if (n <= 0) break
                    // 每笔请求用独立副本（copyOf），避免复用 buf 与在途异步写竞争
                    // —— smbj 在 send 线程序列化时才把数据拷进报文（writeTo 晚于
                    // writeAsync 返回），缓冲区在响应到达前不可复用。
                    // writeAsync 真实签名是 (data, fileOffset, bufferOffset, length)：
                    // 内部构造 ArrayByteChunkProvider(data, bufferOffset, remaining,
                    // fileOffset)。bufferOffset 必须传 0（从副本数组开头读），
                    // length 传实际读到的 n——此前误把长度传给 bufferOffset，
                    // 解码器从数组末尾开始读，System.arraycopy 越界
                    // （srcPos=src.length=1048576, dst.length=65536），SMB 上传
                    // 一发请求即崩。
                    val data = buf.copyOf(n)
                    pending.add(file.writeAsync(data, offset, 0, data.size))
                    offset += n
                }
                if (pending.isEmpty()) break
                try {
                    uploaded += awaitPending(sessionId, pending.removeFirst())
                } catch (e: Exception) {
                    if (isCancelled(sessionId)) { cancelled = true; break }
                    throw e
                }
                transferProgress[sessionId] = uploaded
                if (isCancelled(sessionId)) { cancelled = true; break }
            }
            return !cancelled
        } finally {
            try { raf.close() } catch (_: Exception) {}
            closeWithWatchdog(entry, file)
        }
    }

    private fun downloadFilePipelined(sessionId: String, remotePath: String, localPath: String, resumeFrom: Long = 0L, legacyChunks: Boolean = false): Boolean {
        val entry = sessions[sessionId] ?: throw Exception("Invalid or disconnected session id")
        val (shareName, pathInShare) = resolveShareAndPath(remotePath)
        if (shareName.isEmpty()) throw Exception("Invalid path: no share name specified")
        val share = getShare(entry, shareName)
        val file = share.openFile(
            pathInShare,
            EnumSet.of(AccessMask.GENERIC_READ),
            null,
            allShareAccess(),
            SMB2CreateDisposition.FILE_OPEN,
            null
        )
        val localFile = java.io.File(localPath)
        localFile.parentFile?.mkdirs()
        // 远端文件大小（权威终点）：只查一次，续传校验与「读请求队列上限」都用它。
        //
        // 2026-12-17 用户复测根因（几 KB 文件也要等几分钟、速率一路掉到 B/s）：
        // 旧实现固定把 window 个读请求排满（4~16 个），小文件的越界读整段落在
        // EOF 之后；路由器类服务端（OpenWrt ksmbd / 轻 NAS）对「超出 EOF 的
        // READ」常常直接不应答。于是数据早在第一块就写完了（进度停在
        // 8.5KB/8.5KB），却要逐个等 20s 在途超时把整窗越界读耗尽才收尾，
        // 期间速度自然一路衰减到 0。知道真实大小后，读请求永远不会越过终点，
        // 小文件只发 1 笔读请求，写完立即返回。
        // 查询失败（个别服务端不支持 FileStandardInformation）退回 -1，
        // 仍按「短读判 EOF」的老逻辑走。
        val remoteSize: Long = try {
            file.getFileInformation(FileStandardInformation::class.java).endOfFile
        } catch (_: Exception) {
            -1L
        }
        // 续传校验：远端实际大小 ≥ resumeFrom 才续；否则从 0 截断重下。
        // 本地已有前缀（pipelined 按 offset 连续落盘），append 模式接着写。
        var startOffset = 0L
        var append = false
        if (resumeFrom > 0L) {
            if (remoteSize >= resumeFrom) {
                startOffset = resumeFrom
                append = true
            }
        }
        // 未知大小记 -1：>0 时按「已落盘 ≥ 终点」判定完成，而不是靠短读猜 EOF。
        // 注意必须要求 remoteSize > 0：个别服务端对 FileStandardInformation
        // 返回空信息（0 而非抛错），若把 0 当终点会直接把文件当「已传完」，
        // 落盘成 0 字节的假成功文件。0 一律退回「短读判 EOF」的老逻辑。
        val endOffset = if (remoteSize > 0 && remoteSize >= startOffset) remoteSize else -1L
        val maxRead = entry.connection.getNegotiatedProtocol().getMaxReadSize()
        // 与上传对称：单请求 1MB + window=4，在途数据量仍是 4MB，但请求数从 16 降到 4。
        //
        // 原实现 256KB × window=16 会让服务器同时回送 16 份 SMB2 READ 响应。
        // 这与此前上传 window=16 的瓶颈同源：飞牛等 NAS 上 16 路并发响应形成
        // 洪峰，协议开销/重传吞掉带宽，下载速率上不去。放大单请求到 1MB 并把
        // 窗口降到 4，既减少服务端压力，又保持 4MB 在途数据跑满千兆。
        // 若服务器协商的 maxRead 小于 1MB，则按上限收敛（短读 EOF 判断仍成立）。
        //
        // legacyChunks=true（停滞降级模式）：smbj 不协商 SMB2 LargeMTU
        // （MULTI_CREDIT 上下文，0.14.0 未实现），>64KB 的单消息对严格校验
        // 的固件（如 OpenWrt ksmbd：`PDU length(N) exceeded maximum allowed
        // pdu size(16384)`）是不合规的——请求被静默丢弃后服务器"晾着"所有
        // 后续请求，表现为传输尾段停滞。降级为 64KB 标准块（单 credit 上限，
        // 全固件合规）× window=16 并行，保持约 1MB 在途。
        val chunkSize = if (legacyChunks) 64 * 1024
                        else if (maxRead < 1024 * 1024) maxRead
                        else 1024 * 1024
        val window = if (legacyChunks) 16 else 4
        // append=true 续传（保留本地前缀），false 从头（FileOutputStream 截断）
        val out = java.io.FileOutputStream(localFile, append)
        // 每笔在途读同时记住「offset + 请求长度」：终点已知时长度的上限会被
        // 收敛到剩余字节，判 EOF 不能再拿固定 chunkSize 做比较。
        val pending =
            java.util.ArrayDeque<Triple<Future<SMB2ReadResponse>, Long, Int>>()
        val completed = java.util.ArrayDeque<Pair<Long, ByteArray>>()
        var readOffset: Long = startOffset
        var nextOffset: Long = startOffset
        var downloaded: Long = startOffset
        var ok = true
        var eof = false
        transferProgress[sessionId] = startOffset
        try {
            while (true) {
                // 只对「终点之前」的区间发读请求：终点已知时绝不排越界读，
                // 否则对不应答越界读的服务端会白等满窗 20s 在途超时。
                while (!eof && pending.size < window) {
                    val len = if (endOffset >= 0) {
                        val remaining = endOffset - readOffset
                        if (remaining <= 0) {
                            eof = true
                            break
                        }
                        minOf(chunkSize.toLong(), remaining).toInt()
                    } else {
                        chunkSize
                    }
                    pending.add(
                        Triple(smbFileReadAsync(file, readOffset, len), readOffset, len)
                    )
                    readOffset += len
                }
                if (pending.isEmpty()) break
                val (fut, off, reqLen) = pending.removeFirst()
                val resp: SMB2ReadResponse? = try {
                    awaitPending(sessionId, fut)
                } catch (e: SMBApiException) {
                    // 读到文件尾（STATUS_END_OF_FILE）时 readAsync 可能抛此异常
                    eof = true
                    null
                } catch (e: Exception) {
                    if (isCancelled(sessionId)) { ok = false }
                    throw e
                }
                if (resp == null) break
                val dataLen = resp.getDataLength()
                if (dataLen <= 0) { eof = true; break }
                completed.add(off to resp.getData().copyOf(dataLen))
                // 把已连续到达的块按 offset 顺序落盘，乱序到达的块在 completed 中等待
                while (completed.isNotEmpty() && completed.first().first == nextOffset) {
                    val (_, d) = completed.removeFirst()
                    out.write(d)
                    nextOffset += d.size
                    downloaded += d.size
                    transferProgress[sessionId] = downloaded
                }
                if (endOffset >= 0) {
                    // 终点已知：以「已落盘 ≥ 终点」为准，不靠短读猜 EOF
                    if (nextOffset >= endOffset) eof = true
                    else if (dataLen < reqLen) {
                        // 个别固件对大块请求会中途短读（不是 EOF）：丢弃已越界的
                        // 在途读，从实际落盘偏移重发，避免漏数据/错位。
                        pending.clear()
                        readOffset = nextOffset
                    }
                } else if (dataLen < reqLen) {
                    // 短读说明已到文件尾（SMB2 READ 仅在 EOF 才返回不足请求长度的数据）
                    eof = true
                }
                if (isCancelled(sessionId)) { ok = false; break }
            }
            // 排空剩余在途读，再按 offset 排序写出尾部。
            //
            // 已知终点时正常走向是「读完终点内所有块」后自然退出（pending 已空）；
            // 未知终点（靠短读判 EOF）时，队列里剩的都是 EOF 之后的越界读，
            // 服务端可能永不应答 —— 因此只给一个很短的收尾预算，绝不按 20s
            // 在途超时逐个白等（这是「小文件几 KB 也卡几分钟」的直接原因）。
            val drainDeadline = System.currentTimeMillis() + 2_000L
            while (pending.isNotEmpty()) {
                val (fut, off, _) = pending.removeFirst()
                val remaining = drainDeadline - System.currentTimeMillis()
                if (remaining <= 0) continue // 不再等待，交给后台 close 清理
                try {
                    val resp = fut.get(remaining, TimeUnit.MILLISECONDS)
                    val dataLen = resp.getDataLength()
                    if (dataLen > 0) completed.add(off to resp.getData().copyOf(dataLen))
                } catch (_: Exception) {}
            }
            completed.sortedBy { it.first }.forEach { (_, d) ->
                out.write(d)
                downloaded += d.size
                transferProgress[sessionId] = downloaded
            }
            if (endOffset >= 0 && nextOffset < endOffset) {
                // 终点已知却没写满：视为传输未完成，交给上层重连+断点续传
                throw Exception("SMB download incomplete: $nextOffset/$endOffset")
            }
            out.flush()
            return ok && !isCancelled(sessionId)
        } finally {
            try { out.close() } catch (_: Exception) {}
            closeInBackground(entry, file)
            if (!ok) try { localFile.delete() } catch (_: Exception) {}
        }
    }

    private fun downloadFileStreamed(sessionId: String, remotePath: String, localPath: String): Boolean {
        val entry = sessions[sessionId] ?: throw Exception("Invalid or disconnected session id")
        val (shareName, pathInShare) = resolveShareAndPath(remotePath)
        if (shareName.isEmpty()) throw Exception("Invalid path: no share name specified")

        return try {
            val share = getShare(entry, shareName)
            val file = share.openFile(
                pathInShare,
                EnumSet.of(AccessMask.GENERIC_READ),
                null,
                allShareAccess(),
                SMB2CreateDisposition.FILE_OPEN,
                null
            )
            val success: Boolean = try {
                val localFile = java.io.File(localPath)
                localFile.parentFile?.mkdirs()
                file.getInputStream().use { input ->
                    localFile.outputStream().use { output ->
                        // 与 uploadFile 对称的单线程顺序读写。
                        //
                        // 原实现使用「预取线程 + LinkedBlockingQueue + 主线程消费」双缓冲模型，
                        // 但 smbj 的 SMB2FileInputStream 内部已通过 SMB2 READ 批量预取并缓冲数据，
                        // 外层双缓冲不仅无法重叠网络与磁盘 I/O（队列容量仅 4，预取线程在队列满时
                        // Thread.sleep 让步），还引入了：
                        //   - 每块 1MB 的 buf.copyOf(n) 内存拷贝
                        //   - LinkedBlockingQueue 的 offer/poll 锁竞争
                        //   - 预取与写入实际串行执行（未真正并行）
                        // 这些开销在高速局域网下使下载速率只能跑到带宽的 2/3，而上传（单线程
                        // 直接写）反而跑满带宽。改为与上传对称的单线程模型后，下载速率与上传持平。
                        //
                        // 取消响应：循环中每 1MB 检查一次取消标志；正常网络条件下 read() 很快
                        // 返回（千兆下约 10ms/MB），取消延迟在亚秒级。网络停滞时由 SO_TIMEOUT
                        // (60s) 兜底超时。
                        val buffer = ByteArray(1024 * 1024)
                        var ok = true
                        while (true) {
                            if (isCancelled(sessionId)) {
                                try { localFile.delete() } catch (_: Exception) {}
                                ok = false
                                break
                            }
                            val n = try { input.read(buffer) } catch (_: Throwable) { -1 }
                            if (n == -1) break
                            if (isCancelled(sessionId)) {
                                try { localFile.delete() } catch (_: Exception) {}
                                ok = false
                                break
                            }
                            output.write(buffer, 0, n)
                        }
                        output.flush()
                        ok
                    }
                }
            } finally {
                closeInBackground(entry, file)
            }
            success
        } catch (e: Exception) {
            throw Exception("Failed to download file '$remotePath' to '$localPath': ${e.message}", e)
        }
    }

    /**
     * 下载远程文件指定字节范围到本地，用于生成缩略图等只需文件头部的场景。
     *
     * 使用 smbj 的 SMB2FileInputStream.skip(startByte) 跳过起始字节（仅更新内部
     * readOffset，不实际读取数据，后续 read() 会从新偏移发起 SMB2 READ 请求），
     * 然后只读取 [length] 字节即停止，避免下载完整大文件。
     */
    fun downloadRange(sessionId: String, remotePath: String, localPath: String, startByte: Long, length: Long): Boolean {
        val entry = sessions[sessionId] ?: throw Exception("Invalid or disconnected session id")
        val (shareName, pathInShare) = resolveShareAndPath(remotePath)
        if (shareName.isEmpty()) throw Exception("Invalid path: no share name specified")

        return try {
            val share = getShare(entry, shareName)
            val file = share.openFile(
                pathInShare,
                EnumSet.of(AccessMask.GENERIC_READ),
                null,
                allShareAccess(),
                SMB2CreateDisposition.FILE_OPEN,
                null
            )
            try {
                val localFile = java.io.File(localPath)
                localFile.parentFile?.mkdirs()
                file.getInputStream().use { input ->
                    // 跳过起始字节：smbj 的 skip() 仅更新内部 readOffset，不获取数据
                    if (startByte > 0) {
                        var remaining = startByte
                        while (remaining > 0) {
                            val skipped = input.skip(remaining)
                            if (skipped <= 0) break
                            remaining -= skipped
                        }
                    }
                    localFile.outputStream().use { output ->
                        val buffer = ByteArray(1024 * 1024)
                        var downloaded = 0L
                        var bytesRead: Int
                        while (input.read(buffer).also { bytesRead = it } != -1) {
                            if (downloaded + bytesRead > length) {
                                // 只写入剩余需要的字节数
                                output.write(buffer, 0, (length - downloaded).toInt())
                                downloaded = length
                                break
                            }
                            output.write(buffer, 0, bytesRead)
                            downloaded += bytesRead
                            if (downloaded >= length) break
                        }
                        output.flush()
                    }
                }
            } finally {
                closeInBackground(entry, file)
            }
            true
        } catch (e: Exception) {
            throw Exception("Failed to download range '$remotePath' [$startByte..${startByte + length}]: ${e.message}", e)
        }
    }

    /**
     * Uploads the local file at [localPath] to [remotePath] inside the share.
     * An existing remote file is overwritten (FILE_OVERWRITE_IF).
     *
     * 大文件优化：
     * - 使用 64KB 缓冲区分块写入（默认 8KB 太小，SMB2 每次请求仅发 8KB 效率极低）
     * - 显式 flush 输出流，避免 smbj 缓冲过多数据导致 OOM
     * - 捕获中途写入异常，确保 file handle 在 finally 中关闭，避免远程句柄泄漏
     */
    private fun uploadFileStreamed(sessionId: String, localPath: String, remotePath: String): Boolean {
        val entry = sessions[sessionId] ?: throw Exception("Invalid or disconnected session id")
        val (shareName, pathInShare) = resolveShareAndPath(remotePath)
        if (shareName.isEmpty()) throw Exception("Invalid path: no share name specified")

        // 记录已写入字节数（供 Dart 端安全轮询进度），传输结束（成功/取消/异常）时清理。
        transferProgress[sessionId] = 0L
        var cancelled = false
        var uploadOk = true
        try {
            val share = getShare(entry, shareName)
            val file = share.openFile(
                pathInShare,
                EnumSet.of(AccessMask.GENERIC_WRITE),
                null,
                allShareAccess(),
                SMB2CreateDisposition.FILE_OVERWRITE_IF,
                null
            )
            try {
                val localFile = java.io.File(localPath)
                if (!localFile.exists()) throw Exception("Local file does not exist: $localPath")

                // 用 file.write() 同步方法替代 writeAsync().get() 和 getOutputStream()。
                //
                // writeAsync().get() 的问题：writeAsync 内部有 while(provider.isAvailable())
                // 循环，如果 chunkSize 与 maxWriteSize 不匹配会自动发出多个异步请求并堆积，
                // Future 机制导致请求/响应乱序堆积，反而增加服务器上行（响应）流量。
                //
                // getOutputStream() 的问题：FileOutputStream 在 close() 时发送额外 FLUSH
                // 请求和可能的 SET_INFO 请求，产生上行流量。
                //
                // file.write() 是纯同步方法：发送一个 WRITE 请求 → 等待响应 → 返回。
                // chunkSize 不超过 maxWriteSize 时每次只发一个请求，无额外开销。
                val maxWrite = entry.connection.getNegotiatedProtocol().getMaxWriteSize()
                val chunkSize = when {
                    maxWrite <= 0 -> 1024 * 1024       // 查询失败，用默认 1MB
                    maxWrite < 64 * 1024 -> 64 * 1024  // 太小，用最小 64KB
                    maxWrite > 1024 * 1024 -> 1024 * 1024  // 限制到 1MB
                    else -> maxWrite                   // 用协商值
                }

                localFile.inputStream().use { input ->
                    val buffer = ByteArray(chunkSize)
                    var bytesRead: Int
                    var offset: Long = 0
                    while (input.read(buffer).also { bytesRead = it } != -1) {
                        if (isCancelled(sessionId)) {
                            cancelled = true
                            uploadOk = false
                            return@use
                        }
                        // 同步写入：发一个 WRITE 请求，等响应后再发下一个。
                        // write 签名: (byte[] buffer, long fileOffset, int bufferOffset, int length)
                        file.write(buffer, offset, 0, bytesRead)
                        offset += bytesRead
                        transferProgress[sessionId] = offset
                    }
                }
            } finally {
                closeWithWatchdog(entry, file)
            }
            // 取消时删除远端残留的半截文件（best-effort，避免留下无法使用的碎片）
            if (cancelled) {
                try { delete(sessionId, remotePath, false) } catch (_: Exception) {}
            }
            transferProgress.remove(sessionId)
            return uploadOk && !cancelled
        } catch (e: Exception) {
            transferProgress.remove(sessionId)
            throw Exception("Failed to upload file '$localPath' to '$remotePath': ${e.message}", e)
        }
    }

    /**
     * 取消指定会话的下载/上传操作。
     * 原生层在循环中检查此标志，设置后尽快退出。
     */
    fun cancelTransfer(sessionId: String) {
        cancelFlags[sessionId] = true
        transferProgress.remove(sessionId)
    }

    /**
     * 重置取消标志，供下次传输前调用。
     */
    fun resetCancel(sessionId: String) {
        cancelFlags.remove(sessionId)
        transferProgress.remove(sessionId)
    }

    /** 返回当前会话「上传」已写入的字节数；未上传或已结束返回 -1。供 Dart 侧安全轮询进度。 */
    fun getTransferProgress(sessionId: String): Long {
        return transferProgress[sessionId] ?: -1L
    }

    private fun isCancelled(sessionId: String): Boolean {
        return cancelFlags[sessionId] == true
    }
    fun getFileSize(sessionId: String, remotePath: String): Long {
        val entry = sessions[sessionId] ?: throw Exception("Invalid or disconnected session id")
        val (shareName, pathInShare) = resolveShareAndPath(remotePath)
        if (shareName.isEmpty()) return -1L

        return try {
            val share = getShare(entry, shareName)
            val file = share.openFile(
                pathInShare,
                EnumSet.of(AccessMask.FILE_READ_ATTRIBUTES),
                null,
                allShareAccess(),
                SMB2CreateDisposition.FILE_OPEN,
                null
            )
            try {
                val info = file.getFileInformation(FileStandardInformation::class.java)
                info.endOfFile
            } finally {
                file.close()
            }
        } catch (e: SMBApiException) {
            -1L
        } catch (e: Exception) {
            -1L
        }
    }

    /**
     * Tears down the session identified by [sessionId]: closes every cached
     * share, the session, the connection and the client. Returns false when the
     * session id was unknown.
     */
    fun disconnect(sessionId: String): Boolean {
        // 先置取消标志，让在途的下载/上传尽快干净退出（而非在连接被关闭的瞬间抛异常），
        // 避免退出播放器时因结果交付竞态导致崩溃。
        cancelFlags[sessionId] = true
        transferProgress.remove(sessionId)
        val entry = sessions.remove(sessionId) ?: return false
        try {
            entry.shares.values.forEach { share ->
                try {
                    share.close()
                } catch (e: Exception) {
                    e.printStackTrace()
                }
            }
            entry.shares.clear()
            try { entry.session.close() } catch (e: Exception) { e.printStackTrace() }
            try { entry.connection.close() } catch (e: Exception) { e.printStackTrace() }
            try { entry.client.close() } catch (e: Exception) { e.printStackTrace() }
        } catch (e: Exception) {
            e.printStackTrace()
        }
        return true
    }

    /**
     * 会话是否仍然可用（供 Dart 侧 `LanClient.checkAlive` 调用）。
     *
     * 为什么需要它：Dart 侧只保存自己的「已连接」标记，应用切到后台 / 网络切换
     * 后底层 smbj [Connection] 可能已被系统或服务器回收，标记却仍为 true
     * （假连接）——于是用户的下一次操作必然失败，只能退出连接重进。这里读的是
     * 原生对象的真实状态。
     *
     * 注意：只判连接层是否存活。若连接还在但会话被服务端注销，操作仍会失败，
     * 由 Dart 侧「操作失败 → 重建连接 → 重试一次」兜底（两层配合）。
     */
    fun isAlive(sessionId: String): Boolean {
        val entry = sessions[sessionId] ?: return false
        return try {
            entry.connection.isConnected
        } catch (_: Throwable) {
            false
        }
    }

    /**
     * Returns the [DiskShare] for [shareName], connecting to it lazily and
     * caching the result so repeated operations do not re-open the tree.
     *
     * Self-healing: a cached share can be closed behind our back (smbj tears
     * down tree connects when the session/transport state machine decides to;
     * observed when Android backgrounds the app). Every later operation on the
     * stale object then throws "DiskShare has already been closed" forever,
     * while [checkAlive] keeps reporting ALIVE because it only probes
     * [com.hierynomus.smbj.connection.Connection.isConnected] — the page
     * freezes with the old list and never recovers (2026-10-03 dual-side log
     * evidence: server-side TCP + SMB session stayed healthy the whole time).
     * So on retrieval we validate via [Share.isConnected] (the same
     * disconnected flag that triggers the "already been closed" error) and
     * transparently rebuild the tree connect when it is stale.
     */
    /**
     * 传输中断线自动重连：用建立会话时保留的认证上下文重建 Connection/Session，
     * 原地替换 entry（sessionId 不变，Dart 侧无感知），并清空 share 缓存
     * （旧 tree connect 已随连接失效）。synchronized(entry) 串行化并发重连。
     */
    private fun reconnectSession(sessionId: String, force: Boolean = false) {
        val entry = sessions[sessionId] ?: throw Exception("Invalid or disconnected session id")
        synchronized(entry) {
            val conn = entry.connection
            val alive = try { conn.isConnected } catch (_: Throwable) { false }
            // force=true：调用方检测到服务器停滞（在途响应超时）——此时 TCP 往往
            // 仍然存活（isConnected=true），但旧连接已被服务器"晾住"，必须强制
            // 重建；否则重试会继续复用卡住的连接，一次又一次白等到超时
            // （2026-12-17 用户实测：轻 NAS 尾段停滞，同连接重试始终无效）。
            if (alive && !force) return
            Log.w("SmbService", "Reconnecting SMB session (force=$force) to ${entry.host}:${entry.port}")
            try { conn.close() } catch (_: Throwable) {}
            val fresh = entry.client.connect(entry.host, entry.port)
            val session = fresh.authenticate(entry.auth)
            entry.connection = fresh
            entry.session = session
            entry.shares.clear()
        }
    }

    /**
     * 带看门狗的远端句柄关闭：部分轻 NAS 固件对流水线传输后的 SMB2 CLOSE
     * 不回响应（数据已全部落盘，仅收尾确认丢失），smbj 的 close() 同步等待
     * 响应会永远挂死 —— 表现为「本地文件已完整保存，进度框却卡在 99% 不动」
     * （外部用户实测：下载 310MB 卡在 99%，取消后刷新文件完整）。
     * 超时后强制断开连接解锁挂死的 close()；后续操作由 reconnectSession
     * 自动重建会话（sessionId 不变），Dart 侧无感知。
     */
    private fun closeWithWatchdog(entry: SmbSessionEntry, file: File) {
        val fut = closeWatchdogExecutor.submit(java.lang.Runnable {
            try { file.close() } catch (_: Throwable) {}
        })
        try {
            fut.get(SMB_CLOSE_WATCHDOG_MS, TimeUnit.MILLISECONDS)
        } catch (e: java.util.concurrent.TimeoutException) {
            Log.w("SmbService", "SMB close() timed out; forcing connection down to unblock")
            try { entry.connection.close() } catch (_: Throwable) {}
        } catch (_: Exception) {}
    }

    /**
     * 下载收尾专用：后台线程执行 close + 看门狗，不阻塞「传输完成」的返回。
     *
     * 下载场景下数据已全部写入本地文件（TCP 已确认收齐全部字节），远端
     * SMB2 CLOSE 响应只是协议清理，与本地文件完整性无关。部分轻 NAS 固件
     * （路由器一体机等）在流水线传输结束后长时间不回 CLOSE，同步等待会让
     * 进度框卡在 99% 直到看门狗超时才关闭（终端用户实测 48MB 卡约 1 分钟）。
     *
     * 超时后 closeWithWatchdog 会自行强断连接解锁；若后续操作恰好赶上
     * 连接被断，走既有的重连+续传链路，无一致性风险。
     * 上传不使用此函数：上传必须等 CLOSE 确认服务器已把数据落盘。
     */
    private fun closeInBackground(entry: SmbSessionEntry, file: File) {
        Thread {
            try { closeWithWatchdog(entry, file) } catch (_: Throwable) {}
        }.apply { isDaemon = true; name = "smb-close-bg" }.start()
    }

    /**
     * 可取消的在途等待：把总超时切成 500ms 小片轮询，取消请求能在亚秒级
     * 生效。此前 fut.get(20s) 整段阻塞——用户点取消后要等当前在途等待
     * 甚至整轮重试循环走完才返回（用户实测取消后进度条还挂约一分钟）。
     * 超时语义不变：总等待仍为 [timeoutMs]，超时抛 TimeoutException（与
     * fut.get 超时同型，停滞检测 rootCauseIsTimeout / 重试链路不受影响）。
     */
    private fun <T> awaitPending(sessionId: String, fut: java.util.concurrent.Future<T>, timeoutMs: Long = SMB_PENDING_TIMEOUT_MS): T {
        val deadline = System.currentTimeMillis() + timeoutMs
        while (true) {
            if (isCancelled(sessionId)) throw Exception("Cancelled")
            val remaining = deadline - System.currentTimeMillis()
            if (remaining <= 0) throw java.util.concurrent.TimeoutException("SMB pending response timeout (${timeoutMs}ms)")
            try {
                return fut.get(minOf(500L, remaining), TimeUnit.MILLISECONDS)
            } catch (e: java.util.concurrent.TimeoutException) {
                if (System.currentTimeMillis() >= deadline) throw e
                // 未到总超时：继续下一片（期间可能已被用户取消）
            }
        }
    }

    /**
     * 判断异常链里是否为传输层断开（TCP 断开 / 读超时 / 连接关闭），而非协议或
     * 路径错误。只有这类错误才值得断线重连 + 断点续传；SMBApiException
     * （STATUS_* 协议级错误，如路径不存在、权限不足）重试也不会成功。
     */
    private fun isTransportFailure(e: Throwable): Boolean {
        var cur: Throwable? = e
        var depth = 0
        while (cur != null && depth < 8) {
            when (cur) {
                is com.hierynomus.protocol.transport.TransportException -> return true
                is java.net.SocketException -> return true
                is java.net.SocketTimeoutException -> return true
                is java.io.EOFException -> return true
                // 在途请求等待响应超时（SMB_PENDING_TIMEOUT_MS）：服务器对某条
                // 请求停止回响应，属于传输层异常，走重连+续传。
                is java.util.concurrent.TimeoutException -> return true
            }
            val m = cur.message ?: ""
            if (m.contains("Broken pipe", ignoreCase = true) ||
                m.contains("Connection reset", ignoreCase = true) ||
                m.contains("Connection closed", ignoreCase = true) ||
                m.contains("connection is closed", ignoreCase = true) ||
                m.contains("transport is closed", ignoreCase = true) ||
                m.contains("session is no longer valid", ignoreCase = true) ||
                m.contains("Failed to send", ignoreCase = true) ||
                // smbj 在服务器停止发放 SMB2 credits 时抛 SMBRuntimeException
                // （"waiting for N credits to be available"）——服务器停滞症状，
                // 与在途超时同类，值得走重连+续传。
                (cur is com.hierynomus.smbj.common.SMBRuntimeException &&
                    m.contains("credit", ignoreCase = true))
            ) {
                return true
            }
            cur = cur.cause
            depth++
        }
        return false
    }

    /** 异常链中是否存在在途响应超时（服务器停滞症状，区别于真断线）。 */
    private fun rootCauseIsTimeout(e: Throwable): Boolean {
        var cur: Throwable? = e
        var depth = 0
        while (cur != null && depth < 8) {
            if (cur is java.util.concurrent.TimeoutException) return true
            cur = cur.cause
            depth++
        }
        return false
    }

    private fun getShare(entry: SmbSessionEntry, shareName: String): DiskShare {
        val existing = entry.shares[shareName]
        if (existing != null) {
            val alive = try { existing.isConnected } catch (_: Throwable) { false }
            if (alive) return existing
            Log.w("SmbService", "Cached share '$shareName' is closed; reconnecting tree")
            try { existing.close() } catch (_: Throwable) {}
            entry.shares.remove(shareName, existing)
        }
        val fresh = entry.session.connectShare(shareName) as DiskShare
        val prev = entry.shares.putIfAbsent(shareName, fresh)
        if (prev != null) {
            // Another thread reconnected first; use its share and drop ours.
            try { fresh.close() } catch (_: Throwable) {}
            return prev
        }
        return fresh
    }

    /**
     * Splits a Dart-style forward-slash path into a share name and the
     * backslash-separated path inside that share.
     *
     * Examples:
     *   "/Public/Movies/film.mp4" -> ("Public", "Movies\\film.mp4")
     *   "Public"                  -> ("Public", "")
     *   "/"                       -> ("", "")
     */
    private fun resolveShareAndPath(fullPath: String): Pair<String, String> {
        val cleaned = fullPath.trim().trimStart('/').trimStart('\\')
        if (cleaned.isEmpty()) return Pair("", "")

        val segments = cleaned.split('/', '\\').filter { it.isNotEmpty() }
        if (segments.isEmpty()) return Pair("", "")

        val shareName = segments[0]
        val pathSegments = segments.drop(1)
        val pathInShare = pathSegments.joinToString("\\")

        return Pair(shareName, pathInShare)
    }
}
