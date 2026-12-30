import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tema paleti. Gündüz: sıcak fildişi + nane yeşili. Gece: simsiyah değil, derin petrol yeşili.
///
/// RENK KURALI (değişmez): Okunuştaki iki vurgu rengi HER temada ayrı kalır:
///  * kırmızı  -> kalın harf (veride FF0000)
///  * turuncu  -> ince harf  (veride C00000)
@immutable
class ZikirPalette extends ThemeExtension<ZikirPalette> {
  const ZikirPalette({
    required this.dark,
    required this.paper,
    required this.card,
    required this.border,
    required this.arabicBg,
    required this.gold,
    required this.goldSoft,
    required this.medalInner,
    required this.ink,
    required this.title,
    required this.okunus,
    required this.okunusBg,
    required this.meal,
    required this.mealBg,
    required this.aside,
    required this.info,
    required this.dailyBg,
    required this.heroA,
    required this.heroB,
    required this.heroText,
    required this.heroMuted,
    required this.thick,
    required this.thin,
    required this.back,
    required this.onBack,
    required this.green,
    required this.duaCard,
  });

  final bool dark;
  final Color paper, card, border, arabicBg, gold, goldSoft, medalInner;
  final Color ink, title, okunus, okunusBg, meal, mealBg, aside, info;
  final Color dailyBg, heroA, heroB, heroText, heroMuted;

  /// Kalın harf (kırmızı) ve ince harf (turuncu).
  final Color thick, thin;

  /// Ana sayfa ve bölüm sayfasının zemini ile üstündeki yazı/simge rengi.
  final Color back, onBack;

  /// Metin içindeki yeşil kelimeler: ana yazıdan net ayrılan canlı yeşil.
  final Color green;

  /// Duâ kartının zemini (ayar penceresi ve ana sayfa bundan etkilenmez).
  final Color duaCard;

  static const light = ZikirPalette(
    dark: false,
    paper: Color(0xFFE3DFD8),
    card: Color(0xFFF0EDE8),
    border: Color(0xFFD8D2C8),
    arabicBg: Color(0xFFFFF8E8),
    gold: Color(0xFFC8902E),
    goldSoft: Color(0xFFF0D9A0),
    medalInner: Color(0xFFFFF3D9),
    ink: Color(0xFF2B2A26),
    title: Color(0xFF1D4B43),
    okunus: Color(0xFF17603F),
    okunusBg: Color(0xFFEEF8F0),
    meal: Color(0xFF2E4C6C),
    mealBg: Color(0xFFEFF4FA),
    aside: Color(0xFF1F628F),
    info: Color(0xFF4F4734),
    dailyBg: Color(0xFFFFEFC9),
    heroA: Color(0xFF1F8A70),
    heroB: Color(0xFF17695A),
    heroText: Color(0xFFFFF8EC),
    heroMuted: Color(0xFFD3F0E6),
    thick: Color(0xFFD00000),
    thin: Color(0xFFDB6B00),
    back: Color(0xFF1F2A44),
    onBack: Color(0xFFF3EBD6),
    green: Color(0xFF008A37),
    duaCard: Color(0xFFBEDBB8),
  );

  static const night = ZikirPalette(
    dark: true,
    paper: Color(0xFF10292C),
    card: Color(0xFF17383C),
    border: Color(0xFF2A5A5E),
    arabicBg: Color(0xFF1D4448),
    gold: Color(0xFFE8C170),
    goldSoft: Color(0xFF8A7440),
    medalInner: Color(0xFF214A4E),
    ink: Color(0xFFFFF3D6),
    title: Color(0xFFF6DD9A),
    okunus: Color(0xFF8EE0A8),
    okunusBg: Color(0xFF1B4547),
    meal: Color(0xFFBAD6F2),
    mealBg: Color(0xFF1B3F52),
    aside: Color(0xFF7CC4FF),
    info: Color(0xFFB3C7C0),
    dailyBg: Color(0xFF244B44),
    heroA: Color(0xFF1E6B62),
    heroB: Color(0xFF134A47),
    heroText: Color(0xFFFFF3D6),
    heroMuted: Color(0xFFBFE3D8),
    thick: Color(0xFFFF6B6B),
    thin: Color(0xFFFFA630),
    back: Color(0xFF10292C),
    onBack: Color(0xFFF6DD9A),
    green: Color(0xFF4EEB7E),
    duaCard: Color(0xFF17383C),
  );

  static ZikirPalette of(BuildContext context) =>
      Theme.of(context).extension<ZikirPalette>() ?? light;

  /// Bölüm kartları için: bir vurgu rengini kart rengiyle harmanlar.
  Color tint(int seed, {double strength = 0.16}) {
    final a = (strength * 255).round() << 24;
    return Color.alphaBlend(Color(a | (seed & 0xFFFFFF)), card);
  }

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
  /// null ise "Scheherazade New" kullanılır: harekeli Arapçayı (şedde, sükûn, Kur'an
  /// işaretleri) doğru konumlandıran, renkli olmayan bir Nesih fontudur.
  static const String? customArabicFamily = null;

  static TextStyle arabic(double size, {Color? color}) {
    if (customArabicFamily != null) {
      return TextStyle(
          fontFamily: customArabicFamily, fontSize: size, height: 2.1, color: color, letterSpacing: 0);
    }
    return GoogleFonts.scheherazadeNew(fontSize: size, height: 2.1, color: color, letterSpacing: 0);
  }

  /// Türkçe (Latin) yazı tipi seçimi (okuma ayarlarından).
  /// false: Plus Jakarta Sans (uygulamaya gömülü, internetsiz çalışır).
  /// Varsayılan Google Sans Flex'tir.
  /// true: Google Sans Flex (google_fonts ile ilk kullanımda internetten iner).
  static bool useFlex = true;

  static const String _jakarta = 'PlusJakartaSans';

  static String? get latinFamily => useFlex ? GoogleFonts.googleSansFlex().fontFamily : _jakarta;

  /// Renkli harfler için orta kalın parça. google_fonts her kalınlığı ayrı aile olarak yüklediğinden
  /// Flex'te kalın dosya burada ayrıca istenir.
  static TextStyle bold(TextStyle span) {
    final b = span.copyWith(fontWeight: FontWeight.w500);
    return useFlex ? GoogleFonts.googleSansFlex(textStyle: b) : b;
  }

  static TextStyle sans(double size,
      {Color? color,
      FontWeight weight = FontWeight.w400,
      FontStyle style = FontStyle.normal,
      double height = 1.5,
      double wordSpacing = 0.0}) {
    final base = TextStyle(
        fontSize: size,
        color: color,
        fontWeight: weight,
        fontStyle: style,
        height: height,
        letterSpacing: weight == FontWeight.w400 ? -0.01 * size : 0,
        wordSpacing: wordSpacing);
    return useFlex ? GoogleFonts.googleSansFlex(textStyle: base) : base.copyWith(fontFamily: _jakarta);
  }
}

class ZikirTheme {
  static ThemeData build({bool dark = false}) {
    final p = dark ? ZikirPalette.night : ZikirPalette.light;
    final scheme = ColorScheme.fromSeed(
      seedColor: p.heroA,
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
        titleTextStyle: ZikirFonts.sans(15, weight: FontWeight.w500, color: p.title),
      ),
      textTheme:
          (dark ? ThemeData.dark().textTheme : ThemeData.light().textTheme).apply(fontFamily: ZikirFonts.latinFamily),
      dividerColor: p.border,
    );
  }
}
