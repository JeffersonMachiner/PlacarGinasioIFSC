// "App" simulado: usa a lógica REAL (MatchState/Sport) e envia ao servidor
// do mesmo jeito que o PlacarSyncService (POST JSON com Bearer token).
import 'dart:convert';
import 'dart:io';
import 'package:placar_esportivo/models/match_state.dart';
import 'package:placar_esportivo/models/sport.dart';

final cliente = HttpClient();
final codigos = <int>[];

/// Igual ao PlacarSyncService: um envio por vez; só o retrato mais recente
/// fica na fila (os intermediários são descartados).
Map<String, dynamic>? _pendente;
bool _enviando = false;
Future<void> _fila = Future.value();
void enviar(Map<String, dynamic> retrato) {
  _pendente = retrato;
  if (_enviando) return;
  _enviando = true;
  _fila = () async {
    while (_pendente != null) {
      final r = _pendente!;
      _pendente = null;
      codigos.add(await postar(r));
    }
    _enviando = false;
  }();
}
String token = 'abc';

Future<int> postar(Map<String, dynamic> corpo) async {
  final req = await cliente.postUrl(Uri.parse('http://localhost:3111/api/placar'));
  req.headers.set('Content-Type', 'application/json; charset=utf-8');
  if (token.isNotEmpty) req.headers.set('Authorization', 'Bearer $token');
  req.add(utf8.encode(jsonEncode(corpo)));
  final res = await req.close();
  await res.drain();
  return res.statusCode;
}

MatchState novo(Sport s) {
  final m = MatchState(s);
  m.onSync = () => enviar(m.toJson());
  return m;
}

void pts(MatchState m, bool a, int n) {
  for (var i = 0; i < n; i++) { a ? m.incrementarA() : m.incrementarB(); }
}

/// Marca pontos alternados (A, B, A, B...) até chegar a nA x nB, como num jogo real.
void jogo(MatchState m, int nA, int nB) {
  var a = 0, b = 0;
  while (a < nA || b < nB) {
    if (a < nA) { m.incrementarA(); a++; }
    if (b < nB) { m.incrementarB(); b++; }
  }
}

Future<void> main(List<String> args) async {
  final cenario = args.first;
  late MatchState m;
  switch (cenario) {
    case 'token_errado':
      token = 'errado';
      final cod = await postar(MatchState(Sport.futebol).toJson());
      print('HTTP $cod');
      return;
    case 'basquete':
      m = novo(Sport.basquete);
      m.definirNomes('Tubarão', 'Visitante FC');
      jogo(m, 48, 41);
      m.somarFaltaA(); m.somarFaltaA(); m.somarFaltaA(); m.somarFaltaB(); m.somarFaltaB();
      m.proximoPeriodo(); m.proximoPeriodo();
      m.alternarCronometro(); // relógio correndo na TV
      break;
    case 'volei':
      m = novo(Sport.volei);
      m.definirNomes('IFSC', 'Rival');
      jogo(m, 25, 20);   // set 1: 25 x 20
      jogo(m, 23, 25);   // set 2: 23 x 25
      jogo(m, 17, 12);   // set 3 em andamento
      break;
    case 'tenis_mesa_final':
      m = novo(Sport.tenisMesa);
      m.definirNomes('Ana', 'Bia');
      jogo(m, 11, 8); jogo(m, 7, 11); jogo(m, 11, 9); jogo(m, 11, 6);
      break;
    case 'queimada':
      m = novo(Sport.fromJson({'nome': 'Queimada', 'modo': 'simples', 'rotuloPonto': 'vidas'}));
      m.definirNomes('Azuis', 'Verdes');
      jogo(m, 7, 4);
      break;
    case 'futsal':
      m = novo(Sport.futsal);
      m.definirNomes('Time A', 'Time B');
      jogo(m, 3, 3);
      m.somarFaltaA(); m.somarFaltaB();
      m.definirDuracao(const Duration(minutes: 20));
      break;
    default:
      throw 'cenário desconhecido';
  }
  await _fila;
  print('envios=${codigos.length} códigos=${codigos.toSet()}');
  // Mantém o MatchState vivo (cronômetro correndo) só o tempo do print
  await Future.delayed(const Duration(milliseconds: 100));
  exit(0);
}
