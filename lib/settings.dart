import 'package:flutter/material.dart';

import 'theme.dart';

/// Okuma tercihleri (bellekte tutulur; kalıcılık için ileride shared_preferences eklenebilir).
/// Bölümler açıldığında kullanılan varsayılan yazı boyutu (ayarlardaki %85).
const double kDefaultScale = 0.85;

class ReaderSettings extends ChangeNotifier {
  double _scale = kDefaultScale;
  bool _showMeal = true;
  bool _showInfo = true;
  bool _dark = false;

  bool get dark => _dark;
  set dark(bool v) {
    _dark = v;
    notifyListeners();
  }

  double get scale => _scale;
  bool get showMeal => _showMeal;
  bool get showInfo => _showInfo;

  set scale(double v) {
    _scale = v;
    notifyListeners();
  }

  set showMeal(bool v) {
    _showMeal = v;
    notifyListeners();
  }

  set showInfo(bool v) {
    _showInfo = v;
    notifyListeners();
  }

  void reset() {
    _scale = kDefaultScale;
    _showMeal = true;
    _showInfo = true;
    _dark = false;
    notifyListeners();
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
