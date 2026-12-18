import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Yan çevirmede (landscape) durum çubuğunu ve alt gezinme çubuğunu gizler; sayfa tüm ekranı
/// kullanır (kenardan kaydırınca çubuklar geçici görünür). Çentik alanı ise SafeArea ile boş
/// bırakılır. Dikeyde normal görünüm. Host uygulamada istenmezse [enabled] = false yapılır.
class ImmersiveInLandscape extends StatefulWidget {
  const ImmersiveInLandscape({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<ImmersiveInLandscape> createState() => _ImmersiveInLandscapeState();
}

class _ImmersiveInLandscapeState extends State<ImmersiveInLandscape> {
  bool? _landscape;

  void _apply(bool landscape) {
    if (!widget.enabled || _landscape == landscape) return;
    _landscape = landscape;
    SystemChrome.setEnabledSystemUIMode(
        landscape ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
  }

  @override
  void dispose() {
    if (_landscape == true) SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final landscape = MediaQuery.of(context).orientation == Orientation.landscape;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _apply(landscape);
    });
    return widget.child;
  }
}
