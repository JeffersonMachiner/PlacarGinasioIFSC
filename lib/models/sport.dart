import 'package:flutter/material.dart';

/// Como o esporte é jogado. Tudo no app e na TV é derivado disso.
enum ModoJogo {
  /// Cronômetro regressivo + períodos (futebol, basquete, handebol, rugby...).
  tempo,

  /// Disputa em sets/games (vôlei, tênis, tênis de mesa, badminton...).
  sets,

  /// Apenas pontos, sem relógio nem sets (qualquer coisa simples).
  simples,
}

/// Regras e visual de um esporte. Os esportes prontos estão em
/// [Sport.catalogo]; qualquer outro pode ser criado com [Sport.fromJson]
/// (tela "Personalizado" da tela inicial).
class Sport {
  const Sport({
    required this.id,
    required this.nome,
    required this.icone,
    required this.cor,
    required this.modo,
    this.rotuloPonto = 'pontos',
    this.usaFaltas = false,
    // modo tempo
    this.rotuloPeriodo = 'Período',
    this.totalPeriodos = 1,
    this.duracaoPeriodoPadrao = const Duration(minutes: 10),
    // modo sets
    this.setsParaVencer = 0,
    this.metaSetPadrao = 0,
    this.metaSetDecisivo = 0,
    this.diferencaMinima = 2,
  });

  final String id;
  final String nome;
  final IconData icone;
  final Color cor;
  final ModoJogo modo;

  /// Nome do que se marca: pontos, gols, games, cestas...
  final String rotuloPonto;

  /// Mostra contagem de faltas por equipe.
  final bool usaFaltas;

  final String rotuloPeriodo;
  final int totalPeriodos;
  final Duration duracaoPeriodoPadrao;

  /// Sets necessários para vencer a partida (melhor de 5 = 3).
  final int setsParaVencer;

  /// Pontos para ganhar um set.
  final int metaSetPadrao;

  /// Pontos para ganhar o set decisivo (0 = igual aos demais).
  final int metaSetDecisivo;

  /// Diferença mínima para fechar o set (1 = sem vantagem).
  final int diferencaMinima;

  /// Identificador enviado ao servidor.
  String get name => id;

  bool get usaSets => modo == ModoJogo.sets;
  bool get usaCronometro => modo == ModoJogo.tempo;

  // ------------------------------------------------------ esportes prontos

  static const futebol = Sport(
    id: 'futebol',
    nome: 'Futebol',
    icone: Icons.sports_soccer,
    cor: Color(0xFF2E7D32),
    modo: ModoJogo.tempo,
    rotuloPonto: 'gols',
    usaFaltas: true,
    rotuloPeriodo: 'Tempo',
    totalPeriodos: 2,
    duracaoPeriodoPadrao: Duration(minutes: 45),
  );

  static const futsal = Sport(
    id: 'futsal',
    nome: 'Futsal',
    icone: Icons.sports_soccer,
    cor: Color(0xFF00897B),
    modo: ModoJogo.tempo,
    rotuloPonto: 'gols',
    usaFaltas: true,
    rotuloPeriodo: 'Tempo',
    totalPeriodos: 2,
    duracaoPeriodoPadrao: Duration(minutes: 20),
  );

  static const handebol = Sport(
    id: 'handebol',
    nome: 'Handebol',
    icone: Icons.sports_handball,
    cor: Color(0xFF1565C0),
    modo: ModoJogo.tempo,
    rotuloPonto: 'gols',
    usaFaltas: true,
    rotuloPeriodo: 'Tempo',
    totalPeriodos: 2,
    duracaoPeriodoPadrao: Duration(minutes: 30),
  );

  static const basquete = Sport(
    id: 'basquete',
    nome: 'Basquete',
    icone: Icons.sports_basketball,
    cor: Color(0xFFD84315),
    modo: ModoJogo.tempo,
    rotuloPonto: 'pontos',
    usaFaltas: true,
    rotuloPeriodo: 'Período',
    totalPeriodos: 4,
    duracaoPeriodoPadrao: Duration(minutes: 10),
  );

  static const rugby = Sport(
    id: 'rugby',
    nome: 'Rúgbi',
    icone: Icons.sports_rugby,
    cor: Color(0xFF6D4C41),
    modo: ModoJogo.tempo,
    rotuloPonto: 'pontos',
    rotuloPeriodo: 'Tempo',
    totalPeriodos: 2,
    duracaoPeriodoPadrao: Duration(minutes: 40),
  );

  static const volei = Sport(
    id: 'volei',
    nome: 'Vôlei',
    icone: Icons.sports_volleyball,
    cor: Color(0xFFEF6C00),
    modo: ModoJogo.sets,
    setsParaVencer: 3, // melhor de 5
    metaSetPadrao: 25,
    metaSetDecisivo: 15,
  );

  static const voleiPraia = Sport(
    id: 'volei_praia',
    nome: 'Vôlei de praia',
    icone: Icons.sports_volleyball,
    cor: Color(0xFFF9A825),
    modo: ModoJogo.sets,
    setsParaVencer: 2, // melhor de 3
    metaSetPadrao: 21,
    metaSetDecisivo: 15,
  );

  static const tenis = Sport(
    id: 'tenis',
    nome: 'Tênis',
    icone: Icons.sports_tennis,
    cor: Color(0xFFAFB42B),
    modo: ModoJogo.sets,
    rotuloPonto: 'games',
    setsParaVencer: 2, // melhor de 3
    metaSetPadrao: 6,
  );

  static const tenisMesa = Sport(
    id: 'tenis_mesa',
    nome: 'Tênis de mesa',
    icone: Icons.sports_tennis,
    cor: Color(0xFF5E35B1),
    modo: ModoJogo.sets,
    setsParaVencer: 3, // melhor de 5
    metaSetPadrao: 11,
  );

  static const badminton = Sport(
    id: 'badminton',
    nome: 'Badminton',
    icone: Icons.sports_tennis,
    cor: Color(0xFF00838F),
    modo: ModoJogo.sets,
    setsParaVencer: 2, // melhor de 3
    metaSetPadrao: 21,
  );

  /// Esportes que já vêm prontos na tela inicial.
  static const List<Sport> catalogo = [
    futebol,
    futsal,
    handebol,
    basquete,
    rugby,
    volei,
    voleiPraia,
    tenis,
    tenisMesa,
    badminton,
  ];

  // ---------------------------------------------------------- personalizado

  static const _corPersonalizado = Color(0xFF546E7A);

  /// Lê um esporte criado pelo usuário (salvo como JSON).
  factory Sport.fromJson(Map<String, dynamic> j) {
    int inteiro(String chave, int padrao, {int minimo = 0}) {
      final v = j[chave];
      final n = v is num ? v.toInt() : padrao;
      return n < minimo ? minimo : n;
    }

    final modo = ModoJogo.values.firstWhere(
      (m) => m.name == j['modo'],
      orElse: () => ModoJogo.simples,
    );
    final nome = (j['nome'] as String?)?.trim() ?? '';
    final rotuloPonto = (j['rotuloPonto'] as String?)?.trim() ?? '';
    final rotuloPeriodo = (j['rotuloPeriodo'] as String?)?.trim() ?? '';

    return Sport(
      id: 'personalizado',
      nome: nome.isEmpty ? 'Personalizado' : nome,
      icone: Icons.sports_score,
      cor: _corPersonalizado,
      modo: modo,
      rotuloPonto: rotuloPonto.isEmpty ? 'pontos' : rotuloPonto,
      usaFaltas: j['usaFaltas'] == true,
      rotuloPeriodo: rotuloPeriodo.isEmpty ? 'Período' : rotuloPeriodo,
      totalPeriodos: inteiro('totalPeriodos', 2, minimo: 1),
      duracaoPeriodoPadrao:
          Duration(minutes: inteiro('minutosPeriodo', 10, minimo: 1)),
      setsParaVencer: inteiro('setsParaVencer', 2, minimo: 1),
      metaSetPadrao: inteiro('metaSet', 21, minimo: 1),
      metaSetDecisivo: inteiro('metaSetDecisivo', 0),
      diferencaMinima: inteiro('diferencaMinima', 2, minimo: 1),
    );
  }

  Map<String, dynamic> toConfigJson() => {
        'nome': nome,
        'modo': modo.name,
        'rotuloPonto': rotuloPonto,
        'usaFaltas': usaFaltas,
        'rotuloPeriodo': rotuloPeriodo,
        'totalPeriodos': totalPeriodos,
        'minutosPeriodo': duracaoPeriodoPadrao.inMinutes,
        'setsParaVencer': setsParaVencer,
        'metaSet': metaSetPadrao,
        'metaSetDecisivo': metaSetDecisivo,
        'diferencaMinima': diferencaMinima,
      };
}
