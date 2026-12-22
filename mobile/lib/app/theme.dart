import 'package:material_ui/material_ui.dart';

ThemeData design(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final accent = Color(dark ? 0xff91baff : 0xff1554b9);
  final paper = Color(dark ? 0xff121315 : 0xffffffff);
  final ink = Color(dark ? 0xfff4f5f7 : 0xff18191a);
  final muted = Color(dark ? 0xffb2b6bf : 0xff62666e);
  final line = Color(dark ? 0xff343639 : 0xffe5e6e9);
  final colors = ColorScheme.fromSeed(seedColor: accent, brightness: brightness)
      .copyWith(
        primary: accent,
        onPrimary: dark ? const Color(0xff0a2246) : Colors.white,
        surface: paper,
        onSurface: ink,
        onSurfaceVariant: muted,
        outlineVariant: line,
        surfaceContainerHighest: Color(dark ? 0xff24262a : 0xfff3f4f6),
      );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
  final base = ThemeData(colorScheme: colors, useMaterial3: true);
  Color tint(Set<WidgetState> states) =>
      states.contains(WidgetState.selected) ? accent : muted;
  return base.copyWith(
    scaffoldBackgroundColor: paper,
    dividerColor: line,
    dividerTheme: DividerThemeData(color: line, space: 1, thickness: 1),
    textTheme: base.textTheme.copyWith(
      headlineLarge: TextStyle(
        color: ink,
        fontSize: 38,
        fontWeight: FontWeight.w700,
        height: 1.1,
        letterSpacing: -1.4,
      ),
      titleLarge: TextStyle(
        color: ink,
        fontSize: 22,
        fontWeight: FontWeight.w600,
        letterSpacing: -.5,
      ),
      titleMedium: TextStyle(
        color: ink,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 1.25,
        letterSpacing: -.35,
      ),
      bodyMedium: TextStyle(color: muted, fontSize: 15, height: 1.4),
    ),
    appBarTheme: AppBarThemeData(
      backgroundColor: paper,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 24,
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: colors.surfaceContainerHighest,
      hintStyle: TextStyle(color: muted, fontSize: 16),
      border: OutlineInputBorder(
        borderRadius: shape.borderRadius.resolve(TextDirection.ltr),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: accent, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: shape,
        minimumSize: const Size(64, 48),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: paper,
      indicatorColor: Colors.transparent,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: tint(s), size: 24),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          color: tint(s),
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w400,
        ),
      ),
    ),
  );
}

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: 'JobRadar ',
      children: [
        TextSpan(
          text: 'PK',
          style: TextStyle(color: Theme.of(context).colorScheme.primary),
        ),
      ],
    ),
    style: Theme.of(context).textTheme.titleMedium
        ?.copyWith(fontSize: 19, letterSpacing: -.6),
  );
}
