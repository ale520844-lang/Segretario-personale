import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/home_screen.dart';
import 'services/item_repository.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Barra di stato con icone chiare su sfondo scuro.
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: AppColors.background,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  // Carica i dati salvati prima di mostrare l'app.
  final repo = await ItemRepository.load();
  runApp(SegretarioApp(repo: repo));
}

class SegretarioApp extends StatelessWidget {
  final ItemRepository repo;
  const SegretarioApp({super.key, required this.repo});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Segretario',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      themeMode: ThemeMode.dark, // Solo tema notte
      darkTheme: buildTheme(),
      home: HomeScreen(repo: repo),
    );
  }
}
