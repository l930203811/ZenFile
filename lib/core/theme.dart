import 'package:flutter/material.dart';
import '../services/system_font_service.dart';

/// 给 [base] 文本主题整体套用本地字体族（Outfit / JetBrains Mono / Montserrat）。
///
/// 此前这三款字体经 google_fonts **运行时联网下载**，弱网首次启动会阻塞或
/// 闪烁；现改为 pubspec 声明的本地 assets（见 pubspec.yaml fonts 段），
/// 字重文件（400/500/600/700）已按需打包。
TextTheme _localFontTextTheme(
  TextTheme base,
  String fontFamily, {
  List<String>? fontFamilyFallback,
}) {
  return base.copyWith(
    displayLarge: base.displayLarge?.copyWith(fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback),
    displayMedium: base.displayMedium?.copyWith(fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback),
    displaySmall: base.displaySmall?.copyWith(fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback),
    headlineLarge: base.headlineLarge?.copyWith(fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback),
    headlineMedium: base.headlineMedium?.copyWith(fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback),
    headlineSmall: base.headlineSmall?.copyWith(fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback),
    titleLarge: base.titleLarge?.copyWith(fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback),
    titleMedium: base.titleMedium?.copyWith(fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback),
    titleSmall: base.titleSmall?.copyWith(fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback),
    bodyLarge: base.bodyLarge?.copyWith(fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback),
    bodyMedium: base.bodyMedium?.copyWith(fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback),
    bodySmall: base.bodySmall?.copyWith(fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback),
    labelLarge: base.labelLarge?.copyWith(fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback),
    labelMedium: base.labelMedium?.copyWith(fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback),
    labelSmall: base.labelSmall?.copyWith(fontFamily: fontFamily, fontFamilyFallback: fontFamilyFallback),
  );
}

class AppTheme {
  static const Color seedColor = Color(0xFF369FE7);
  
  static ThemeData getAppTheme({
    required bool light,
    bool pitchBlack = false,
    Color? seed,
    ColorScheme? customScheme,
    String fontFamily = 'system',
  }) {
    final rawColor = seed ?? seedColor;
    final brightness = light ? Brightness.light : Brightness.dark;

    ColorScheme colorScheme;
    if (customScheme != null) {
      colorScheme = customScheme.copyWith(brightness: brightness);
    } else {
      // issue #126：用户自选近黑主题色（custom 取纯黑 / 深灰，亮度 < 0.05）
      // 会被 primary 原样沿用 —— 深色 / AMOLED 模式下图标、高亮全部「黑对黑」
      // 看不见（浅色模式黑对白正常）。深色模式下把近黑种子色自动翻转为柔白，
      // onPrimary 同步反黑保证按钮文字可读；浅色模式不动。
      var effectiveSeed = rawColor;
      var seedFlipped = false;
      if (!light && rawColor.computeLuminance() < 0.05) {
        // 不能统一翻成固定白：那样所有近黑自选色（纯黑 / 深蓝 / 深红 …）
        // 都得到同一个 primary，用户「切换主题色」看起来完全没反应。
        // 改为保留色相 / 饱和度、只把亮度抬到可见区间：
        // 纯黑（饱和度 0）→ 中性柔白，深蓝 → 浅蓝，深红 → 浅红，彼此可区分。
        final hsl = HSLColor.fromColor(rawColor);
        final lifted = (0.72 + hsl.lightness).clamp(0.0, 1.0).toDouble();
        effectiveSeed = hsl.withLightness(lifted).toColor();
        seedFlipped = true;
      }
      final baseScheme = ColorScheme.fromSeed(
        seedColor: effectiveSeed,
        brightness: brightness,
        contrastLevel: 0.05,
        dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
      );
      colorScheme = baseScheme.copyWith(
        primary: effectiveSeed,
        onPrimary: seedFlipped ? Colors.black : null,
      );
    }

    // AMOLED 纯黑模式：覆盖 surface 系列颜色为纯黑/近纯黑，
    // 使 NavigationBar、Drawer、Surface 等所有使用 colorScheme.surface 的组件真正变黑。
    if (pitchBlack && !light) {
      colorScheme = colorScheme.copyWith(
        surface: Colors.black,
        surfaceContainerLowest: Colors.black,
        surfaceContainerLow: const Color(0xFF080808),
        surfaceContainer: const Color(0xFF101010),
        surfaceContainerHigh: const Color(0xFF1A1A1A),
        surfaceContainerHighest: const Color(0xFF242424),
      );
    }

    final effectivePrimary = colorScheme.primary;
    final mainColorMultiplier = pitchBlack ? 0.1 : 0.8;
    final pitchGrey = pitchBlack ? const Color.fromARGB(255, 14, 14, 14) : const Color.fromARGB(255, 35, 35, 35);
    final pitchBlackColor = pitchBlack ? const Color.fromARGB(255, 0, 0, 0) : null;

    int getColorAlpha(int a) => (a * mainColorMultiplier).round();
    Color getMainColorWithAlpha(int a) => effectivePrimary.withAlpha(getColorAlpha(a));

    final cardColor = Color.alphaBlend(
      getMainColorWithAlpha(35),
      light ? const Color.fromARGB(255, 255, 255, 255) : pitchGrey,
    );

    // Map font keys to actual font families/themes
    TextTheme? textTheme;
    String? effectiveFontFamily;
    final isSystemFont = fontFamily == 'system';
    // 应用内字体普遍没有中文字形；用固定的出厂 CJK 字体兜底，
    // 避免 vivo 这类 ROM 把 sans-serif 替换成主题字体后，中文仍跟随主题。
    final List<String>? appFontFallback = SystemFontService.isFallbackLoaded
        ? const [SystemFontService.fallbackFontFamily]
        : null;

    final baseTextTheme = ThemeData(brightness: brightness).textTheme;

    switch (fontFamily) {
      // 跟随系统字体：指向 SystemFontService 注册的「系统当前字体」（含系统主题字体）。
      // 尚未加载成功时 effectiveFontFamily 为 null → 走系统默认字体，不崩。
      case 'system':
        effectiveFontFamily = SystemFontService.isLoaded ? SystemFontService.fontFamily : null;
        textTheme = null;
        break;
      case 'nothing':
        effectiveFontFamily = 'NType82';
        textTheme = const TextTheme(
          displayLarge: TextStyle(fontFamily: 'Ndot57'),
          displayMedium: TextStyle(fontFamily: 'Ndot57'),
          displaySmall: TextStyle(fontFamily: 'Ndot57'),
          headlineLarge: TextStyle(fontFamily: 'Ndot57', fontWeight: FontWeight.bold),
          headlineMedium: TextStyle(fontFamily: 'Ndot57', fontWeight: FontWeight.bold),
          headlineSmall: TextStyle(fontFamily: 'Ndot57', fontWeight: FontWeight.bold),
          titleLarge: TextStyle(fontFamily: 'Ndot57', fontWeight: FontWeight.bold),
          titleMedium: TextStyle(fontFamily: 'Ndot57', fontWeight: FontWeight.bold),
          titleSmall: TextStyle(fontFamily: 'Ndot57', fontWeight: FontWeight.bold),
          bodyLarge: TextStyle(fontFamily: 'NType82'),
          bodyMedium: TextStyle(fontFamily: 'NType82'),
          bodySmall: TextStyle(fontFamily: 'NType82'),
          labelLarge: TextStyle(fontFamily: 'NType82', fontWeight: FontWeight.bold),
          labelMedium: TextStyle(fontFamily: 'NType82'),
          labelSmall: TextStyle(fontFamily: 'NType82'),
        ).apply(fontFamilyFallback: appFontFallback);
        break;
      case 'outfit':
        effectiveFontFamily = 'Outfit';
        textTheme = _localFontTextTheme(baseTextTheme, 'Outfit', fontFamilyFallback: appFontFallback);
        break;
      case 'jetbrains':
        effectiveFontFamily = 'JetBrains Mono';
        textTheme = _localFontTextTheme(baseTextTheme, 'JetBrains Mono', fontFamilyFallback: appFontFallback);
        break;
      case 'montserrat':
        effectiveFontFamily = 'Montserrat';
        textTheme = _localFontTextTheme(baseTextTheme, 'Montserrat', fontFamilyFallback: appFontFallback);
        break;
      case 'custom':
        effectiveFontFamily = 'CustomFont';
        textTheme = _localFontTextTheme(baseTextTheme, 'CustomFont', fontFamilyFallback: appFontFallback);
        break;
      case 'default':
      default:
        effectiveFontFamily = 'LexendDeca';
        textTheme = _localFontTextTheme(baseTextTheme, 'LexendDeca', fontFamilyFallback: appFontFallback);
        break;
    }

    return ThemeData(
      brightness: brightness,
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: effectiveFontFamily,
      textTheme: textTheme,
      // 跟随系统字体时不要追加任何回退链，保持纯净的系统字体渲染；
      // 应用字体则统一使用固定出厂 CJK fallback，避开系统主题字体。
      fontFamilyFallback: isSystemFont ? null : appFontFallback,
      scaffoldBackgroundColor: pitchBlackColor ?? (light ? lightPageBackground(colorScheme) : null),
      splashColor: Colors.transparent,
      highlightColor: light ? Colors.black.withAlpha(20) : Colors.white.withAlpha(pitchBlackColor == null ? 10 : 25),
      disabledColor: light ? const Color.fromARGB(200, 160, 160, 160) : const Color.fromARGB(200, 60, 60, 60),
      applyElevationOverlayColor: false,
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: pitchBlackColor ?? (light ? lightBarBackground(colorScheme) : null),
        actionsIconTheme: IconThemeData(
          color: light ? const Color.fromARGB(200, 40, 40, 40) : const Color.fromARGB(200, 233, 233, 233),
        ),
        iconTheme: IconThemeData(
          color: light ? const Color.fromARGB(200, 40, 40, 40) : const Color.fromARGB(200, 233, 233, 233),
        ),
        titleTextStyle: TextStyle(
          color: light ? Colors.black.withAlpha(160) : Colors.white.withAlpha(210),
          fontSize: 20,
          fontWeight: FontWeight.w600,
          fontFamily: effectiveFontFamily,
          fontFamilyFallback: isSystemFont ? null : appFontFallback,
        ),
      ),
      secondaryHeaderColor: light ? const Color.fromARGB(200, 240, 240, 240) : const Color.fromARGB(222, 10, 10, 10),
      iconTheme: IconThemeData(
        color: light ? const Color.fromARGB(200, 40, 40, 40) : const Color.fromARGB(200, 233, 233, 233),
      ),
      shadowColor: light ? const Color.fromARGB(180, 100, 100, 100) : const Color.fromARGB(222, 10, 10, 10),
      dividerTheme: const DividerThemeData(
        thickness: 4,
        indent: 0.0,
        endIndent: 0.0,
      ),
      cardColor: cardColor,
      cardTheme: CardThemeData(
        elevation: 12.0,
        color: Color.alphaBlend(
          getMainColorWithAlpha(45),
          light ? const Color.fromARGB(255, 255, 255, 255) : pitchGrey,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14.0 * 1.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24.0 * 1.5)),
        backgroundColor: light
            ? Color.alphaBlend(getMainColorWithAlpha(60), Colors.white)
            : Color.alphaBlend(getMainColorWithAlpha(20), pitchBlackColor ?? const Color.fromARGB(255, 12, 12, 12)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        surfaceTintColor: Colors.transparent,
        elevation: 12.0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.0 * 1.5),
        ),
        color: light ? Color.alphaBlend(cardColor.withAlpha(180), Colors.white) : Color.alphaBlend(cardColor.withAlpha(180), Colors.black),
      ),
    );
  }

  static ThemeData get lightTheme => getAppTheme(light: true);
  static ThemeData get darkTheme => getAppTheme(light: false);

  /// 浅色模式的「**栏位**」底色：顶部栏、底部 4-tab 导航、浏览页底部操作栏共用。
  ///
  /// 主题色 12% 混白。抽成公开方法是为了让玻璃层（`liquid_glass_panel.dart`）
  /// 能拿到**与顶部栏逐位相同**的颜色 —— 4-tab 此前用的是纯白，纯白叠纯白
  /// 既不跟随主题色，也比页面更亮，三条带子（顶栏 / 页面 / 底栏）的层次就糊了。
  ///
  /// 仅浅色模式有意义；深色 / AMOLED 走 `scaffoldBackgroundColor` 分支。
  static Color lightBarBackground(ColorScheme scheme) =>
      Color.alphaBlend(scheme.primary.withAlpha(30), Colors.white);

  /// 浅色模式的「**页面**」底色（scaffoldBackgroundColor）：主题色 4% 混白。
  ///
  /// 必须比 [lightBarBackground] **淡一档**：页面更浅、栏位更深，导航栏与顶栏
  /// 才能从页面里「浮」出来，而不是和页面浑融为一体（用户要求：分类页 / 浏览页
  /// 跟随主题色，但要浅一点）。
  static Color lightPageBackground(ColorScheme scheme) =>
      Color.alphaBlend(scheme.primary.withAlpha(10), Colors.white);

  /// 页面级 Scaffold 背景色（含 AMOLED 纯黑模式）。
  ///
  /// **不要再按 `brightness == dark` 自己返回纯黑**：AMOLED 是独立开关
  /// （`FileManagerProvider.amoledMode` → `getAppTheme(pitchBlack: ...)`），
  /// 只有开关打开时 `scaffoldBackgroundColor` 才是纯黑；关掉时深色主题的
  /// 背景是深灰。过去这里无条件返回纯黑，浏览页因此比分类 / 传输 / 设置页
  /// 更黑，两层 Scaffold 隔着底栏接缝露出一圈色差。
  /// 开关状态已经写进 theme，这里直接返回它 —— 内外层、任意页面同源。
  static Color getAmoledScaffoldBackground(ThemeData theme) =>
      theme.scaffoldBackgroundColor;

  /// AMOLED 纯黑模式下的卡片/容器背景（纯黑背景上的微层次）。
  static Color getAmoledSurface(ThemeData theme) {
    if (theme.brightness == Brightness.dark) {
      return const Color(0xFF0A0A0A);
    }
    return theme.colorScheme.surface;
  }
}
