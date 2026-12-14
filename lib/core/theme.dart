import 'package:material_ui/material_ui.dart';

/// Design tokens from the Figcraft "Variables & Tokens" page (light / dark).
class Palette {
  final Color primary, primaryContainer, secondary, secondaryContainer;
  final Color surface, surfaceAlt, background, outline, ink, mute;
  final Color notStarted, inProgress, completed, overdue, extended;
  final Color extendedBg, extendedBorder, purple, purpleBg, purpleInk;
  final Color overdueBg, completedBg;
  const Palette({
    required this.primary, required this.primaryContainer, required this.secondary,
    required this.secondaryContainer, required this.surface, required this.surfaceAlt,
    required this.background, required this.outline, required this.ink, required this.mute,
    required this.notStarted, required this.inProgress, required this.completed,
    required this.overdue, required this.extended, required this.extendedBg,
    required this.extendedBorder, required this.purple, required this.purpleBg,
    required this.purpleInk, required this.overdueBg, required this.completedBg,
  });

  static const light = Palette(
    primary: Color(0xFF2563EB), primaryContainer: Color(0xFFEFF6FF),
    secondary: Color(0xFF0D9488), secondaryContainer: Color(0xFFF0FDFA),
    surface: Color(0xFFFFFFFF), surfaceAlt: Color(0xFFF1F5F9), background: Color(0xFFF8FAFC),
    outline: Color(0xFFE2E8F0), ink: Color(0xFF0F172A), mute: Color(0xFF475569),
    notStarted: Color(0xFF475569), inProgress: Color(0xFF1D4ED8), completed: Color(0xFF15803D),
    overdue: Color(0xFFB91C1C), extended: Color(0xFFB45309),
    extendedBg: Color(0xFFFFFBEB), extendedBorder: Color(0xFFFDE68A),
    purple: Color(0xFF7C3AED), purpleBg: Color(0xFFF5F3FF), purpleInk: Color(0xFF5B21B6),
    overdueBg: Color(0xFFFEF2F2), completedBg: Color(0xFFF0FDF4),
  );

  static const dark = Palette(
    primary: Color(0xFF8AB4F8), primaryContainer: Color(0xFF233B63),
    secondary: Color(0xFF5EEAD4), secondaryContainer: Color(0xFF134E4A),
    surface: Color(0xFF171E2A), surfaceAlt: Color(0xFF202A39), background: Color(0xFF10141D),
    outline: Color(0xFF303B4C), ink: Color(0xFFF1F5F9), mute: Color(0xFFAAB6C5),
    notStarted: Color(0xFFAAB6C5), inProgress: Color(0xFF8AB4F8), completed: Color(0xFF4ADE80),
    overdue: Color(0xFFF87171), extended: Color(0xFFFBBF24),
    extendedBg: Color(0xFF45260A), extendedBorder: Color(0xFF78350F),
    purple: Color(0xFFC084FC), purpleBg: Color(0xFF4C1D95), purpleInk: Color(0xFFF3E8FF),
    overdueBg: Color(0xFF3B1418), completedBg: Color(0xFF12301F),
  );
}

class AppSpacing {
  static const xs = 4.0, sm = 8.0, md = 16.0, lg = 24.0;
}

class AppRadius {
  static const sm = 8.0, md = 12.0, card = 14.0, lg = 16.0;
}

/// Course accent colours offered when creating a course.
const courseColors = <int>[
  0xFF2563EB, 0xFF0D9488, 0xFF7C3AED, 0xFFD97706, 0xFFDC2626, 0xFF16A34A, 0xFFDB2777, 0xFF0891B2,
];

extension PaletteX on BuildContext {
  Palette get c => Theme.of(this).brightness == Brightness.dark ? Palette.dark : Palette.light;
}

ThemeData buildTheme(Brightness b) {
  final p = b == Brightness.dark ? Palette.dark : Palette.light;
  final scheme = ColorScheme(
    brightness: b,
    primary: p.primary,
    onPrimary: b == Brightness.dark ? const Color(0xFF0B1730) : Colors.white,
    primaryContainer: p.primaryContainer,
    onPrimaryContainer: p.primary,
    secondary: p.secondary,
    onSecondary: Colors.white,
    surface: p.surface,
    onSurface: p.ink,
    error: p.overdue,
    onError: Colors.white,
    outline: p.outline,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: 'Vazirmatn', brightness: b);
  return base.copyWith(
    scaffoldBackgroundColor: p.background,
    dividerColor: p.outline,
    textTheme: base.textTheme.apply(bodyColor: p.ink, displayColor: p.ink, fontFamily: 'Vazirmatn'),
    appBarTheme: AppBarTheme(backgroundColor: p.surface, foregroundColor: p.ink, elevation: 0, scrolledUnderElevation: 0),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.md), borderSide: BorderSide(color: p.outline)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.md), borderSide: BorderSide(color: p.outline)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.md), borderSide: BorderSide(color: p.primary, width: 1.5)),
      hintStyle: TextStyle(color: p.mute, fontSize: 13),
      labelStyle: TextStyle(color: p.mute, fontSize: 13),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
        textStyle: const TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        foregroundColor: p.ink,
        side: BorderSide(color: p.outline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
        textStyle: const TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.ink,
      contentTextStyle: TextStyle(color: p.background, fontFamily: 'Vazirmatn'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : p.mute),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.primary : p.outline),
    ),
  );
}
