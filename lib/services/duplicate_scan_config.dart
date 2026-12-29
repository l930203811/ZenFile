import 'dart:convert';

/// 重复文件「内容完全一致」判定（SHA-256 全文哈希）或「同名同大小」快速判定。
enum DupMatchMode { strict, quick }

/// 重复文件默认推荐保留策略（影响组内排序与初始勾选）。
enum DupKeepStrategy { newest, oldest, manual }

/// 自定义扫重配置（持久化，供「重复文件」页与「文件分析器」共用）。
class DupScanConfig {
  /// 扫描根目录列表；为空表示内部存储全盘 `/storage/emulated/0`。
  final List<String> roots;

  /// 参与扫描的最小文件体积（字节）。
  final int minFileSize;

  /// 扩展名白名单（小写且带点，如 `.mp4`）；为空表示不限制。
  final List<String> includeExtensions;

  /// 排除的路径关键字（逗号分隔，大小写不敏感）。
  final String excludeKeywords;

  final DupMatchMode matchMode;
  final DupKeepStrategy keepStrategy;

  const DupScanConfig({
    this.roots = const [],
    this.minFileSize = 0,
    this.includeExtensions = const [],
    this.excludeKeywords = '',
    this.matchMode = DupMatchMode.strict,
    this.keepStrategy = DupKeepStrategy.newest,
  });

  static const DupScanConfig defaults = DupScanConfig();

  List<String> get excludeTokens => excludeKeywords
      .split(RegExp(r'[,，;；]'))
      .map((s) => s.trim().toLowerCase())
      .where((s) => s.isNotEmpty)
      .toList();

  /// 文件是否满足扩展名白名单与路径排除条件。
  bool accepts(String path, int size) {
    // 0 字节的空文件由「空文件」维度处理，不参与重复文件判定。
    if (size <= 0 || size < minFileSize) return false;
    final lower = path.toLowerCase();
    if (includeExtensions.isNotEmpty &&
        !includeExtensions.any((e) => lower.endsWith(e))) {
      return false;
    }
    if (excludeTokens.any(lower.contains)) return false;
    return true;
  }

  Map<String, dynamic> toJson() => {
        'roots': roots,
        'minFileSize': minFileSize,
        'includeExtensions': includeExtensions,
        'excludeKeywords': excludeKeywords,
        'matchMode': matchMode.name,
        'keepStrategy': keepStrategy.name,
      };

  factory DupScanConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return defaults;
    return DupScanConfig(
      roots: (json['roots'] as List?)
              ?.map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toList() ??
          const [],
      minFileSize: json['minFileSize'] as int? ?? defaults.minFileSize,
      includeExtensions: (json['includeExtensions'] as List?)
              ?.map((e) => e.toString().trim().toLowerCase())
              .where((e) => e.startsWith('.'))
              .toList() ??
          const [],
      excludeKeywords: json['excludeKeywords'] as String? ?? '',
      matchMode: DupMatchMode.values.firstWhere(
        (m) => m.name == json['matchMode'],
        orElse: () => DupMatchMode.strict,
      ),
      keepStrategy: DupKeepStrategy.values.firstWhere(
        (m) => m.name == json['keepStrategy'],
        orElse: () => DupKeepStrategy.newest,
      ),
    );
  }

  static DupScanConfig fromJsonString(String raw) {
    try {
      return DupScanConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return defaults;
    }
  }

  String toJsonString() => jsonEncode(toJson());
}
