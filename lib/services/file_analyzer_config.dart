import 'dart:convert';

/// 文件分析器结果排序方式。
enum AnalyzerSort { sizeDesc, sizeAsc, name, date }

/// 分析器扫描配置（持久化）。
class AnalyzerConfig {
  final List<String> roots;
  final int largeFileThreshold;
  final AnalyzerSort sort;

  const AnalyzerConfig({
    this.roots = const [],
    this.largeFileThreshold = 50 * 1024 * 1024,
    this.sort = AnalyzerSort.sizeDesc,
  });

  static const AnalyzerConfig defaults = AnalyzerConfig();

  Map<String, dynamic> toJson() => {
        'roots': roots,
        'largeFileThreshold': largeFileThreshold,
        'sort': sort.name,
      };

  factory AnalyzerConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return defaults;
    return AnalyzerConfig(
      roots: (json['roots'] as List?)
              ?.map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toList() ??
          const [],
      largeFileThreshold: json['largeFileThreshold'] as int? ??
          defaults.largeFileThreshold,
      sort: AnalyzerSort.values.firstWhere(
        (s) => s.name == json['sort'],
        orElse: () => AnalyzerSort.sizeDesc,
      ),
    );
  }

  static AnalyzerConfig fromJsonString(String raw) {
    try {
      return AnalyzerConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return defaults;
    }
  }

  String toJsonString() => jsonEncode(toJson());
}
