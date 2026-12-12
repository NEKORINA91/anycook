import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// AnyCook colours. Every colour has a day and a night version; which one you
/// get depends on [AppColors.isDark], which the app sets from the user's
/// theme choice before each build. Because these are getters, don't use them
/// inside `const` widgets or as default parameter values.
class AppColors {
  AppColors._();

  /// Set by AnyCookApp from AppState.darkMode. Don't change it anywhere else.
  static bool isDark = false;

  static Color _p(int day, int night) => Color(isDark ? night : day);

  // ── Surfaces & text ──────────────────────────────────────────────────────
  static Color get bg => _p(0xFFFCFAF7, 0xFF121010); // page background
  static Color get surface => _p(0xFFFFFFFF, 0xFF1C1917); // cards
  static Color get stone => _p(0xFFF4EFE9, 0xFF28221F); // quiet fills
  static Color get line => _p(0xFFEEE8E1, 0xFF2C2623); // card borders
  static Color get lineStrong => _p(0xFFE7E1DA, 0xFF3A332F); // inputs, outline buttons
  static Color get dash => _p(0xFFD6CEC5, 0xFF4A423D); // dashed borders, faint icons
  static Color get ink => _p(0xFF1C1917, 0xFFF4EFE9); // main text
  static Color get muted => _p(0xFF6B635C, 0xFFA89F97); // secondary text
  static Color get onInk => _p(0xFFFFFFFF, 0xFF1C1917); // text on an ink-coloured fill

  /// Always-dark surfaces (floating nav bar, dark pill, "Your matches" card).
  static Color get night => _p(0xFF1C1917, 0xFF2A2421);
  static const onNight = Color(0xFFFFFFFF);
  static Color get nightMuted => _p(0xFFD6CEC5, 0xFFB8AEA6);

  // ── Accent ───────────────────────────────────────────────────────────────
  static Color get accent => _p(0xFFC2410C, 0xFFF26B1D); // buttons, links
  static Color get onAccent => _p(0xFFFFFFFF, 0xFF1C1917); // text on accent buttons
  static const accentBright = Color(0xFFF26B1D); // icon squares, highlights
  static Color get accentSoft => _p(0xFFFFF1E8, 0xFF3A2418); // selected chip fill
  static Color get accentInk => _p(0xFF9A3412, 0xFFF7A877); // text on accentSoft

  // ── Pastels ──────────────────────────────────────────────────────────────
  static Color get lilac => _p(0xFFEDE7FB, 0xFF2A2440);
  static Color get lilacInk => _p(0xFF4C3A99, 0xFFC9BCF5);
  static Color get lilacDeep => _p(0xFF2E2266, 0xFFE7E0FF);
  static Color get lilacBar => _p(0xFF6D55D1, 0xFF9D88F0);
  static Color get lilacTrack => _p(0xFFD9CFF6, 0xFF3B3358);
  static Color get mint => _p(0xFFE6F4EA, 0xFF1B2E22);
  static Color get peach => _p(0xFFFCE3CF, 0xFF3A2A20);
  static Color get butter => _p(0xFFFBEFC8, 0xFF383019);
  static Color get butterInk => _p(0xFF8A5A00, 0xFFF2C46D);

  // ── Match tiers ──────────────────────────────────────────────────────────
  static Color get greenBg => _p(0xFFE3F2E7, 0xFF1C3325);
  static Color get greenInk => _p(0xFF1E6B3A, 0xFF8FD3A3);
  static Color get amberBg => _p(0xFFFCEFD6, 0xFF3A2E16);
  static Color get amberInk => _p(0xFF7A4F00, 0xFFF2C46D);
  static Color get amberDot => _p(0xFFB45309, 0xFFD9822B);
  static Color get redBg => _p(0xFFFBE4E1, 0xFF3D1F1C);
  static Color get redInk => _p(0xFF9B2C24, 0xFFF2A49C);
  static const star = Color(0xFFE0A21B);

  // ── Background glow ──────────────────────────────────────────────────────
  static Color get heroBase => _p(0xFFFBF5EE, 0xFF1A1614);
  static Color get glowLilac => _p(0xFFF3E8FF, 0xFF2A2140);
  static Color get glowPeach => _p(0xFFFFE4D2, 0xFF3A2418);
  static Color get glowMint => _p(0xFFE6F4EA, 0xFF16291D);

  // Older names still used in a few places.
  static Color get cream => bg;
  static Color get sand => stone;
  static Color get terracotta => accent;
  static Color get terracottaDeep => accentInk;
  static Color get sage => greenInk;
  static const mustard = star;
  static Color get brick => redInk;
}

class AppTheme {
  AppTheme._();

  /// Display font (Inter Tight) for headlines and titles.
  static TextStyle display({
    double size = 22,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? height,
  }) =>
      TextStyle(
        fontFamily: 'InterTight',
        fontSize: size,
        fontWeight: weight,
        color: color ?? AppColors.ink,
        height: height,
        letterSpacing: size >= 32 ? -0.035 * size : -0.02 * size,
      );

  /// Small uppercase label ("PICKED FOR YOUR KITCHEN").
  static TextStyle eyebrow({Color? color}) => TextStyle(
        fontFamily: 'Inter',
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 1,
        color: color ?? AppColors.muted,
      );

  /// Builds the theme for the current [AppColors.isDark] setting.
  static ThemeData build() {
    final dark = AppColors.isDark;
    final base = ThemeData(
      useMaterial3: true,
      brightness: dark ? Brightness.dark : Brightness.light,
      fontFamily: 'Inter',
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.accentBright,
        brightness: dark ? Brightness.dark : Brightness.light,
        primary: AppColors.accent,
        onPrimary: AppColors.onAccent,
        surface: AppColors.surface,
        onSurface: AppColors.ink,
      ),
      scaffoldBackgroundColor: AppColors.bg,
    );

    final body = base.textTheme.apply(
      fontFamily: 'Inter',
      bodyColor: AppColors.ink,
      displayColor: AppColors.ink,
    );

    const shared = SharedAxisPageTransitionsBuilder(
      transitionType: SharedAxisTransitionType.horizontal,
    );

    return base.copyWith(
      textTheme: body.copyWith(
        headlineLarge: display(size: 40, weight: FontWeight.w300),
        headlineMedium: display(size: 32, weight: FontWeight.w300),
        headlineSmall: display(size: 26),
        titleLarge: display(size: 20, weight: FontWeight.w500),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: shared,
          TargetPlatform.iOS: shared,
          TargetPlatform.windows: shared,
          TargetPlatform.macOS: shared,
          TargetPlatform.linux: shared,
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.bg,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: display(size: 20, weight: FontWeight.w500),
      ),
      dividerTheme: DividerThemeData(color: AppColors.line, thickness: 1, space: 1),
      iconTheme: IconThemeData(color: AppColors.ink),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.onAccent,
        shape: const StadiumBorder(),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.onAccent,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.onAccent,
          elevation: 0,
          minimumSize: const Size(0, 48),
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          backgroundColor: AppColors.surface,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          side: BorderSide(color: AppColors.lineStrong),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w500),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accent,
          textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: AppColors.ink),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.onAccent : AppColors.muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.accent : AppColors.stone,
        ),
        trackOutlineColor: WidgetStateProperty.all(AppColors.lineStrong),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.accent : null,
        ),
        checkColor: WidgetStateProperty.all(AppColors.onAccent),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      listTileTheme: ListTileThemeData(textColor: AppColors.ink, iconColor: AppColors.muted),
      drawerTheme: DrawerThemeData(backgroundColor: AppColors.surface),
      dialogTheme: DialogThemeData(backgroundColor: AppColors.surface),
      popupMenuTheme: PopupMenuThemeData(color: AppColors.surface),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.accent,
        selectionColor: AppColors.accentBright.withValues(alpha: 0.3),
        selectionHandleColor: AppColors.accent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        hintStyle: TextStyle(fontFamily: 'Inter', color: AppColors.muted, fontSize: 15),
        labelStyle: TextStyle(color: AppColors.muted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.lineStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.lineStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.accent, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.night,
        contentTextStyle: const TextStyle(color: AppColors.onNight),
        actionTextColor: AppColors.accentBright,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Kept for older code; same as [build].
  static ThemeData light() => build();
}

/// True when the user asked the OS to reduce motion.
bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Staggered fade + slide entrance for a list of widgets.
List<Widget> staggerIn(
  BuildContext context,
  List<Widget> children, {
  Axis axis = Axis.vertical,
  Duration interval = const Duration(milliseconds: 60),
}) {
  if (reduceMotion(context)) return children;
  return children
      .animate(interval: interval)
      .fadeIn(duration: 420.ms, curve: Curves.easeOutCubic)
      .move(
        begin: axis == Axis.vertical ? const Offset(0, 14) : const Offset(18, 0),
        end: Offset.zero,
        duration: 420.ms,
        curve: Curves.easeOutCubic,
      );
}

/// Gentle press-to-shrink + hover-lift wrapper for tappable cards.
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  const Pressable({super.key, required this.child, this.onTap});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scale = _pressed ? 0.97 : (_hovered ? 1.015 : 1.0);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}
