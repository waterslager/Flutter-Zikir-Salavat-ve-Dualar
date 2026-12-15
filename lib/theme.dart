import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tema paleti (açık = mushaf kâğıdı, koyu = Word koyu modundaki görünüm).
///
/// RENK KURALI (değişmez): Okunuştaki iki vurgu rengi HER ZAMAN ayrı kalır:
///  * kırmızı  -> kalın harf (veride FF0000)
///  * turuncu  -> ince harf  (veride C00000)
/// Tasarım serbesttir; yalnızca bu iki rengin birbirinden net ayrışması korunur.
@immutable
class ZikirPalette extends ThemeExtension<ZikirPalette> {
  const ZikirPalette({
    required this.dark,
    required this.paper,
    required this.paperDeep,
    required this.card,
    required this.border,
    required this.gold,
    required this.goldSoft,
    required this.medalInner,
    required this.ink,
    required this.title,
    required this.okunus,
    required this.meal,
    required this.aside,
    required this.info,
    required this.thick,
    required this.thin,
  });

  final bool dark;
  final Color paper, paperDeep, card, border, gold, goldSoft, medalInner;
  final Color ink, title, okunus, meal, aside, info;

  /// Kalın harf (kırmızı) ve ince harf (turuncu) renkleri.
  final Color thick, thin;

  static const light = ZikirPalette(
    dark: false,
    paper: Color(0xFFFBF4D6),
    paperDeep: Color(0xFFF4E9BC),
    card: Color(0xFFFFFCEF),
    border: Color(0xFFE3D69B),
    gold: Color(0xFF9C8A2E),
    goldSoft: Color(0xFFD9C97F),
    medalInner: Color(0xFFE4F0F6),
    ink: Color(0xFF1F2A22),
    title: Color(0xFF4A3F12),
    okunus: Color(0xFF1B6B3A),
    meal: Color(0xFF2F4A66),
    aside: Color(0xFF2A7AB0),
    info: Color(0xFF6E6445),
    thick: Color(0xFFD90F0F), // kırmızı  = kalın harf
    thin: Color(0xFFE8710A), // turuncu  = ince harf
  );

  static const night = ZikirPalette(
    dark: true,
    paper: Color(0xFF141414),
    paperDeep: Color(0xFF26231B),
    card: Color(0xFF1E1E1E),
    border: Color(0xFF34322A),
    gold: Color(0xFFC9B458),
    goldSoft: Color(0xFF5E5427),
    medalInner: Color(0xFF22313A),
    ink: Color(0xFFEDEDED),
    title: Color(0xFFE6D58A),
    okunus: Color(0xFF20A040), // Word koyu modundaki yeşille aynı
    meal: Color(0xFF9DB8D6),
    aside: Color(0xFF5FB0E6),
    info: Color(0xFFA39B7E),
    thick: Color(0xFFF54B4B), // kırmızı = kalın harf
    thin: Color(0xFFF08888), // açık somon/turuncu = ince harf
  );

  static ZikirPalette of(BuildContext context) =>
      Theme.of(context).extension<ZikirPalette>() ?? light;

  /// Veriden gelen vurgu kodunu (FF0000 = kalın, C00000 = ince) temanın renklerine çevirir.
  Color emphasis(Color c) {
    if (c == const Color(0xFFFF0000)) return thick;
    if (c == const Color(0xFFC00000)) return thin;
    return c;
  }

  @override
  ZikirPalette copyWith() => this;

  @override
  ZikirPalette lerp(ThemeExtension<ZikirPalette>? other, double t) =>
      other is ZikirPalette && t >= 0.5 ? other : this;
}

class ZikirFonts {
  /// Kendi Arapça fontunu pubspec.yaml'a ekledikten sonra ailesinin adını yaz.
  /// null ise Google Fonts "Amiri Quran" kullanılır (mushaf tarzı Nesih).
  static const String? customArabicFamily = null;

  static TextStyle arabic(double size, {Color? color}) {
    if (customArabicFamily != null) {
      return TextStyle(fontFamily: customArabicFamily, fontSize: size, height: 2.1, color: color);
    }
    return GoogleFonts.amiriQuran(fontSize: size, height: 2.1, color: color);
  }

  static TextStyle serif(double size,
          {Color? color,
          FontWeight weight = FontWeight.w500,
          FontStyle style = FontStyle.normal,
          double height = 1.5}) =>
      GoogleFonts.notoSerif(
          fontSize: size, color: color, fontWeight: weight, fontStyle: style, height: height);

  static TextStyle sans(double size,
          {Color? color,
          FontWeight weight = FontWeight.w400,
          FontStyle style = FontStyle.normal,
          double height = 1.5}) =>
      GoogleFonts.notoSans(
          fontSize: size, color: color, fontWeight: weight, fontStyle: style, height: height);
}

class ZikirTheme {
  static ThemeData build({bool dark = true}) {
    final p = dark ? ZikirPalette.night : ZikirPalette.light;
    final scheme = ColorScheme.fromSeed(
      seedColor: p.okunus,
      brightness: dark ? Brightness.dark : Brightness.light,
    ).copyWith(surface: p.paper);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.paper,
      extensions: [p],
      appBarTheme: AppBarTheme(
        backgroundColor: p.paper,
        foregroundColor: p.title,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: ZikirFonts.serif(18, weight: FontWeight.w700, color: p.title),
      ),
      textTheme: GoogleFonts.notoSansTextTheme(
          dark ? ThemeData.dark().textTheme : ThemeData.light().textTheme),
      dividerColor: p.border,
    );
  }
}
