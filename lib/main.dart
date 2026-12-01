import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';
import 'services/placar_sync_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PlacarSyncService.instance.carregar();
  runApp(const PlacarApp());
}

class PlacarApp extends StatelessWidget {
  const PlacarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Placar Esportivo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF121212),
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepOrange,
          brightness: Brightness.dark,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
