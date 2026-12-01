import 'package:flutter/material.dart';
import '../models/match_state.dart';
import '../models/sport.dart';
import '../services/placar_sync_service.dart';
import '../widgets/led_digit_box.dart';
import '../widgets/server_config_dialog.dart';

/// Largura de projeto do painel. Todo o desenho é feito nessa escala e
/// depois reduzido/ampliado com FittedBox, para manter as proporções do
/// placar real em qualquer tela.
const double _larguraPainel = 760;

class ScoreboardScreen extends StatefulWidget {
  const ScoreboardScreen({super.key, required this.sport});
  final Sport sport;

  @override
  State<ScoreboardScreen> createState() => _ScoreboardScreenState();
}

class _ScoreboardScreenState extends State<ScoreboardScreen> {
  late final MatchState _match;
  final _sync = PlacarSyncService.instance;

  /// O placar de LED fica na TV (web). No app, por padrão, aparece só um
  /// resumo compacto; o painel completo é uma pré-visualização opcional.
  bool _mostrarPainel = false;

  @override
  void initState() {
    super.initState();
    _match = MatchState(widget.sport);
    _match.addListener(_atualizar);

    // Toda mudança na partida é enviada ao servidor (placar web).
    _match.onSync = () => _sync.enviar(_match.toJson());
    _sync.addListener(_atualizar);

    // Ao abrir a tela, já publica a partida (esporte, times, tempo inicial).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sync.enviar(_match.toJson());
    });
  }

  void _atualizar() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _match.removeListener(_atualizar);
    _sync.removeListener(_atualizar);
    _match.dispose();
    super.dispose();
  }

  Future<void> _configurarServidor() =>
      mostrarConfigServidor(context, gerarRetrato: _match.toJson);

  /// Ícone, cor e dica do indicador de conexão com o placar web.
  ({IconData icone, Color cor, String dica}) get _visualSync {
    switch (_sync.status) {
      case SyncStatus.desativado:
        return (
          icone: Icons.cloud_off,
          cor: Colors.white38,
          dica: 'Placar web desativado',
        );
      case SyncStatus.enviando:
        return (
          icone: Icons.cloud_sync,
          cor: corLedAmbar,
          dica: 'Enviando ao placar web...',
        );
      case SyncStatus.online:
        return (
          icone: Icons.cloud_done,
          cor: Colors.greenAccent,
          dica: 'Placar web atualizado',
        );
      case SyncStatus.erro:
        return (
          icone: Icons.cloud_off,
          cor: Colors.redAccent,
          dica: _sync.ultimoErro ?? 'Falha ao enviar ao placar web',
        );
    }
  }

  String _formatarTempo(Duration d) {
    final horas = d.inHours;
    final minutos = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final segundos = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return horas > 0 ? '$horas:$minutos:$segundos' : '$minutos:$segundos';
  }

  Future<void> _editarNomes() async {
    final controladorA = TextEditingController(text: _match.nomeA);
    final controladorB = TextEditingController(text: _match.nomeB);

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF161616),
        title: const Text('Nomes dos times',
            style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controladorA,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'Local'),
            ),
            TextField(
              controller: controladorB,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'Visitante'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              _match.definirNomes(controladorA.text, controladorB.text);
              Navigator.pop(context);
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  Future<void> _editarTempo() async {
    if (_match.cronometroAtivo) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pause o cronômetro para ajustar o tempo.')),
      );
      return;
    }

    final atual = _match.tempoRestante;
    final controladorMin = TextEditingController(
      text: atual.inMinutes.toString(),
    );
    final controladorSeg = TextEditingController(
      text: (atual.inSeconds.remainder(60)).toString().padLeft(2, '0'),
    );

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF161616),
        title: const Text('Tempo do período',
            style: TextStyle(color: Colors.white)),
        content: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Expanded(
              child: TextField(
                controller: controladorMin,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: 'Minutos'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: controladorSeg,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: 'Segundos'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              final min = int.tryParse(controladorMin.text) ?? 0;
              final seg = int.tryParse(controladorSeg.text) ?? 0;
              _match.definirDuracao(Duration(minutes: min, seconds: seg));
              Navigator.pop(context);
            },
            child: const Text('Definir'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmarReset() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF161616),
        title: const Text('Reiniciar partida?',
            style: TextStyle(color: Colors.white)),
        content: const Text('Isso vai zerar o placar atual.',
            style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Reiniciar')),
        ],
      ),
    );
    if (confirmar == true) _match.resetar();
  }

  @override
  Widget build(BuildContext context) {
    final sport = widget.sport;

    return Scaffold(
      backgroundColor: const Color(0xFF060606),
      body: SafeArea(
        child: Column(
          children: [
            _barraSuperior(sport),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: _mostrarPainel
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _painel(sport),
                    )
                  : _resumo(sport),
            ),
            if (_match.jogoFinalizado) _faixaFinal(sport),
            Expanded(child: _controles(sport)),
          ],
        ),
      ),
    );
  }

  // ----------------------------------------------------------------- resumo

  /// Resumo compacto do jogo para quem está operando o controle.
  Widget _resumo(Sport sport) {
    final info = sport.usaCronometro
        ? '${sport.rotuloPeriodo.toUpperCase()} ${_match.periodoAtual}'
            '  •  ${_formatarTempo(_match.tempoRestante)}'
        : sport.usaSets
            ? 'SET ${_match.setsGanhosA + _match.setsGanhosB + 1}'
                '  •  SETS ${_match.setsGanhosA} x ${_match.setsGanhosB}'
            : sport.nome.toUpperCase();

    Widget lado(String nome, int pontos, CrossAxisAlignment alinh) => Expanded(
          child: Column(
            crossAxisAlignment: alinh,
            children: [
              Text(
                nome.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1),
              ),
              Text(
                '$pontos',
                style: const TextStyle(
                    color: corLedVermelho,
                    fontSize: 56,
                    fontWeight: FontWeight.w900,
                    height: 1.1),
              ),
            ],
          ),
        );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF2E2E2E), width: 2),
      ),
      child: Column(
        children: [
          Row(
            children: [
              lado(_match.nomeA, _match.pontosA, CrossAxisAlignment.start),
              lado(_match.nomeB, _match.pontosB, CrossAxisAlignment.end),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            info,
            style: TextStyle(
              color: _match.tempoEsgotado ? corLedVermelho : corLedAmbar,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
            ),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------------- painel

  Widget _painel(Sport sport) {
    final usaSets = sport.usaSets;
    final temLateral = usaSets || sport.usaFaltas;
    final rotuloLateral = usaSets ? 'SETS' : 'FALTAS';
    final lateralA = usaSets ? _match.setsGanhosA : _match.faltasA;
    final lateralB = usaSets ? _match.setsGanhosB : _match.faltasB;

    // Bloco central de baixo: período (modo tempo) ou número do set.
    String? rotuloCentro;
    var valorCentro = 0;
    if (sport.usaCronometro) {
      rotuloCentro = sport.rotuloPeriodo.toUpperCase();
      valorCentro = _match.periodoAtual;
    } else if (usaSets) {
      rotuloCentro = 'SET';
      valorCentro = _match.setsGanhosA + _match.setsGanhosB + 1;
    }

    return Container(
      width: _larguraPainel,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1A1A1A), Color(0xFF0B0B0B)],
        ),
        border: Border.all(color: const Color(0xFF2E2E2E), width: 2),
        boxShadow: const [
          BoxShadow(color: Colors.black, blurRadius: 20, offset: Offset(0, 8)),
        ],
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(26, 22, 26, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _linhaSuperior(sport, temLateral, rotuloLateral, lateralA, lateralB),
                const SizedBox(height: 24),
                _linhaPontos(sport, rotuloCentro, valorCentro),
                const SizedBox(height: 18),
                _linhaNomes(),
              ],
            ),
          ),
          const Positioned(top: 10, left: 10, child: Parafuso()),
          const Positioned(top: 10, right: 10, child: Parafuso()),
          const Positioned(bottom: 10, left: 10, child: Parafuso()),
          const Positioned(bottom: 10, right: 10, child: Parafuso()),
        ],
      ),
    );
  }

  Widget _linhaSuperior(Sport sport, bool temLateral, String rotulo,
      int valorA, int valorB) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        temLateral
            ? _colunaLateral(rotulo, valorA)
            : const SizedBox(width: 150),
        Expanded(
          child: Column(
            children: [
              const Text(
                'PLACAR ESPORTIVO',
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 10),
              if (sport.usaCronometro)
                LedDisplay(
                  valor: _formatarTempo(_match.tempoRestante),
                  cor: _match.tempoEsgotado ? corLedVermelho : corLedAmbar,
                  alturaDigito: 72,
                  paddingHorizontal: 22,
                  paddingVertical: 16,
                )
              else
                // Sem relógio: mostra o nome do esporte no lugar do cronômetro.
                SizedBox(
                  height: 104,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      sport.nome.toUpperCase(),
                      maxLines: 1,
                      style: const TextStyle(
                        color: corLedAmbar,
                        fontSize: 44,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 8,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        temLateral
            ? _colunaLateral(rotulo, valorB)
            : const SizedBox(width: 150),
      ],
    );
  }

  Widget _colunaLateral(String rotulo, int valor) {
    return SizedBox(
      width: 150,
      child: Column(
        children: [
          LedLabel(texto: rotulo, fontSize: 25),
          const SizedBox(height: 8),
          LedDisplay(
            valor: valor.toString(),
            cor: corLedVermelho,
            alturaDigito: 58,
            paddingHorizontal: 18,
            paddingVertical: 14,
          ),
        ],
      ),
    );
  }

  Widget _linhaPontos(Sport sport, String? rotuloCentro, int valorCentro) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _colunaPontos(sport, _match.pontosA),
        if (rotuloCentro != null)
          Column(
            children: [
              LedLabel(texto: rotuloCentro, fontSize: 25),
              const SizedBox(height: 8),
              LedDisplay(
                valor: valorCentro.toString(),
                cor: corLedVermelho,
                alturaDigito: 50,
                paddingHorizontal: 16,
                paddingVertical: 12,
              ),
            ],
          ),
        _colunaPontos(sport, _match.pontosB),
      ],
    );
  }

  Widget _colunaPontos(Sport sport, int pontos) {
    return Column(
      children: [
        LedLabel(texto: sport.rotuloPonto.toUpperCase(), fontSize: 28),
        const SizedBox(height: 8),
        LedDisplay(
          valor: pontos.toString().padLeft(3, '0'),
          cor: corLedVermelho,
          alturaDigito: 84,
          paddingHorizontal: 18,
          paddingVertical: 14,
        ),
      ],
    );
  }

  Widget _linhaNomes() {
    return Row(
      children: [
        Expanded(child: _nomeTime(_match.nomeA, Alignment.centerLeft)),
        const SizedBox(width: 24),
        Expanded(child: _nomeTime(_match.nomeB, Alignment.centerRight)),
      ],
    );
  }

  Widget _nomeTime(String nome, Alignment alinhamento) {
    return SizedBox(
      height: 58,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: alinhamento,
        child: Text(
          nome.toUpperCase(),
          maxLines: 1,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 54,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------------------- controles

  Widget _controles(Sport sport) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _painelTime(
                  nome: _match.nomeA,
                  onMenos: _match.decrementarA,
                  onMais: _match.incrementarA,
                  onFalta: sport.usaFaltas ? _match.somarFaltaA : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _painelTime(
                  nome: _match.nomeB,
                  onMenos: _match.decrementarB,
                  onMais: _match.incrementarB,
                  onFalta: sport.usaFaltas ? _match.somarFaltaB : null,
                ),
              ),
            ],
          ),
          if (sport.usaCronometro) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _botao(
                    _match.cronometroAtivo ? 'Pausar' : 'Iniciar',
                    _match.cronometroAtivo ? Icons.pause : Icons.play_arrow,
                    _match.jogoFinalizado ? null : _match.alternarCronometro,
                    cor: corLedAmbar,
                  ),
                ),
                if (_match.periodoAtual < sport.totalPeriodos) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: _botao(
                      'Próx. ${sport.rotuloPeriodo.toLowerCase()}',
                      Icons.skip_next,
                      _match.proximoPeriodo,
                      cor: corLedAmbar,
                    ),
                  ),
                ],
              ],
            ),
          ],
          if (sport.usaSets && _match.historicoSets.isNotEmpty) ...[
            const SizedBox(height: 16),
            _historicoSets(),
          ],
        ],
      ),
    );
  }

  Widget _painelTime({
    required String nome,
    required VoidCallback onMenos,
    required VoidCallback onMais,
    VoidCallback? onFalta,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF111111),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF262626)),
      ),
      child: Column(
        children: [
          Text(
            nome.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _botaoRedondo(Icons.remove, onMenos),
              const SizedBox(width: 14),
              _botaoRedondo(Icons.add, onMais),
            ],
          ),
          if (onFalta != null) ...[
            const SizedBox(height: 10),
            _botao('+1 falta', Icons.flag, onFalta, cor: Colors.white70),
          ],
        ],
      ),
    );
  }

  Widget _botaoRedondo(IconData icone, VoidCallback onTap) {
    return InkWell(
      onTap: _match.jogoFinalizado ? null : onTap,
      borderRadius: BorderRadius.circular(26),
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: corLedVermelho.withOpacity(0.10),
          border: Border.all(color: corLedVermelho, width: 1.5),
        ),
        child: Icon(icone, color: corLedVermelho, size: 24),
      ),
    );
  }

  Widget _botao(String texto, IconData icone, VoidCallback? onTap,
      {required Color cor}) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icone, size: 15, color: cor),
      label: Text(
        texto,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: cor, fontSize: 12),
      ),
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: cor.withOpacity(0.6)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      ),
    );
  }

  Widget _historicoSets() {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      children: _match.historicoSets
          .asMap()
          .entries
          .map(
            (e) => Chip(
              label: Text('Set ${e.key + 1}: ${e.value}'),
              backgroundColor: const Color(0xFF141414),
              side: BorderSide.none,
              labelStyle:
                  const TextStyle(color: Colors.white70, fontSize: 11),
            ),
          )
          .toList(),
    );
  }

  // ----------------------------------------------------------------- topo

  Widget _barraSuperior(Sport sport) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 6),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: Text(
              sport.nome.toUpperCase(),
              style: const TextStyle(
                color: Colors.white38,
                fontSize: 12,
                letterSpacing: 2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Builder(builder: (_) {
            final v = _visualSync;
            return IconButton(
              icon: Icon(v.icone, color: v.cor, size: 20),
              tooltip: v.dica,
              onPressed: _configurarServidor,
            );
          }),
          IconButton(
            icon: Icon(
              _mostrarPainel ? Icons.visibility : Icons.visibility_off,
              color: Colors.white54,
              size: 20,
            ),
            tooltip: _mostrarPainel
                ? 'Esconder pré-visualização do painel'
                : 'Mostrar pré-visualização do painel',
            onPressed: () => setState(() => _mostrarPainel = !_mostrarPainel),
          ),
          if (sport.usaCronometro)
            IconButton(
              icon: const Icon(Icons.timer_outlined,
                  color: Colors.white54, size: 20),
              tooltip: 'Ajustar tempo',
              onPressed: _editarTempo,
            ),
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.white54, size: 20),
            onPressed: _editarNomes,
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white54, size: 20),
            onPressed: _confirmarReset,
          ),
        ],
      ),
    );
  }

  Widget _faixaFinal(Sport sport) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: sport.cor.withOpacity(0.18),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: sport.cor),
      ),
      child: Text(
        _match.mensagemFinal ?? '',
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
