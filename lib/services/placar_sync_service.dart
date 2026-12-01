import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Situação do envio do placar para o servidor.
enum SyncStatus { desativado, enviando, online, erro }

/// Envia o estado da partida para o servidor, que repassa ao placar web.
///
/// Como cada envio é um retrato COMPLETO da partida (e não um comando como
/// "+1 ponto"), o servidor sempre fica correto mesmo se algum envio se perder.
/// Se o usuário tocar várias vezes seguidas, só o retrato mais recente vai
/// para a fila (os intermediários são descartados).
///
/// Para adaptar ao formato que o SEU servidor espera, mexa só em
/// [_postar] (método HTTP, headers) e em `MatchState.toJson()` (campos).
class PlacarSyncService extends ChangeNotifier {
  PlacarSyncService._();
  static final PlacarSyncService instance = PlacarSyncService._();

  static const _chaveUrl = 'sync_url';
  static const _chaveToken = 'sync_token';
  static const _chaveAtivo = 'sync_ativo';
  static const _tempoLimite = Duration(seconds: 5);
  static const _intervaloRetentativa = Duration(seconds: 3);

  String url = '';
  String token = '';
  bool ativo = false;

  SyncStatus status = SyncStatus.desativado;
  String? ultimoErro;

  Map<String, dynamic>? _pendente;
  bool _enviando = false;
  Timer? _retentativa;

  /// Lê a configuração salva. Chamar uma vez em `main()`.
  Future<void> carregar() async {
    final prefs = await SharedPreferences.getInstance();
    url = prefs.getString(_chaveUrl) ?? '';
    token = prefs.getString(_chaveToken) ?? '';
    ativo = prefs.getBool(_chaveAtivo) ?? false;
    status = _estaConfigurado ? SyncStatus.online : SyncStatus.desativado;
    // "online" aqui só significa "pronto"; o primeiro envio confirma.
  }

  bool get _estaConfigurado => ativo && urlValida(url);

  /// Aceita apenas http(s) com host preenchido.
  static bool urlValida(String valor) {
    final uri = Uri.tryParse(valor.trim());
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  Future<void> salvarConfig({
    required String novaUrl,
    required String novoToken,
    required bool novoAtivo,
  }) async {
    url = novaUrl.trim();
    token = novoToken.trim();
    ativo = novoAtivo;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_chaveUrl, url);
    await prefs.setString(_chaveToken, token);
    await prefs.setBool(_chaveAtivo, ativo);

    _retentativa?.cancel();
    ultimoErro = null;
    status = _estaConfigurado ? SyncStatus.online : SyncStatus.desativado;
    notifyListeners();
  }

  /// Agenda o envio de um retrato da partida.
  void enviar(Map<String, dynamic> retrato) {
    if (!_estaConfigurado) return;
    _retentativa?.cancel();
    _pendente = retrato;
    _drenar();
  }

  Future<void> _drenar() async {
    if (_enviando) return;
    _enviando = true;

    Map<String, dynamic>? ultimoTentado;
    while (_pendente != null) {
      final retrato = _pendente!;
      _pendente = null;
      ultimoTentado = retrato;

      _definirStatus(SyncStatus.enviando);
      final erro = await _postar(url, token, retrato);

      if (erro == null) {
        ultimoErro = null;
        _definirStatus(SyncStatus.online);
      } else {
        ultimoErro = erro;
        _definirStatus(SyncStatus.erro);
      }
    }

    _enviando = false;

    // Falhou e ninguém mandou nada mais novo: tenta de novo daqui a pouco.
    if (status == SyncStatus.erro && ultimoTentado != null) {
      final reenvio = ultimoTentado;
      _retentativa = Timer(_intervaloRetentativa, () {
        if (_pendente == null) enviar(reenvio);
      });
    }
  }

  /// Envia um retrato avulso usando a configuração informada (sem salvar).
  /// Retorna `null` se deu certo, ou a mensagem de erro.
  Future<String?> testar({
    required String urlTeste,
    required String tokenTeste,
    required Map<String, dynamic> retrato,
  }) {
    if (!urlValida(urlTeste)) {
      return Future.value('URL inválida. Use algo como http://192.168.0.10:3000/api/placar');
    }
    return _postar(urlTeste.trim(), tokenTeste.trim(), retrato);
  }

  /// Faz o POST. Retorna `null` em sucesso (HTTP 2xx) ou o texto do erro.
  Future<String?> _postar(
    String destino,
    String tokenAuth,
    Map<String, dynamic> retrato,
  ) async {
    try {
      final resposta = await http
          .post(
            Uri.parse(destino),
            headers: {
              'Content-Type': 'application/json; charset=utf-8',
              if (tokenAuth.isNotEmpty) 'Authorization': 'Bearer $tokenAuth',
            },
            body: jsonEncode(retrato),
          )
          .timeout(_tempoLimite);

      if (resposta.statusCode >= 200 && resposta.statusCode < 300) return null;
      if (resposta.statusCode == 401 || resposta.statusCode == 403) {
        return 'Servidor recusou o acesso (HTTP ${resposta.statusCode}). Confira o token.';
      }
      return 'Servidor respondeu HTTP ${resposta.statusCode}.';
    } on TimeoutException {
      return 'Sem resposta do servidor (tempo esgotado).';
    } catch (e) {
      return 'Não foi possível conectar: $e';
    }
  }

  void _definirStatus(SyncStatus novo) {
    if (status == novo) return;
    status = novo;
    notifyListeners();
  }
}
