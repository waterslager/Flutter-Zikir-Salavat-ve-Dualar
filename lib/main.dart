import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'theme.dart';
import 'zikir_dua.dart';

void main() => runApp(const ZikirDuaApp());

class ZikirDuaApp extends StatelessWidget {
  const ZikirDuaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appTitle,
      debugShowCheckedModeBanner: false,
      theme: ZikirTheme.build(),
      home: const ZikirDuaEntry(),
    );
  }
}
