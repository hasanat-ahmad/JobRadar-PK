import 'package:material_ui/material_ui.dart';

const _corner = BorderRadius.all(Radius.circular(4));

/// Paper: black on white, one typeface, hairlines and no accent colour.
ThemeData design(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final paper = Color(dark ? 0xff111111 : 0xffffffff);
  final ink = Color(dark ? 0xfff2f2f2 : 0xff111111);
  final muted = Color(dark ? 0xffa6a6a6 : 0xff666666);
  final line = Color(dark ? 0xff303030 : 0xffe6e6e6);
  final fill = Color(dark ? 0xff1f1f1f : 0xfff4f4f4);
  final colors =
      ColorScheme.fromSeed(
        seedColor: Colors.black,
        brightness: brightness,
        dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
      ).copyWith(
        primary: ink,
        onPrimary: paper,
        surface: paper,
        onSurface: ink,
        onSurfaceVariant: muted,
        outline: muted,
        outlineVariant: line,
        surfaceContainerLow: paper,
        surfaceContainerHigh: paper,
        surfaceContainerHighest: fill,
        error: Color(dark ? 0xffffb4ab : 0xffb3261e),
      );
  final base = ThemeData(
    colorScheme: colors,
    useMaterial3: true,
    fontFamily: 'Schibsted Grotesk',
  );
  TextStyle text(
    double size,
    FontWeight weight, {
    double height = 1.4,
    double spacing = 0,
    Color? color,
  }) => TextStyle(
    fontFamily: 'Schibsted Grotesk',
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: spacing,
    color: color ?? ink,
  );
  const shape = RoundedRectangleBorder(borderRadius: _corner);
  final button = text(16, FontWeight.w600, height: 1.2);
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: _corner,
        borderSide: BorderSide(color: color, width: width),
      );
  return base.copyWith(
    scaffoldBackgroundColor: paper,
    dividerColor: line,
    dividerTheme: DividerThemeData(color: line, space: 1, thickness: 1),
    textTheme: base.textTheme.copyWith(
      headlineLarge: text(34, FontWeight.w700, height: 1.1, spacing: -1),
      headlineMedium: text(26, FontWeight.w700, height: 1.15, spacing: -.6),
      headlineSmall: text(22, FontWeight.w700, height: 1.2, spacing: -.4),
      titleLarge: text(20, FontWeight.w700, height: 1.2, spacing: -.3),
      titleMedium: text(17, FontWeight.w600, height: 1.25, spacing: -.2),
      bodyLarge: text(16, FontWeight.w400, height: 1.5),
      bodyMedium: text(15, FontWeight.w400, color: muted),
      bodySmall: text(13, FontWeight.w400, color: muted),
      labelLarge: text(15, FontWeight.w600),
    ),
    appBarTheme: AppBarThemeData(
      backgroundColor: paper,
      foregroundColor: ink,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text(17, FontWeight.w600),
    ),
    listTileTheme: ListTileThemeData(
      contentPadding: EdgeInsets.zero,
      titleTextStyle: text(16, FontWeight.w400),
      subtitleTextStyle: text(14, FontWeight.w400, color: muted),
      leadingAndTrailingTextStyle: text(16, FontWeight.w600),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      hintStyle: text(16, FontWeight.w400, color: muted),
      labelStyle: text(16, FontWeight.w400, color: muted),
      border: border(muted),
      enabledBorder: border(muted),
      focusedBorder: border(ink, 2),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: shape,
        minimumSize: const Size(64, 52),
        textStyle: button,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: shape,
        foregroundColor: ink,
        side: BorderSide(color: ink),
        minimumSize: const Size(64, 52),
        textStyle: button,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: shape,
        foregroundColor: ink,
        minimumSize: const Size(48, 48),
        textStyle: text(15, FontWeight.w600),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: shape,
      showCheckmark: false,
      backgroundColor: paper,
      selectedColor: ink,
      side: BorderSide(color: muted),
      labelStyle: text(15, FontWeight.w400),
      secondaryLabelStyle: text(15, FontWeight.w600, color: paper),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: paper,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: line),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: paper,
      shape: shape,
      titleTextStyle: text(20, FontWeight.w700),
      contentTextStyle: text(16, FontWeight.w400),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ink,
      contentTextStyle: text(15, FontWeight.w400, color: paper),
      actionTextColor: paper,
      shape: shape,
    ),
  );
}

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext context) =>
      Text('JobRadar PK', style: Theme.of(context).textTheme.titleLarge);
}
