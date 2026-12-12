// Overload — a progressive-overload gym tracker.
// Created by Lyam & Claude.
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'home_screen.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.bg,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  await app.load();
  runApp(const OverloadApp());
}

class OverloadApp extends StatelessWidget {
  const OverloadApp({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (_, _) => MaterialApp(
          title: 'Overload',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          home: const HomeScreen(),
        ),
      );
}
