import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme.dart';

/// Bölümler açıldığında kullanılan varsayılan yazı boyutu (ayarlardaki %85).
const double kDefaultScale = 0.85;

/// Okuma tercihleri. Cihazda kalıcı saklanır (shared_preferences); uygulama yeniden açılınca korunur.
class ReaderSettings extends ChangeNotifier {
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  double _scale = kDefaultScale;
  bool _showMeal = true;
  bool _showInfo = true;
  bool _dark = false;
  bool _italic = true;
  bool _boldEmphasis = true;
  LatinFont _latinFont = LatinFont.roboto;
  ArabicFont _arabicFont = ArabicFont.scheherazade;

  double get scale => _scale;
  bool get showMeal => _showMeal;
  bool get showInfo => _showInfo;
  bool get dark => _dark;

  /// Türkçe metinler italik mi (true) düz mü (false). Başlık ve Arapça bundan etkilenmez.
  bool get italic => _italic;

  /// Turuncu ve kırmızı (vurgulu) harfleri kalın göster. Yalnızca bu harfler kalın olur.
  bool get boldEmphasis => _boldEmphasis;
  LatinFont get latinFont => _latinFont;
  ArabicFont get arabicFont => _arabicFont;

  set scale(double v) => _set(() => _scale = v);
  set showMeal(bool v) => _set(() => _showMeal = v);
  set showInfo(bool v) => _set(() => _showInfo = v);
  set dark(bool v) => _set(() => _dark = v);
  set italic(bool v) => _set(() => _italic = v);
  set boldEmphasis(bool v) => _set(() => _boldEmphasis = v);
  set latinFont(LatinFont v) => _set(() => _latinFont = v);
  set arabicFont(ArabicFont v) => _set(() => _arabicFont = v);

  void _set(VoidCallback change) {
    change();
    notifyListeners();
    _save();
  }

  void reset() {
    _scale = kDefaultScale;
    _showMeal = true;
    _showInfo = true;
    _dark = false;
    _italic = true;
    _boldEmphasis = true;
    _latinFont = LatinFont.roboto;
    _arabicFont = ArabicFont.scheherazade;
    notifyListeners();
    _save();
  }

  /// Kayıtlı tercihleri yükler; depolama kullanılamazsa varsayılanlarla devam eder.
  Future<void> load() async {
    try {
      _scale = await _prefs.getDouble('scale') ?? kDefaultScale;
      _showMeal = await _prefs.getBool('showMeal') ?? true;
      _showInfo = await _prefs.getBool('showInfo') ?? true;
      _dark = await _prefs.getBool('dark') ?? false;
      _italic = await _prefs.getBool('italic') ?? true;
      _boldEmphasis = await _prefs.getBool('boldEmphasis') ?? true;
      final lf = await _prefs.getInt('latinFont');
      if (lf != null && lf >= 0 && lf < LatinFont.values.length) _latinFont = LatinFont.values[lf];
      final af = await _prefs.getInt('arabicFont');
      if (af != null && af >= 0 && af < ArabicFont.values.length) _arabicFont = ArabicFont.values[af];
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      await _prefs.setDouble('scale', _scale);
      await _prefs.setBool('showMeal', _showMeal);
      await _prefs.setBool('showInfo', _showInfo);
      await _prefs.setBool('dark', _dark);
      await _prefs.setBool('italic', _italic);
      await _prefs.setBool('boldEmphasis', _boldEmphasis);
      await _prefs.setInt('latinFont', _latinFont.index);
      await _prefs.setInt('arabicFont', _arabicFont.index);
    } catch (_) {}
  }
}

class ReaderScope extends InheritedNotifier<ReaderSettings> {
  const ReaderScope({super.key, required ReaderSettings settings, required super.child})
      : super(notifier: settings);

  /// build() içinde kullan: ayar değişince widget yeniden çizilir.
  static ReaderSettings of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ReaderScope>();
    assert(scope != null, 'ReaderScope bulunamadı. ZikirScope / ZikirDuaEntry kullan.');
    return scope!.notifier!;
  }

  /// Olay işleyicilerinde (onTap vb.) kullan: bağımlılık oluşturmaz.
  static ReaderSettings read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<ReaderScope>();
    assert(scope != null, 'ReaderScope bulunamadı. ZikirScope / ZikirDuaEntry kullan.');
    return scope!.notifier!;
  }
}

/// Modülün tema + ayar kapsamı. Host uygulamanın temasından bağımsız çalışır.
class ZikirScope extends StatelessWidget {
  const ZikirScope({super.key, required this.settings, required this.child});

  final ReaderSettings settings;
  final Widget child;

  @override
  Widget build(BuildContext context) => ReaderScope(
        settings: settings,
        child: ListenableBuilder(
          listenable: settings,
          builder: (_, c) {
            ZikirFonts.latin = settings.latinFont;
            ZikirFonts.arabicFont = settings.arabicFont;
            return Theme(data: ZikirTheme.build(dark: settings.dark), child: c!);
          },
          child: child,
        ),
      );
}

/// Yeni sayfa açar ve modülün kapsamını (tema + ayarlar) yeni route'a taşır.
Future<T?> pushZikirPage<T>(BuildContext context, WidgetBuilder builder) {
  final settings = ReaderScope.read(context);
  return Navigator.of(context).push<T>(MaterialPageRoute<T>(
    builder: (_) => ZikirScope(settings: settings, child: Builder(builder: builder)),
  ));
}
