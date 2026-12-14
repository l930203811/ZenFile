/// 常见 Linux / Android 路径别名归一化。
///
/// 第三方应用（NP 管理器、QQ 等）复制出来的路径常带别名前缀，直接粘进
/// ZenFile 跳转会因 app 进程无权访问（FUSE 拦截 /data、/sdcard 非标准挂载点
/// 不存在等）而报「受限 / 找不到」。此处把已知别名映射为 ZenFile 可访问的
/// 标准路径：
///
///  · `/data/user/<n>/<pkg>/...`、`/data/data/<pkg>/...`
///      → `/storage/emulated/0/Android/data/<pkg>/...`
///    内部私有目录（/data/data）与外部专属目录（Android/data）不是同一份
///    存储，映射后在对应外部目录里**找得到同名路径**才能打开（典型场景：
///    应用把文件落在自己的外部 cache/files 下，第三方复制路径时带出内部
///    形式）；找不到时由浏览页按既有受限通道 / 报错处理。
///  · `/sdcard/...`、`/storage/emulated/legacy/...`、`/mnt/sdcard/...`、
///    `/storage/sdcard0/...`、`/mnt/shell/emulated/...`
///      → `/storage/emulated/0/...`（同一外部存储的历史挂载点写法）。
///
/// 纯字符串映射，不做任何 IO；调用方拿到映射结果自行处理存在性。
library;

/// 剥离 `file://` URI 前缀，还原本地路径（非 file URI 原样返回）。
String stripFileUriPrefix(String path) {
  final trimmed = path.trim();
  if (trimmed.startsWith('file://')) {
    final decoded = Uri.tryParse(trimmed)?.toFilePath() ?? '';
    if (decoded.isNotEmpty) return decoded;
  }
  return trimmed;
}

/// 把别名路径映射为 ZenFile 可访问的标准路径。
///
/// 返回 null 表示该路径不带已知别名前缀，应原样使用。
/// 映射结果可能与原路径语义不同（内部 → 外部视图），调用方需提示用户。
String? mapAliasToStandard(String rawPath) {
  final path = stripFileUriPrefix(rawPath);
  if (path.isEmpty || path.startsWith('remote://')) return null;

  // /data/user/<n>/<pkg>/... 与 /data/data/<pkg>/... → Android/data/<pkg>/...
  // 只认「第二段是合法包名」的形态，避免把 /data/system 等系统目录误映射。
  final internalMatch = RegExp(
    r'^/data/(?:user/\d+|data)/([A-Za-z][A-Za-z0-9_]*(?:\.[A-Za-z0-9_]+)+)(/.*)?$',
  ).firstMatch(path);
  if (internalMatch != null) {
    final pkg = internalMatch.group(1)!;
    final rest = internalMatch.group(2) ?? '';
    return '/storage/emulated/0/Android/data/$pkg$rest';
  }

  // 历史挂载点写法 → /storage/emulated/0
  const legacyPrefixes = <String>[
    '/sdcard/',
    '/storage/emulated/legacy/',
    '/mnt/sdcard/',
    '/storage/sdcard0/',
    '/mnt/shell/emulated/',
  ];
  for (final prefix in legacyPrefixes) {
    if (path.startsWith(prefix)) {
      final rest = path.substring(prefix.length);
      return rest.isEmpty
          ? '/storage/emulated/0'
          : '/storage/emulated/0/$rest';
    }
  }
  // 精确等于挂载点本身（无尾随内容）
  if (path == '/sdcard' || path == '/storage/sdcard0') {
    return '/storage/emulated/0';
  }

  return null;
}

/// 原路径是否位于其他应用的内部私有目录（/data/data、/data/user/<n>）。
///
/// 这类目录任何第三方应用都无法跨应用读取；映射到 Android/data 只是尝试
/// 外部视图。用于给出准确的失败解释，而不是笼统的「受限」。
bool isOtherAppInternalDir(String rawPath) {
  final path = stripFileUriPrefix(rawPath);
  return RegExp(r'^/data/(?:user/\d+|data)/[A-Za-z0-9_.]+(/|$)').hasMatch(path);
}
