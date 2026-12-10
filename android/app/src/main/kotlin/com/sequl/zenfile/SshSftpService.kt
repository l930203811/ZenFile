package com.sequl.zenfile

import android.util.Log
import com.jcraft.jsch.ChannelSftp
import com.jcraft.jsch.JSch
import com.jcraft.jsch.JSchException
import com.jcraft.jsch.ProxySOCKS5
import com.jcraft.jsch.Session
import com.jcraft.jsch.SftpATTRS
import com.jcraft.jsch.SftpProgressMonitor
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.Properties
import java.util.UUID
import java.util.Vector
import java.util.concurrent.ConcurrentHashMap

/**
 * 原生 SSH/SFTP 传输服务（替代 dartssh2 的纯 Dart 加解密）。
 *
 * 为什么能提速：dartssh2 用 pointycastle 纯 Dart 实现 AES，所有 SSH 加解密挤在
 * Dart 单线程事件循环上串行跑，局域网下约 2MB/s 即触及单核算力天花板。本服务改用
 * JSch（com.jcraft:jsch），其加解密走 Android 的 javax.crypto（JCE），在 Android 上
 * 经 AndroidOpenSSL 提供方落到 **硬件 AES 指令（ARMv8 Cryptography Extensions）**，
 * 真正跑满千兆/万兆链路（50–100MB/s 级）。
 *
 * 线程模型：本类的方法只在 MainActivity 的 executor 线程上被调用（与 SmbService 一致），
 * 因此方法体内一律不触碰 UI 线程；长耗时传输在调用线程上阻塞，结果由 MainActivity 经
 * runOnUiThread 回传。所有状态用并发容器保存，支持「主连接 + 独立 seek 连接」等多会话并发。
 */
class SshSftpService {

    companion object {
        val instance = SshSftpService()

        private const val TAG = "SshSftpService"

        /**
         * 主机密钥算法：现代算法优先，**ssh-rsa 兜底**。
         *
         * 迁移到 mwiede/jsch 后必须显式列出：该分支为安全起见默认禁用
         * ssh-rsa(SHA-1)，而大量老 NAS / 老服务器只提供 ssh-rsa，不显式放开
         * 会导致升级后这些设备反而连不上（功能回归）。新服务器会协商到
         * rsa-sha2-* 与 ed25519，老服务器仍可落到 ssh-rsa，两头都通。
         */
        private const val HOST_KEY_ALGOS =
            "ssh-ed25519,ecdsa-sha2-nistp256,ecdsa-sha2-nistp384,ecdsa-sha2-nistp521," +
                "rsa-sha2-512,rsa-sha2-256,ssh-rsa,ssh-dss"

        /** 公钥认证算法：与 [HOST_KEY_ALGOS] 同理，保留 ssh-rsa 兜底。 */
        private const val PUB_KEY_ALGOS =
            "ssh-ed25519,ecdsa-sha2-nistp256,ecdsa-sha2-nistp384,ecdsa-sha2-nistp521," +
                "rsa-sha2-512,rsa-sha2-256,ssh-rsa,ssh-dss"

        /**
         * SFTP 在途请求数（pipelining）。
         *
         * JSch 默认 16。SFTP 是「请求-应答」协议：在途请求越少，每批数据越要等
         * 一个完整 RTT，高延迟链路上吞吐 ≈ 在途字节数 / RTT，被死死卡住（正是
         * 「上传只有 2MB/s」的典型形态）。提高在途请求数可让多包同时在链路上，
         * 吃满带宽时延积。取 128 为经验值，对局域网与大文件传输均有利；
         * 服务端不接受时 setBulkRequests 会抛异常，已 try/catch 降级为默认值。
         */
        private const val BULK_REQUESTS = 128
    }

    private data class SessionHolder(
        val session: Session,
        var sftp: ChannelSftp?,
    )

    /** sessionId -> 会话持有者（一条 SSH 连接 + 复用的 sftp 子通道） */
    private val sessions = ConcurrentHashMap<String, SessionHolder>()

    /** 传输进度（字节数 / 总大小），按 sessionId 区分当前活动传输 */
    private val progressBytes = ConcurrentHashMap<String, Long>()
    private val progressTotal = ConcurrentHashMap<String, Long>()

    /** 取消哨兵：置 true 后正在进行的传输通过 monitor 立即中止 */
    private val cancelFlags = ConcurrentHashMap<String, Boolean>()

    /** 应用私有目录（由 MainActivity 在注册通道时注入），TOFU known_hosts 存放处 */
    @Volatile
    var appFilesDir: File? = null

    // ── 连接管理 ────────────────────────────────────────────────────────────

    /** 建立 SSH 连接，返回 sessionId。
     *  - 传 [sshKeyPath]（非空）走私钥认证（JSch addIdentity，硬件加速加解密）；
     *  - 否则走密码认证。 */
    fun connect(
        host: String,
        port: Int,
        username: String,
        password: String,
        sshKeyPath: String? = null,
        sshKeyPassword: String? = null,
        proxyHost: String? = null,
        proxyPort: Int? = null,
        proxyUsername: String? = null,
        proxyPassword: String? = null,
    ): String {
        val jsch = JSch()
        val useKey = !sshKeyPath.isNullOrEmpty()
        if (useKey) {
            try {
                // passphrase 为空时调用单参重载（JSch 的 String 重载不接受 null）
                if (sshKeyPassword.isNullOrEmpty()) {
                    jsch.addIdentity(sshKeyPath)
                } else {
                    jsch.addIdentity(sshKeyPath, sshKeyPassword)
                }
            } catch (e: Throwable) {
                throw JSchException("Failed to load SSH private key: ${e.message}", e)
            }
        }
        val session = jsch.getSession(username, host, if (port > 0) port else 22)
        if (!useKey) {
            session.setPassword(password)
        }
        // 逐连接 SOCKS5 代理（访问虚拟内网里的 SFTP 服务器）。
        // ProxySOCKS5 让 JSch 先把 TCP 连到代理，再由代理建到目标的隧道，
        // 出口主机名解析由代理完成（适配「内网主机只在代理侧可解析」的场景）。
        // 仅在代理主机非空且端口有效时启用；其余场景走直连（与旧行为一致）。
        if (!proxyHost.isNullOrEmpty() && proxyPort != null && proxyPort > 0) {
            val proxy = ProxySOCKS5(proxyHost, proxyPort)
            if (!proxyUsername.isNullOrEmpty()) {
                proxy.setUserPasswd(proxyUsername, proxyPassword ?: "")
            }
            session.setProxy(proxy)
        }
        val config = Properties().apply {
            // TOFU 主机密钥校验（2026-10-02）：首次连接记录指纹并信任，之后
            // 不匹配即拒绝（MITM 防护）。known_hosts 存于应用私有目录；
            // filesDir 未注入（理论上不可能）时退回旧的 no-check 行为，
            // 避免把老用户全部锁在门外。
            if (appFilesDir != null) {
                jsch.hostKeyRepository = TofuHostKeyRepository(File(appFilesDir, "sftp_known_hosts"))
                put("StrictHostKeyChecking", "yes")
            } else {
                put("StrictHostKeyChecking", "no")
            }
            // 启用保活，避免长传输被中间设备掐断
            put("ServerAliveInterval", "30")
            put("ServerAliveCountMax", "3")
            // 算法兼容：现代算法优先 + ssh-rsa 兜底，保证新老服务器都能协商成功。
            // 详细说明见 HOST_KEY_ALGOS / PUB_KEY_ALGOS 注释。
            put("server_host_key", HOST_KEY_ALGOS)
            put("client_pubkey", PUB_KEY_ALGOS)
            // 部分版本按 OpenSSH 风格键名读取客户端公钥算法，一并设置（无副作用）
            put("PubkeyAcceptedAlgorithms", PUB_KEY_ALGOS)
        }
        session.setConfig(config)
        try {
            session.connect(15000)
        } catch (e: Throwable) {
            // 明确记录失败原因。原生通道失败会导致 Dart 侧【静默】回退 dartssh2
            // （纯 Dart 加密，约 2MB/s 天花板），本行日志是定位该问题的关键依据：
            // 常见原因为 Algorithm negotiation fail / Auth fail / invalid privatekey。
            Log.e(
                TAG,
                "SSH native connect failed: host=$host:$port user=$username " +
                    "keyAuth=$useKey reason=${e.javaClass.simpleName}: ${e.message}"
            )
            throw e
        }
        val id = UUID.randomUUID().toString()
        sessions[id] = SessionHolder(session, null)
        return id
    }

    /** 取得（或惰性打开）指定会话的 sftp 子通道。 */
    private fun sftp(id: String): ChannelSftp {
        val holder = sessions[id] ?: throw JSchException("SFTP session not found: $id")
        var ch = holder.sftp
        if (ch == null || !ch.isConnected) {
            ch = holder.session.openChannel("sftp") as ChannelSftp
            // 提高在途请求数以降低高 RTT 链路上的往返等待（详见 BULK_REQUESTS 说明）。
            // 不同实现/版本对「connect 之前还是之后设置」要求不一致，故两处都尝试；
            // 都失败则降级为默认 16，仅损失吞吐、不影响连通性。
            var bulkApplied = false
            try {
                ch.setBulkRequests(BULK_REQUESTS)
                bulkApplied = true
            } catch (_: Throwable) {
                // 部分实现要求先 connect，connect 之后再试一次
            }
            ch.connect(15000)
            if (!bulkApplied) {
                try {
                    ch.setBulkRequests(BULK_REQUESTS)
                } catch (t: Throwable) {
                    Log.w(TAG, "setBulkRequests($BULK_REQUESTS) unsupported, fallback to default: ${t.message}")
                }
            }
            holder.sftp = ch
        }
        return ch
    }

    fun disconnect(id: String) {
        val holder = sessions.remove(id) ?: return
        try { holder.sftp?.disconnect() } catch (_: Throwable) {}
        try { holder.session.disconnect() } catch (_: Throwable) {}
        progressBytes.remove(id)
        progressTotal.remove(id)
        cancelFlags.remove(id)
    }

    /**
     * 会话是否仍然可用（供 Dart 侧 `SftpRemoteClient.checkAlive` 调用）。
     *
     * JSch 已配置 ServerAlive/ServerAliveCountMax（见 [connect]），被服务端或系统
     * 掐断后 `Session.isConnected()` 会转 false —— 这里就是它的暴露口。
     * 之所以需要：Dart 侧只持有自己的「已连接」标记，应用切到后台后 socket 被
     * 系统回收时该标记仍是 true（假连接），用户的下一次操作必然失败、只能退出
     * 连接重进（表现为「必须重新登录」）。
     */
    fun isAlive(id: String): Boolean {
        val holder = sessions[id] ?: return false
        return try {
            holder.session.isConnected
        } catch (_: Throwable) {
            false
        }
    }

    // ── 目录 / 文件操作 ───────────────────────────────────────────────────────

    /** 列目录，返回 RemoteFileItem 风格的 Map 列表（与 Dart 端 RemoteFileItem 字段对应）。 */
    fun listDirectory(id: String, path: String, forceRefresh: Boolean): List<Map<String, Any?>> {
        val ch = sftp(id)
        val target = if (path.isEmpty()) "/" else path
        val entries = try {
            ch.ls(target) as Vector<ChannelSftp.LsEntry>
        } catch (e: Throwable) {
            if (target == "/") ch.ls(".") as Vector<ChannelSftp.LsEntry> else throw e
        }
        val result = mutableListOf<Map<String, Any?>>()
        for (entry in entries) {
            val name = entry.filename
            if (name == "." || name == "..") continue
            val attrs: SftpATTRS = entry.attrs
            val fullPath = if (path == "/" || path.isEmpty()) {
                "/$name"
            } else {
                val base = if (path.endsWith("/")) path.substring(0, path.length - 1) else path
                "$base/$name"
            }
            // 对符号链接跟随解析：SFTP 列目录返回的是 lstat 式属性，/sdcard 等链接
            // 会显示为普通文件。用 stat() 跟随链接以获取真实目标类型与大小。
            val resolvedAttrs = if (attrs.isLink) {
                try { ch.stat(fullPath) } catch (e: Throwable) { null }
            } else null
            val isDir = resolvedAttrs?.isDir ?: attrs.isDir
            val size = if (isDir) 0 else (resolvedAttrs?.size ?: attrs.size)
            // attrs.mTime：修改时间（秒）。longname 首字符也可辅助判断类型，但 attrs 已可靠。
            val modified = (attrs.mTime.toLong()) * 1000L
            result.add(
                mapOf(
                    "name" to name,
                    "path" to fullPath,
                    "isDirectory" to isDir,
                    "size" to size,
                    "modified" to modified,
                )
            )
        }
        return result
    }

    fun createDirectory(id: String, path: String) {
        sftp(id).mkdir(path)
    }

    /** 创建空文件（截断式 put）。 */
    fun createFile(id: String, path: String) {
        val ch = sftp(id)
        ch.put(path).close() // 打开输出流即创建空文件，关闭时落盘
    }

    fun delete(id: String, path: String, isDir: Boolean) {
        val ch = sftp(id)
        if (isDir) ch.rmdir(path) else ch.rm(path)
    }

    fun rename(id: String, oldPath: String, newPath: String) {
        sftp(id).rename(oldPath, newPath)
    }

    fun getFileSize(id: String, remotePath: String): Long {
        return try {
            val attrs = sftp(id).stat(remotePath)
            attrs.size
        } catch (_: Throwable) {
            -1L
        }
    }

    // ── 传输（下载 / 上传 / 区间） ───────────────────────────────────────────

    /** 进度监视器：累计已传字节到并发容器；cancelFlags 置位时返回 false 立即中止。 */
    private fun makeMonitor(id: String): SftpProgressMonitor {
        return object : SftpProgressMonitor {
            private var transferred: Long = 0
            override fun init(op: Int, src: String?, dst: String?, max: Long) {
                transferred = 0
                if (max > 0) progressTotal[id] = max
            }
            override fun count(c: Long): Boolean {
                transferred += c
                progressBytes[id] = transferred
                return !(cancelFlags[id] ?: false)
            }
            override fun end() {}
        }
    }

    /**
     * 下载整个远程文件到本地路径（直接落盘，不经 MethodChannel 传字节）。
     * 返回 false 表示被取消。
     */
    fun downloadFile(id: String, remotePath: String, localPath: String): Boolean {
        val ch = sftp(id)
        File(localPath).parentFile?.mkdirs()
        val size = try { ch.stat(remotePath).size } catch (_: Throwable) { -1L }
        progressTotal[id] = size
        progressBytes[id] = 0L
        cancelFlags[id] = false
        val monitor = makeMonitor(id)
        try {
            // 修复D（问题2）：放弃 JSch 内部 ch.get(remotePath, fos, monitor) 的整体传输
            // （其内部无显式 flush，数据落盘时机不透明，lengthSync 看到的增长与真正
            // 可读字节脱节，导致流媒体代理周期性饥饿卡顿）。改为显式读循环 + 定期
            // flush，与 downloadRange 风格一致：数据每落盘一批立即可被代理读到。
            ch.get(remotePath).use { remote ->
                FileOutputStream(localPath).use { fos ->
                    // 读缓冲 256KB → 1MB：JSch 的 get(InputStream) 已通过 setBulkRequests(128)
                    // 让多笔 READ 在途（约 4MB），这里放大应用读缓冲可减少循环次数与
                    // FileOutputStream.write 调用次数，与上传侧 4MB 写入策略对齐。
                    val buf = ByteArray(1024 * 1024)
                    var sinceFlush: Long = 0
                    while (true) {
                        if (cancelFlags[id] ?: false) break
                        val n = remote.read(buf, 0, buf.size)
                        if (n < 0) break
                        fos.write(buf, 0, n)
                        sinceFlush += n
                        // 每约 1MB 强制刷盘一次，缩短「已下载但仍在 OS page cache」的窗口。
                        // 1MB 读缓冲 + 1MB 刷盘平衡了吞吐与数据可见性：更大的读缓冲
                        // 减少系统调用次数，提升 SFTP 吞吐（尤其高延迟链路）；1MB 刷盘
                        // 保证代理 lengthSync 能及时看到新落盘字节，避免播放器饥饿。
                        if (sinceFlush >= 1024 * 1024) {
                            fos.flush()
                            sinceFlush = 0
                        }
                        // 进度由 monitor.count 统一累计；返回 false 表示被取消，立即中止。
                        if (!(monitor.count(n.toLong()))) break
                    }
                    fos.flush()
                }
            }
        } finally {
            // 传输结束后重建 sftp 子通道，保证后续 listDirectory/stat 在干净通道上进行。
            // 否则 JSch 单通道在 get/put 后可能残留未消费响应，使下次 ls 返回空/异常
            //（表现为“上传/下载完成后远程目录为空，重启应用才恢复”）。
            resetChannelAfterTransfer(id)
        }
        return !(cancelFlags[id] ?: false)
    }

    /**
     * 下载远程文件的指定字节区间 [startByte, startByte+length) 到本地路径（用于缩略图头部、
     * 流媒体按需 seek）。
     *
     * 修复（SFTP 流式播放失败根因）：旧实现用 `ch.get(src, dst, monitor, OVERWRITE, offset)`
     * 期望 JSch 按 offset 做服务端偏移随机读。但查证 mwiede/jsch 源码确认：该 5 参重载【仅
     * 在 mode==RESUME 时消费 offset】（`offset += skip` 用作首个 READ 请求位置），OVERWRITE
     * 下 offset 被【直接忽略、始终从文件头读取】——于是除首段(bytes=0-)外的所有区间都返回了
     * 文件头内容，播放器在文件中部读到 ftyp 头 → 海量「Error decoding audio」、或直接判定空
     * 文件跳到结尾（无流量）。这正是 SFTP 相对 WebDAV/FTP/SMB 唯一炸掉的原因。
     *
     * 同时：`ch.get(src)` 返回的 InputStream【并未重写 skip()】，默认 skip 是「读并丢弃」，
     * 若用它做逻辑 seek，每次区间读取都会把 [0,startByte) 整段重新下载——大文件拖到中部/尾部
     * 会退化成「拖动卡死」，同样不可取。
     *
     * 正确做法：改用 `get(src, fos, monitor, RESUME, startByte)`。RESUME 模式把 offset=startByte
     * 作为首个 READ 请求的起始位置，做到【真正的服务端随机读】（seek），绝不下载被跳过的字节；
     * OutputStream 版 RESUME 对「offset > 本地文件大小」无守卫（本方法目标文件本就新建为空），
     * 因此安全。注意 RESUME 会在 monitor.count 里先「预计」skip(=startByte) 字节，故终止条件
     * 用 (counted - startByte) <= length（而非 length），写盘恰好 length 字节；进度上报扣掉
     * 该预计量，显示本区间实际下载量。
     */
    fun downloadRange(id: String, remotePath: String, localPath: String, startByte: Long, length: Long) {
        val ch = sftp(id)
        File(localPath).parentFile?.mkdirs()
        progressTotal[id] = length
        progressBytes[id] = 0L
        cancelFlags[id] = false
        Log.d(TAG, "downloadRange id=$id src=$remotePath start=$startByte len=$length")
        try {
            FileOutputStream(localPath).use { fos ->
                // 真正的服务端随机读：RESUME 模式消费 offset=startByte 作首个 READ 位置（服务端 seek）；
                // OVERWRITE 下 offset 被忽略，故必须用 RESUME。目标文件新建为空，RESUME 无 offset>size 守卫，安全。
                val bounded = object : SftpProgressMonitor {
                    var counted = 0L
                    override fun count(c: Long): Boolean {
                        if (cancelFlags[id] ?: false) return false
                        counted += c
                        // 扣掉 RESUME 预计的 skip(=startByte)，显示本区间实际下载量。
                        progressBytes[id] = (counted - startByte).coerceAtLeast(0L)
                        // 终止条件：(实际已读字节) <= length。startByte==0 时与 OVERWRITE 等价。
                        return (counted - startByte) <= length
                    }
                    override fun init(op: Int, src: String?, dst: String?, max: Long) {}
                    override fun end() {}
                }
                ch.get(remotePath, fos, bounded, ChannelSftp.RESUME, startByte)
            }
            // 极保险：万一多读一丁点，截断到精确区间。
            if (length > 0) {
                java.io.RandomAccessFile(localPath, "rw").use { raf ->
                    if (raf.length() > length) raf.setLength(length)
                }
            }
        } finally {
            // 与 downloadFile 同理：区间读取后重建通道，避免污染浏览会话的 ls。
            resetChannelAfterTransfer(id)
        }
    }

    /**
     * 上传本地文件到远程路径（流式读取，经硬件加速加密发出）。
     * 返回 false 表示被取消。
     */
    fun uploadFile(id: String, localPath: String, remotePath: String): Boolean {
        val total = File(localPath).length()
        progressTotal[id] = total
        progressBytes[id] = 0L
        cancelFlags[id] = false
        val monitor = makeMonitor(id)
        var cancelled = false
        try {
            // 放弃 JSch put(InputStream) 的整体传输（内部固定 16KB 分包，效率极低）。
            // 改为手动分块写入：4MB 大块读取 + ChannelSftp.put 的流式接口，
            // 与 Dart 侧 dartssh2 的 4MB 块策略对齐，减少分包数量与系统调用。
            val ch = sftp(id)
            FileInputStream(localPath).use { fis ->
                // JSch put(src, dst) 的 InputStream 版本内部用 16KB 缓冲；
                // 改用 put(src) 返回 OutputStream，手动写入 4MB 块。
                ch.put(remotePath, ChannelSftp.OVERWRITE).use { remote ->
                    val buf = ByteArray(4 * 1024 * 1024) // 4MB
                    var sinceFlush: Long = 0
                    while (true) {
                        if (cancelFlags[id] ?: false) break
                        val n = fis.read(buf)
                        if (n < 0) break
                        remote.write(buf, 0, n)
                        sinceFlush += n
                        // 每约 4MB flush 一次，确保数据从 JSch 缓冲发送到网络。
                        if (sinceFlush >= 4 * 1024 * 1024) {
                            remote.flush()
                            sinceFlush = 0
                        }
                        // 进度由 monitor.count 统一累计；返回 false 表示被取消，立即中止。
                        if (!(monitor.count(n.toLong()))) break
                    }
                    remote.flush()
                }
            }
        } catch (e: Throwable) {
            // 仅在“被取消”时清理远端残留的部分文件；其它异常（网络/权限）不删，
            // 交由上层决定。
            cancelled = cancelFlags[id] ?: false
            if (cancelled) cleanupPartialRemoteFile(id, remotePath)
            throw e
        }
        cancelled = cancelFlags[id] ?: false
        if (cancelled) {
            // 取消上传：JSch OVERWRITE 已把部分数据写到 remotePath，删除残留的
            // 半截/临时文件，避免“取消后仍留下部分文件”且目录出现临时条目。
            cleanupPartialRemoteFile(id, remotePath)
        } else {
            // 传输成功：重建 sftp 子通道，保证后续 listDirectory 在干净通道上进行，
            // 修复“上传完成后远程目录为空，需重启应用才恢复”的问题。
            resetChannelAfterTransfer(id)
        }
        return !cancelled
    }

    /** 删除远端上传残留的部分/临时文件。put 可能让当前通道处于异常态，先重置再删。 */
    private fun cleanupPartialRemoteFile(id: String, remotePath: String) {
        try {
            val holder = sessions[id] ?: return
            try { holder.sftp?.disconnect() } catch (_: Throwable) {}
            holder.sftp = null
            sftp(id).rm(remotePath)
        } catch (_: Throwable) {
            // 文件可能尚未真正创建（部分服务器先写临时名再 rename），删除失败可忽略
        }
    }

    /** 传输（get/put/downloadRange）结束后重建 sftp 子通道，使后续控制命令在干净通道上执行。 */
    private fun resetChannelAfterTransfer(id: String) {
        val holder = sessions[id] ?: return
        try { holder.sftp?.disconnect() } catch (_: Throwable) {}
        holder.sftp = null
    }

    // ── 进度 / 取消查询 ─────────────────────────────────────────────────────

    /** 当前活动传输的进度（字节）。 */
    fun getProgress(id: String): Map<String, Any?> {
        return mapOf(
            "downloaded" to (progressBytes[id] ?: 0L),
            "total" to (progressTotal[id] ?: 0L),
        )
    }

    fun cancelTransfer(id: String) {
        cancelFlags[id] = true
    }

    fun resetCancel(id: String) {
        cancelFlags[id] = false
    }
}
