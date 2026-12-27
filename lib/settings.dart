import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme.dart';

/// Bölümler açıldığında kullanılan varsayılan yazı boyutu (ayarlardaki %100).
const double kDefaultScale = 1.0;

/// Okuma tercihleri. Cihazda kalıcı saklanır (shared_preferences); uygulama yeniden açılınca korunur.
class ReaderSettings extends ChangeNotifier {
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  double _scale = kDefaultScale;
  bool _showMeal = true;
  bool _showInfo = true;
  bool _dark = false;
  bool _italic = false;
  bool _flex = true;
  bool _showOkunus = true;
  bool _underline = true;

  double get scale => _scale;
  bool get showMeal => _showMeal;
  bool get showInfo => _showInfo;
  bool get dark => _dark;
  bool get showOkunus => _showOkunus;

  /// İnce (turuncu) harflerin altı çizili mi: renk dışında ikinci bir ayırt edici.
  bool get underline => _underline;

  /// Türkçe metinler italik mi (true) düz mü (false). Başlık ve Arapça bundan etkilenmez.
  bool get italic => _italic;

  /// Google Sans Flex (true) ya da Plus Jakarta Sans (false).
  bool get flex => _flex;

  set flex(bool v) => _set(() => ZikirFonts.useFlex = _flex = v);
  set scale(double v) => _set(() => _scale = v);
  set showOkunus(bool v) => _set(() => _showOkunus = v);
  set underline(bool v) => _set(() => _underline = v);
  set showMeal(bool v) => _set(() => _showMeal = v);
  set showInfo(bool v) => _set(() => _showInfo = v);
  set dark(bool v) => _set(() => _dark = v);
  set italic(bool v) => _set(() => _italic = v);

  void _set(VoidCallback change) {
    change();
    notifyListeners();
    _save();
  }

  void reset() {
    _scale = kDefaultScale;
    _showOkunus = true;
    _underline = true;
    _showMeal = true;
    _showInfo = true;
    _dark = false;
    _italic = false;
    ZikirFonts.useFlex = _flex = true;
    notifyListeners();
    _save();
  }

  /// Kayıtlı tercihleri yükler; depolama kullanılamazsa varsayılanlarla devam eder.
  Future<void> load() async {
    try {
      _scale = await _prefs.getDouble('scale_v2') ?? kDefaultScale;
      _showMeal = await _prefs.getBool('showMeal') ?? true;
      _showInfo = await _prefs.getBool('showInfo') ?? true;
      _dark = await _prefs.getBool('dark') ?? false;
      _italic = await _prefs.getBool('italic_v2') ?? false;
      ZikirFonts.useFlex = _flex = await _prefs.getBool('flex_v2') ?? true;
      _showOkunus = await _prefs.getBool('showOkunus') ?? true;
      _underline = await _prefs.getBool('underline') ?? true;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      await _prefs.setDouble('scale_v2', _scale);
      await _prefs.setBool('showMeal', _showMeal);
      await _prefs.setBool('showInfo', _showInfo);
      await _prefs.setBool('dark', _dark);
      await _prefs.setBool('italic_v2', _italic);
      await _prefs.setBool('flex_v2', _flex);
      await _prefs.setBool('showOkunus', _showOkunus);
      await _prefs.setBool('underline', _underline);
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
          builder: (_, c) => Theme(data: ZikirTheme.build(dark: settings.dark), child: c!),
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
