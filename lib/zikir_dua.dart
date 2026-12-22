/// Zikir · İstiğfar · Duâ modülü.
///
/// Başka bir Flutter projesine entegrasyon: `ZikirDuaEntry()` widget'ını
/// herhangi bir route'a koymak yeterlidir (kendi teması ve ayarları vardır).
library;

import 'package:flutter/material.dart';

import 'models.dart';
import 'screens/home_screen.dart';
import 'settings.dart';
import 'widgets/immersive.dart';

export 'models.dart';
export 'screens/home_screen.dart';
export 'settings.dart';
export 'theme.dart';

class ZikirDuaEntry extends StatefulWidget {
  const ZikirDuaEntry({super.key, this.assetPath = DuaLibrary.defaultAsset});

  final String assetPath;

  @override
  State<ZikirDuaEntry> createState() => _ZikirDuaEntryState();
}

class _ZikirDuaEntryState extends State<ZikirDuaEntry> {
  final ReaderSettings _settings = ReaderSettings();
  late final Future<DuaLibrary> _future = DuaLibrary.load(widget.assetPath);

  @override
  void initState() {
    super.initState();
    _settings.load();
  }

  @override
  void dispose() {
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ImmersiveInLandscape(
      child: ZikirScope(
      settings: _settings,
      child: FutureBuilder<DuaLibrary>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return Scaffold(body: Center(child: Text('İçerik yüklenemedi: ${snap.error}')));
          }
          if (!snap.hasData) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          return HomeScreen(library: snap.data!);
        },
      ),
      ),
    );
  }
}
