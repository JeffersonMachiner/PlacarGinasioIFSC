import 'package:flutter/material.dart';
import '../models/sport.dart';
import '../widgets/custom_sport_dialog.dart';
import '../widgets/server_config_dialog.dart';
import 'scoreboard_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060606),
      appBar: AppBar(
        backgroundColor: const Color(0xFF060606),
        elevation: 0,
        title: const Text(
          'PLACAR ESPORTIVO',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 3),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_ethernet, color: Colors.white54),
            tooltip: 'Servidor do placar web',
            onPressed: () => mostrarConfigServidor(context),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          children: [
            ...Sport.catalogo.map((sport) => _CartaoEsporte(sport: sport)),
            const _CartaoPersonalizado(),
          ],
        ),
      ),
    );
  }
}

class _CartaoEsporte extends StatelessWidget {
  const _CartaoEsporte({required this.sport});
  final Sport sport;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ScoreboardScreen(sport: sport)),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A1A1A), Color(0xFF0B0B0B)],
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF2E2E2E), width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(sport.icone, size: 48, color: sport.cor),
            const SizedBox(height: 12),
            Text(
              sport.nome.toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Card que abre o formulário para criar qualquer outro esporte.
class _CartaoPersonalizado extends StatelessWidget {
  const _CartaoPersonalizado();

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () async {
        final sport = await mostrarCriarEsporte(context);
        if (sport == null || !context.mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ScoreboardScreen(sport: sport)),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0B0B0B),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF3A3A3A), width: 2),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_circle_outline, size: 48, color: Colors.white54),
            SizedBox(height: 12),
            Text(
              'OUTRO ESPORTE',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
