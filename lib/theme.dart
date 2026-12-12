import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

/// Graphite ramp from the weight room: bare iron surfaces, chalk text,
/// and one lime accent that only ever means "go up".
class AppColors {
  static const deep = Color(0xFF0F0F10);
  static const bg = Color(0xFF141415);
  static const surface = Color(0xFF19191B);
  static const surface2 = Color(0xFF232325);
  static const step = Color(0xFF3A3A3D); // neutral data step, e.g. past bars
  static const border = Color(0x14EDEDED); // primary text at 8%

  static const text = Color(0xFFEDEDED);
  static const secondary = Color(0xFFA1A1A6);
  static const muted = Color(0xFF85858B);

  /// Default lime. The user can pick another accent in Settings.
  static const defaultAccent = Color(0xFFC2EC4E);
  static Color accent = defaultAccent;

  /// Text on the accent: dark on light accents, chalk on dark ones.
  static Color get onAccent =>
      accent.computeLuminance() > 0.35 ? bg : text;

  static const amber = Color(0xFFD4A24C);
  static const red = Color(0xFFE5484D);
}

/// Radius steps. Nested elements use the smaller step.
class R {
  static const chip = 6.0;
  static const control = 10.0;
  static const card = 16.0;
  static const sheet = 20.0;
}

/// One easing curve for every transition.
const ease = Cubic(0.22, 1, 0.36, 1);

const _tabular = [FontFeature.tabularFigures()];

/// Interface face. Display sizes (40+) get slightly tighter tracking.
TextStyle display(double size,
        {Color color = AppColors.text,
        FontWeight weight = FontWeight.w500,
        double? spacing}) =>
    GoogleFonts.spaceGrotesk(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: spacing ?? (size >= 40 ? -0.02 * size : 0),
      height: size >= 28 ? 1.1 : 1.3,
      fontFeatures: _tabular,
    );

/// Section and field labels: sentence case, no tracking.
TextStyle label({Color color = AppColors.secondary, double size = 13}) =>
    GoogleFonts.spaceGrotesk(
        fontSize: size, fontWeight: FontWeight.w500, color: color, height: 1.3);

/// Body and secondary copy.
TextStyle body(
        {double size = 15,
        Color color = AppColors.text,
        double height = 1.45}) =>
    GoogleFonts.spaceGrotesk(
        fontSize: size,
        fontWeight: FontWeight.w400,
        color: color,
        height: height,
        fontFeatures: _tabular);

/// Figures: weights, reps, percentages, dates.
TextStyle mono(double size,
        {Color color = AppColors.text, FontWeight weight = FontWeight.w500}) =>
    GoogleFonts.jetBrainsMono(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: 1.1,
      letterSpacing: size >= 40 ? -0.02 * size : 0,
      fontFeatures: _tabular,
    );

ThemeData buildTheme() {
  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
  final control = BorderRadius.circular(R.control);
  final buttonText = GoogleFonts.spaceGrotesk(
      fontSize: 15, fontWeight: FontWeight.w500, letterSpacing: 0);

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: ColorScheme.dark(
      primary: AppColors.text,
      onPrimary: AppColors.bg,
      secondary: AppColors.accent,
      onSecondary: AppColors.onAccent,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.secondary,
      outline: AppColors.border,
      error: AppColors.red,
    ),
    textTheme: GoogleFonts.spaceGroteskTextTheme(base.textTheme)
        .apply(bodyColor: AppColors.text, displayColor: AppColors.text),
    iconTheme: const IconThemeData(color: AppColors.secondary, size: 18),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      iconTheme: const IconThemeData(color: AppColors.secondary, size: 20),
      actionsIconTheme:
          const IconThemeData(color: AppColors.secondary, size: 20),
      titleTextStyle: display(17),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface2,
      hintStyle: body(color: AppColors.muted),
      prefixIconColor: AppColors.muted,
      suffixStyle: label(color: AppColors.muted),
      prefixStyle: label(color: AppColors.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(borderRadius: control, borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
          borderRadius: control,
          borderSide: const BorderSide(color: AppColors.border)),
      focusedBorder: OutlineInputBorder(
          borderRadius: control,
          borderSide: const BorderSide(color: AppColors.secondary)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.text,
        foregroundColor: AppColors.bg,
        disabledBackgroundColor: AppColors.surface2,
        disabledForegroundColor: AppColors.muted,
        minimumSize: const Size.fromHeight(48),
        textStyle: buttonText,
        iconSize: 18,
        shape: RoundedRectangleBorder(borderRadius: control),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.secondary,
        textStyle: buttonText,
        iconSize: 18,
        minimumSize: const Size(0, 40),
        shape: RoundedRectangleBorder(borderRadius: control),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.text,
      foregroundColor: AppColors.bg,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      extendedTextStyle: buttonText,
      extendedIconLabelSpacing: 8,
      extendedPadding: const EdgeInsets.symmetric(horizontal: 20),
      shape: RoundedRectangleBorder(borderRadius: control),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: AppColors.secondary,
      titleTextStyle: body(),
      subtitleTextStyle: body(size: 13, color: AppColors.secondary),
      minLeadingWidth: 18,
      horizontalTitleGap: 12,
      shape: RoundedRectangleBorder(borderRadius: control),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: AppColors.step,
      dragHandleSize: Size(32, 4),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(R.sheet))),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.surface2,
      contentTextStyle: body(size: 13),
      actionTextColor: AppColors.text,
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: RoundedRectangleBorder(
          borderRadius: control,
          side: const BorderSide(color: AppColors.border)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surface2,
      selectedColor: AppColors.text,
      side: const BorderSide(color: AppColors.border),
      labelStyle: label(color: AppColors.text),
      secondaryLabelStyle: label(color: AppColors.bg),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
  );
}
