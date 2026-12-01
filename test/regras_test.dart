import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:placar_esportivo/models/match_state.dart';
import 'package:placar_esportivo/models/sport.dart';

int ok = 0, falhas = 0;
void t(String nome, bool cond, [Object? detalhe]) {
  if (cond) { ok++; print('  PASSOU  $nome'); }
  else { falhas++; print('  FALHOU  $nome  ${detalhe ?? ""}'); }
}

void marcar(MatchState m, bool a, int n) {
  for (var i = 0; i < n; i++) { a ? m.incrementarA() : m.incrementarB(); }
}

void main() {
  test('regras do placar (sets, cronômetro, JSON)', () async {
  print('== Vôlei (25 pts, diferença de 2, decisivo em 15, melhor de 5)');
  var m = MatchState(Sport.volei);
  marcar(m, true, 24); marcar(m, false, 24);
  m.incrementarA();
  t('25 x 24 ainda NÃO fecha o set', m.setsGanhosA == 0 && m.pontosA == 25, '${m.pontosA}x${m.pontosB}');
  m.incrementarA();
  t('26 x 24 fecha o set e zera os pontos', m.setsGanhosA == 1 && m.pontosA == 0 && m.historicoSets.first == '26 x 24');
  // set 2 e 3 -> B, A: chegar a 2x2
  marcar(m, false, 25); marcar(m, true, 25); marcar(m, false, 25);
  t('após 4 sets o placar de sets é 2 x 2', m.setsGanhosA == 2 && m.setsGanhosB == 2, '${m.setsGanhosA}x${m.setsGanhosB}');
  marcar(m, true, 14); marcar(m, false, 14);
  m.incrementarA();
  t('set decisivo: 15 x 14 ainda não fecha', !m.jogoFinalizado);
  m.incrementarA();
  t('set decisivo fecha em 16 x 14 (meta 15)', m.jogoFinalizado && m.setsGanhosA == 3 && m.mensagemFinal == 'Time A venceu a partida!', m.mensagemFinal);
  m.incrementarB();
  t('depois do fim, pontos são bloqueados', m.pontosB == 0);
  m.resetar();
  t('reiniciar zera tudo', !m.jogoFinalizado && m.setsGanhosA == 0 && m.historicoSets.isEmpty);

  print('== Tênis (games: 6, diferença de 2, melhor de 3)');
  m = MatchState(Sport.tenis);
  marcar(m, true, 5); marcar(m, false, 5); m.incrementarA();
  t('6 x 5 não fecha', m.setsGanhosA == 0);
  m.incrementarA();
  t('7 x 5 fecha', m.setsGanhosA == 1 && m.historicoSets.first == '7 x 5');
  marcar(m, true, 6);
  t('2 sets ganhos encerra a partida', m.jogoFinalizado);

  print('== Tênis de mesa (11 pts, melhor de 5)');
  m = MatchState(Sport.tenisMesa);
  marcar(m, true, 10); marcar(m, false, 10); m.incrementarB();
  t('11 x 10 não fecha', m.setsGanhosB == 0);
  m.incrementarB();
  t('12 x 10 fecha o set', m.setsGanhosB == 1);
  for (var i = 0; i < 2; i++) { marcar(m, false, 11); }
  t('3 sets para o B encerra', m.jogoFinalizado && m.mensagemFinal == 'Time B venceu a partida!', m.mensagemFinal);

  t('fim de jogo: número do set fica em 3 (não vira 4)', m.toJson()['setAtual'] == 3, m.toJson()['setAtual']);

  print('== Badminton (21 pts, melhor de 3)');
  m = MatchState(Sport.badminton);
  marcar(m, true, 21); marcar(m, true, 21);
  t('2 sets de 21 a 0 encerram', m.jogoFinalizado && m.historicoSets.length == 2);

  print('== Vôlei de praia (21, decisivo em 15, melhor de 3)');
  m = MatchState(Sport.voleiPraia);
  marcar(m, true, 21); marcar(m, false, 21);
  marcar(m, true, 14); marcar(m, false, 13); m.incrementarA();
  t('3º set fecha em 15 x 13', m.jogoFinalizado && m.historicoSets.last == '15 x 13', m.historicoSets);

  print('== Esporte PERSONALIZADO em sets (meta 5, sem vantagem, 1 set)');
  final custom = Sport.fromJson({'nome': 'Futevôlei', 'modo': 'sets', 'setsParaVencer': 1, 'metaSet': 5, 'diferencaMinima': 1, 'rotuloPonto': 'pontos'});
  m = MatchState(custom);
  marcar(m, false, 5);
  t('5 pontos fecham o set e a partida', m.jogoFinalizado && m.mensagemFinal == 'Time B venceu a partida!');
  t('nome e id corretos', custom.nome == 'Futevôlei' && custom.id == 'personalizado');

  print('== Esporte PERSONALIZADO só pontos (Queimada)');
  final simples = Sport.fromJson({'nome': 'Queimada', 'modo': 'simples', 'rotuloPonto': 'vidas'});
  m = MatchState(simples);
  marcar(m, true, 30);
  m.decrementarA();
  var j = m.toJson();
  t('sem sets/fim de jogo: 29 vidas e continua', m.pontosA == 29 && !m.jogoFinalizado);
  t('JSON: modo=simples, sem cronômetro nem set', j['regras']['modo'] == 'simples' && j['cronometro'] == null && j['setAtual'] == null);
  t('JSON: rotuloPontos=vidas', j['regras']['rotuloPontos'] == 'vidas');

  print('== Limites de pontuação');
  m = MatchState(simples);
  m.decrementarA(); m.decrementarB();
  t('pontos nunca ficam negativos', m.pontosA == 0 && m.pontosB == 0);

  print('== fromJson com dados ruins');
  final ruim = Sport.fromJson({'modo': 'xyz', 'totalPeriodos': -4, 'metaSet': 'abc', 'minutosPeriodo': null, 'diferencaMinima': 0});
  t('modo inválido vira "simples"', ruim.modo == ModoJogo.simples);
  t('números inválidos viram valores seguros', ruim.totalPeriodos >= 1 && ruim.diferencaMinima >= 1 && ruim.duracaoPeriodoPadrao.inMinutes >= 1);
  t('nome vazio vira "Personalizado"', ruim.nome == 'Personalizado');
  final volta = Sport.fromJson(jsonDecode(jsonEncode(custom.toConfigJson())) as Map<String, dynamic>);
  t('salvar e carregar mantém a configuração', volta.nome == custom.nome && volta.metaSetPadrao == 5 && volta.setsParaVencer == 1 && volta.modo == ModoJogo.sets);

  print('== Modo cronômetro (futebol com 2 períodos de 3 s)');
  m = MatchState(Sport.futebol);
  var envios = 0;
  m.onSync = () => envios++;
  m.definirDuracao(const Duration(seconds: 3));
  t('definirDuracao ajusta o tempo restante', m.tempoRestante.inSeconds == 3);
  m.alternarCronometro();
  t('iniciar liga o cronômetro', m.cronometroAtivo);
  m.definirDuracao(const Duration(seconds: 99));
  t('não permite mudar duração com o relógio correndo', m.duracaoPeriodo.inSeconds == 3);
  await Future.delayed(const Duration(milliseconds: 4300));
  t('chega a 00:00, para sozinho e marca esgotado', m.tempoRestante == Duration.zero && m.tempoEsgotado && !m.cronometroAtivo, '${m.tempoRestante} ativo=${m.cronometroAtivo}');
  t('onSync foi chamado ao iniciar e ao esgotar (e não a cada segundo)', envios >= 3 && envios <= 4, 'envios=$envios');
  m.alternarCronometro();
  t('com tempo esgotado não reinicia', !m.cronometroAtivo);
  m.proximoPeriodo();
  t('próximo tempo recarrega 3 s e vai para o 2º', m.periodoAtual == 2 && m.tempoRestante.inSeconds == 3 && !m.tempoEsgotado);
  m.proximoPeriodo();
  t('não passa do último período', m.periodoAtual == 2);
  m.somarFaltaA(); m.somarFaltaA();
  j = m.toJson();
  t('JSON de tempo: cronômetro presente, setAtual nulo, faltas=2', j['cronometro'] != null && j['setAtual'] == null && j['timeA']['faltas'] == 2);
  m.dispose();

  print('== JSON de TODOS os esportes do catálogo');
  for (final s in [...Sport.catalogo, custom, simples]) {
    final mm = MatchState(s);
    final x = mm.toJson();
    final txt = jsonEncode(x);
    final modoOk = x['regras']['modo'] == s.modo.name &&
        (s.usaCronometro ? x['cronometro'] != null : x['cronometro'] == null) &&
        (s.usaSets ? x['setAtual'] == 1 : x['setAtual'] == null);
    t('${s.nome.padRight(16)} modo=${s.modo.name.padRight(7)} JSON ok (${txt.length} bytes)', modoOk);
    mm.dispose();
  }
  print('\nRESULTADO: $ok passaram, $falhas falharam');
  expect(falhas, 0, reason: '$falhas verificação(ões) falharam, veja os FALHOU acima');
  }, timeout: const Timeout(Duration(seconds: 30)));
}
