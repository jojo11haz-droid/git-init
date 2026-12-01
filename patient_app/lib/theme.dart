import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app_state.dart';
import 'discipline.dart';
import 'strings.dart';

/// Between's palette — matched to the betweenpsych.com website so the app and
/// site look like one product: the brand blue ("moss"), the clay-red accent,
/// and the soft off-white "paper" background. (The CSS var names are kept.)
///
/// Dark mode uses the website's night palette (deep blue-black, electric blue,
/// coral). The values follow [dark], which the app sets from the person's
/// Appearance choice (or the phone's setting) before each frame is built.
class BtwColors {
  static bool dark = false;
  static Color _p(int light, int night) => Color(dark ? night : light);

  static Color get cream => _p(0xFFF5F4F1, 0xFF0A0E16); // site --paper (background)
  static Color get panel => _p(0xFFFFFFFF, 0xFF121A26); // cards, fields, sheets
  static Color get moss => _p(0xFF1E4C86, 0xFF4F8FF7); // site --moss (brand blue, primary)
  static Color get mossLight => _p(0xFFDDE6F2, 0xFF16263F); // soft blue tint
  static Color get ink => _p(0xFF1A1E1C, 0xFFEEF2F8); // site --ink (text)
  static Color get inkSoft => _p(0xFF5A6169, 0xFF97A4B8); // site --ink-soft (muted)
  static Color get line => _p(0xFFE4E3DD, 0xFF22303F); // site --line (borders)
  static Color get clay => _p(0xFFC0392B, 0xFFFF7B68); // site --clay (red accent)
  static Color get amber => _p(0xFFE7C3BC, 0xFF5A2E28); // crisis card border (clay-rose)
  static Color get amberBg => _p(0xFFFBEFEC, 0xFF2A1714); // crisis card background
  static Color get amberInk => _p(0xFF7A2C20, 0xFFFFB4A6); // crisis card text
}

/// Preset accents a professional (for their clients) or a Premium individual
/// (for themselves) can pick. Keys mirror ACCENTS in brand.js and the website.
const Map<String, Color> kAccents = {
  'blue': Color(0xFF1E4C86),
  'teal': Color(0xFF0F6B6B),
  'green': Color(0xFF2E6B3A),
  'plum': Color(0xFF6A3D7C),
  'berry': Color(0xFF9B2C55),
  'clay': Color(0xFFA8432E),
  'slate': Color(0xFF3D4A5C),
  'indigo': Color(0xFF3B3F99),
};

/// An accent lifted for dark mode so buttons and links stay vivid and
/// readable on the night background.
Color nightAccent(Color c) => Color.lerp(c, const Color(0xFFFFFFFF), 0.28)!;

ThemeData buildTheme({Color? accent, bool dark = false}) {
  final was = BtwColors.dark;
  BtwColors.dark = dark; // read the right palette while building this theme
  try {
    return _buildTheme(accent: accent, dark: dark);
  } finally {
    BtwColors.dark = was;
  }
}

ThemeData _buildTheme({Color? accent, required bool dark}) {
  final primary = accent == null ? BtwColors.moss : (dark ? nightAccent(accent) : accent);
  final base = ThemeData(
    useMaterial3: true,
    brightness: dark ? Brightness.dark : Brightness.light,
    fontFamily: 'Roboto', // bundled — see pubspec.yaml
    colorScheme: ColorScheme.fromSeed(
      seedColor: primary,
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: primary,
      onPrimary: Colors.white,
      surface: BtwColors.cream,
      onSurface: BtwColors.ink,
    ),
    scaffoldBackgroundColor: BtwColors.cream,
    dividerColor: BtwColors.line,
    cardColor: BtwColors.panel,
    canvasColor: BtwColors.cream,
    dialogTheme: DialogThemeData(backgroundColor: BtwColors.panel),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: BtwColors.panel, modalBackgroundColor: BtwColors.panel),
    cardTheme: CardThemeData(color: BtwColors.panel, surfaceTintColor: Colors.transparent),
    chipTheme: ChipThemeData(backgroundColor: BtwColors.panel, side: BorderSide(color: BtwColors.line)),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: BtwColors.ink,
      displayColor: BtwColors.ink,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: BtwColors.cream,
      foregroundColor: BtwColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(58),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: BtwColors.ink,
        minimumSize: const Size.fromHeight(58),
        side: BorderSide(color: BtwColors.line, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: BtwColors.panel,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: BtwColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: BtwColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: primary, width: 2),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: dark ? const Color(0xFF1E2A3B) : BtwColors.ink,
      contentTextStyle: const TextStyle(color: Colors.white),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

/// The Between lens logo — the same mark as the website and the app icon:
/// a rounded blue tile with two overlapping paper rings and a clay lens.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _LensLogoPainter()),
    );
  }
}

class _LensLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 64.0; // the brand mark is drawn in a 64-unit box
    final tile = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height), Radius.circular(14 * s));
    canvas.drawRRect(tile, Paint()..color = BtwColors.moss);
    final r = 13 * s;
    final lc = Offset(26 * s, 32 * s), rc = Offset(38 * s, 32 * s);
    // Clay lens = the overlap of the two circles (right disk clipped to left).
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: lc, radius: r)));
    canvas.drawCircle(rc, r, Paint()..color = BtwColors.clay);
    canvas.restore();
    // Paper ring outlines on top.
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5 * s
      ..color = BtwColors.cream;
    canvas.drawCircle(lc, r, ring);
    canvas.drawCircle(rc, r, ring);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The lens logo + "Between." wordmark, shared across screens — mirrors the
/// website header.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 30});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        LogoMark(size: size * 0.95),
        SizedBox(width: size * 0.32),
        Text.rich(
          TextSpan(children: [
            TextSpan(
              text: 'Between',
              style: TextStyle(
                fontSize: size,
                fontWeight: FontWeight.w700,
                color: BtwColors.ink,
                letterSpacing: -0.5,
              ),
            ),
            TextSpan(
              text: '.',
              style: TextStyle(
                fontSize: size,
                fontWeight: FontWeight.w700,
                color: BtwColors.clay,
              ),
            ),
          ]),
        ),
      ],
    );
  }
}

/// Crisis resources footer: quietly present on every core screen — findable,
/// not alarming. Between is not a crisis service and says so.
class CrisisFooter extends StatelessWidget {
  const CrisisFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    // Pick field-appropriate emergency copy: physical ("muscle") disciplines
    // lead with a medical-emergency message; mental-health ones keep the
    // suicide-specific wording. Before sign-in (no patient, no preview) we
    // default to the mental wording. Respects the settings preview override.
    final profile = app.previewCategory != null
        ? profileByKey(app.previewCategory!)
        : (app.patient != null ? profileFor(app.patient!) : null);
    final physical = profile != null && isPhysicalKind(profile.kind);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Text(
        physical
            ? (profile.kind == CheckInKind.nutrition
                ? s.crisisFooterNutrition
                : s.crisisFooterPhysical)
            : s.crisisFooter,
        textAlign: TextAlign.center,
        style: TextStyle(
            fontSize: 12.5, color: BtwColors.inkSoft, height: 1.5),
      ),
    );
  }
}

/// EN | FR language switch — a compact two-option segmented toggle.
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    Widget seg(String label, AppLang value) {
      final selected = state.lang == value;
      return GestureDetector(
        onTap: () => state.setLang(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? BtwColors.moss : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : BtwColors.inkSoft,
            ),
          ),
        ),
      );
    }

    return Semantics(
      label: 'Language / Langue',
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: BtwColors.panel,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: BtwColors.line),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          seg('EN', AppLang.en),
          seg('FR', AppLang.fr),
        ]),
      ),
    );
  }
}

/// Appearance: follow the phone, light or dark (the website's night look).
class AppearanceToggle extends StatelessWidget {
  const AppearanceToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final s = state.s;
    Widget seg(IconData icon, String label, String value) {
      final selected = state.themePref == value;
      return Semantics(
        button: true,
        selected: selected,
        label: label,
        child: GestureDetector(
          onTap: () => state.setThemePref(value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: selected ? BtwColors.moss : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 15, color: selected ? Colors.white : BtwColors.inkSoft),
              const SizedBox(width: 5),
              Text(label,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : BtwColors.inkSoft)),
            ]),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: BtwColors.panel,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: BtwColors.line),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        seg(Icons.brightness_auto_rounded, s.themeSystem, 'system'),
        seg(Icons.light_mode_rounded, s.themeLight, 'light'),
        seg(Icons.dark_mode_rounded, s.themeDark, 'dark'),
      ]),
    );
  }
}

/// Keeps the app's palette ([BtwColors.dark]) in step with the theme in use,
/// and redraws everything once when it changes (without losing any screen).
class ThemeSync extends StatefulWidget {
  const ThemeSync({super.key, required this.child});
  final Widget child;

  @override
  State<ThemeSync> createState() => _ThemeSyncState();
}

class _ThemeSyncState extends State<ThemeSync> {
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (BtwColors.dark != dark) {
      BtwColors.dark = dark;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        void redraw(Element e) {
          e.markNeedsBuild();
          e.visitChildren(redraw);
        }
        (context as Element).visitChildren(redraw);
      });
    }
    return widget.child;
  }
}

/// Prominent crisis card, shown immediately when the server flags risk.
class CrisisCard extends StatelessWidget {
  const CrisisCard({super.key, required this.crisis});

  final Map<String, dynamic> crisis;

  @override
  Widget build(BuildContext context) {
    final lines = (crisis['lines'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: BtwColors.amberBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: BtwColors.amber),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            (crisis['message'] as String?) ??
                'If you\'re in immediate danger, please reach out now.',
            style: TextStyle(
                fontSize: 15.5, height: 1.5, color: BtwColors.amberInk),
          ),
          const SizedBox(height: 14),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    line['number'] as String? ?? '',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: BtwColors.amberInk,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: Text(
                        line['name'] as String? ?? '',
                        style: TextStyle(
                            fontSize: 13.5, color: BtwColors.amberInk),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
