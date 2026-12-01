import 'dart:async';
import 'package:flutter/material.dart';
import 'sport.dart';

/// Guarda e controla todo o estado de uma partida em andamento.
class MatchState extends ChangeNotifier {
  MatchState(this.sport)
      : nomeA = 'Time A',
        nomeB = 'Time B',
        duracaoPeriodo = sport.duracaoPeriodoPadrao;

  final Sport sport;

  String nomeA;
  String nomeB;

  int pontosA = 0;
  int pontosB = 0;

  int setsGanhosA = 0;
  int setsGanhosB = 0;
  final List<String> historicoSets = [];

  int faltasA = 0;
  int faltasB = 0;

  int periodoAtual = 1;

  /// Duração de cada período. Pode ser ajustada livremente pelo usuário
  /// antes ou entre períodos (o cronômetro precisa estar parado).
  Duration duracaoPeriodo;

  /// Tempo que falta no período atual. Conta regressivamente até zero.
  late Duration tempoRestante = duracaoPeriodo;

  Timer? _timer;
  bool cronometroAtivo = false;
  bool tempoEsgotado = false;

  bool jogoFinalizado = false;
  String? mensagemFinal;

  /// Chamado a cada mudança relevante (pontos, nomes, cronômetro iniciado ou
  /// pausado, período, reset...). NÃO é chamado a cada segundo do cronômetro:
  /// o placar web conta o tempo sozinho a partir de `cronometro.restanteMs`.
  /// É usado para enviar o estado ao servidor.
  VoidCallback? onSync;

  int _ticksDesdeSync = 0;

  /// Notifica a tela e avisa quem está sincronizando.
  void _mudou() {
    notifyListeners();
    onSync?.call();
  }

  /// Retrato completo da partida, no formato enviado ao servidor.
  Map<String, dynamic> toJson() => {
        'esporte': sport.id,
        'esporteNome': sport.nome,
        // Regras que a TV usa para montar o painel de QUALQUER esporte.
        'regras': {
          'modo': sport.modo.name, // tempo | sets | simples
          'rotuloPontos': sport.rotuloPonto,
          'rotuloPeriodo': sport.rotuloPeriodo,
          'usaFaltas': sport.usaFaltas,
        },
        'timeA': {
          'nome': nomeA,
          'pontos': pontosA,
          'sets': setsGanhosA,
          'faltas': faltasA,
        },
        'timeB': {
          'nome': nomeB,
          'pontos': pontosB,
          'sets': setsGanhosB,
          'faltas': faltasB,
        },
        'periodo': periodoAtual,
        'totalPeriodos': sport.totalPeriodos,
        'setAtual': sport.usaSets ? setsGanhosA + setsGanhosB + 1 : null,
        'historicoSets': List<String>.from(historicoSets),
        'cronometro': sport.usaCronometro
            ? {
                'restanteMs': tempoRestante.inMilliseconds,
                'duracaoMs': duracaoPeriodo.inMilliseconds,
                'ativo': cronometroAtivo,
                'esgotado': tempoEsgotado,
              }
            : null,
        'jogoFinalizado': jogoFinalizado,
        'mensagemFinal': mensagemFinal,
        'atualizadoEm': DateTime.now().toUtc().toIso8601String(),
      };

  void definirNomes(String a, String b) {
    nomeA = a.trim().isEmpty ? 'Time A' : a.trim();
    nomeB = b.trim().isEmpty ? 'Time B' : b.trim();
    _mudou();
  }

  /// Define a duração do período (ex.: vinda de um diálogo "mm:ss").
  /// Só é permitido com o cronômetro parado; reinicia o tempo restante.
  void definirDuracao(Duration duracao) {
    if (cronometroAtivo || duracao <= Duration.zero) return;
    duracaoPeriodo = duracao;
    tempoRestante = duracao;
    tempoEsgotado = false;
    _mudou();
  }

  void alternarCronometro() {
    if (jogoFinalizado || tempoEsgotado) return;
    cronometroAtivo = !cronometroAtivo;
    if (cronometroAtivo) {
      _ticksDesdeSync = 0;
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        var sincronizar = false;
        if (tempoRestante <= const Duration(seconds: 1)) {
          tempoRestante = Duration.zero;
          tempoEsgotado = true;
          cronometroAtivo = false;
          _timer?.cancel();
          sincronizar = true;
        } else {
          tempoRestante -= const Duration(seconds: 1);
          // Reenvia a cada 15 s para o placar web corrigir qualquer deriva.
          if (++_ticksDesdeSync >= 15) {
            _ticksDesdeSync = 0;
            sincronizar = true;
          }
        }
        if (sincronizar) {
          _mudou();
        } else {
          notifyListeners();
        }
      });
    } else {
      _timer?.cancel();
    }
    _mudou();
  }

  void proximoPeriodo() {
    if (periodoAtual < sport.totalPeriodos) {
      periodoAtual++;
      _timer?.cancel();
      cronometroAtivo = false;
      tempoEsgotado = false;
      tempoRestante = duracaoPeriodo;
      _mudou();
    }
  }

  void somarFaltaA() {
    faltasA++;
    _mudou();
  }

  void somarFaltaB() {
    faltasB++;
    _mudou();
  }

  void incrementarA() => _alterarPontuacao(true, 1);
  void decrementarA() => _alterarPontuacao(true, -1);
  void incrementarB() => _alterarPontuacao(false, 1);
  void decrementarB() => _alterarPontuacao(false, -1);

  void _alterarPontuacao(bool timeA, int delta) {
    if (jogoFinalizado) return;

    if (timeA) {
      pontosA = (pontosA + delta).clamp(0, 999);
    } else {
      pontosB = (pontosB + delta).clamp(0, 999);
    }

    if (sport.usaSets && delta > 0) {
      _verificarFimDeSet();
    }

    _mudou();
  }

  void _verificarFimDeSet() {
    // No set decisivo, algumas modalidades usam meta menor (ex.: vôlei, 15).
    final setDecisivo =
        (setsGanhosA + setsGanhosB) == (sport.setsParaVencer * 2 - 2);
    final meta = setDecisivo && sport.metaSetDecisivo > 0
        ? sport.metaSetDecisivo
        : sport.metaSetPadrao;
    final dif = sport.diferencaMinima;

    final aVenceu = pontosA >= meta && pontosA - pontosB >= dif;
    final bVenceu = pontosB >= meta && pontosB - pontosA >= dif;

    if (!aVenceu && !bVenceu) return;

    historicoSets.add('$pontosA x $pontosB');

    if (aVenceu) {
      setsGanhosA++;
    } else {
      setsGanhosB++;
    }

    pontosA = 0;
    pontosB = 0;

    if (setsGanhosA >= sport.setsParaVencer) {
      jogoFinalizado = true;
      mensagemFinal = '$nomeA venceu a partida!';
      _timer?.cancel();
    } else if (setsGanhosB >= sport.setsParaVencer) {
      jogoFinalizado = true;
      mensagemFinal = '$nomeB venceu a partida!';
      _timer?.cancel();
    }
  }

  void resetar() {
    pontosA = 0;
    pontosB = 0;
    setsGanhosA = 0;
    setsGanhosB = 0;
    historicoSets.clear();
    faltasA = 0;
    faltasB = 0;
    periodoAtual = 1;
    tempoRestante = duracaoPeriodo;
    tempoEsgotado = false;
    cronometroAtivo = false;
    jogoFinalizado = false;
    mensagemFinal = null;
    _timer?.cancel();
    _mudou();
  }

  @override
  void dispose() {
    _timer?.cancel();
    onSync = null;
    super.dispose();
  }
}
