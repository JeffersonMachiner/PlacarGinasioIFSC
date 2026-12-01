import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/sport.dart';

const _chavePersonalizado = 'esporte_personalizado';

/// Abre o formulário para criar/editar um esporte do zero.
/// Devolve o esporte configurado, ou `null` se o usuário cancelar.
/// A última configuração fica salva e volta preenchida na próxima vez.
Future<Sport?> mostrarCriarEsporte(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  Map<String, dynamic> salvo = {};
  try {
    final texto = prefs.getString(_chavePersonalizado);
    if (texto != null) salvo = jsonDecode(texto) as Map<String, dynamic>;
  } catch (_) {}

  if (!context.mounted) return null;
  final sport = await showDialog<Sport>(
    context: context,
    builder: (_) => _CriarEsporteDialog(inicial: Sport.fromJson(salvo)),
  );

  if (sport != null) {
    await prefs.setString(_chavePersonalizado, jsonEncode(sport.toConfigJson()));
  }
  return sport;
}

class _CriarEsporteDialog extends StatefulWidget {
  const _CriarEsporteDialog({required this.inicial});
  final Sport inicial;

  @override
  State<_CriarEsporteDialog> createState() => _CriarEsporteDialogState();
}

class _CriarEsporteDialogState extends State<_CriarEsporteDialog> {
  late ModoJogo _modo;
  late bool _faltas;
  late final TextEditingController _nome;
  late final TextEditingController _rotuloPonto;
  late final TextEditingController _rotuloPeriodo;
  late final TextEditingController _periodos;
  late final TextEditingController _minutos;
  late final TextEditingController _setsVencer;
  late final TextEditingController _metaSet;
  late final TextEditingController _metaDecisivo;
  late final TextEditingController _diferenca;

  @override
  void initState() {
    super.initState();
    final s = widget.inicial;
    _modo = s.modo;
    _faltas = s.usaFaltas;
    _nome = TextEditingController(text: s.nome == 'Personalizado' ? '' : s.nome);
    _rotuloPonto = TextEditingController(text: s.rotuloPonto);
    _rotuloPeriodo = TextEditingController(text: s.rotuloPeriodo);
    _periodos = TextEditingController(text: '${s.totalPeriodos}');
    _minutos = TextEditingController(text: '${s.duracaoPeriodoPadrao.inMinutes}');
    _setsVencer = TextEditingController(text: '${s.setsParaVencer}');
    _metaSet = TextEditingController(text: '${s.metaSetPadrao}');
    _metaDecisivo = TextEditingController(text: '${s.metaSetDecisivo}');
    _diferenca = TextEditingController(text: '${s.diferencaMinima}');
  }

  @override
  void dispose() {
    for (final c in [
      _nome, _rotuloPonto, _rotuloPeriodo, _periodos, _minutos,
      _setsVencer, _metaSet, _metaDecisivo, _diferenca,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _texto(TextEditingController c, String rotulo, {String? ajuda}) =>
      TextField(
        controller: c,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(labelText: rotulo, helperText: ajuda),
      );

  Widget _numero(TextEditingController c, String rotulo, {String? ajuda}) =>
      TextField(
        controller: c,
        keyboardType: TextInputType.number,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(labelText: rotulo, helperText: ajuda),
      );

  void _criar() {
    final sport = Sport.fromJson({
      'nome': _nome.text,
      'modo': _modo.name,
      'rotuloPonto': _rotuloPonto.text,
      'usaFaltas': _faltas,
      'rotuloPeriodo': _rotuloPeriodo.text,
      'totalPeriodos': int.tryParse(_periodos.text),
      'minutosPeriodo': int.tryParse(_minutos.text),
      'setsParaVencer': int.tryParse(_setsVencer.text),
      'metaSet': int.tryParse(_metaSet.text),
      'metaSetDecisivo': int.tryParse(_metaDecisivo.text),
      'diferencaMinima': int.tryParse(_diferenca.text),
    });
    Navigator.pop(context, sport);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF161616),
      title: const Text('Esporte personalizado',
          style: TextStyle(color: Colors.white)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _texto(_nome, 'Nome do esporte', ajuda: 'Ex.: Futevôlei, Hóquei, Queimada'),
            const SizedBox(height: 14),
            const Text('Como se joga?',
                style: TextStyle(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final (modo, texto) in [
                  (ModoJogo.tempo, 'Com cronômetro'),
                  (ModoJogo.sets, 'Em sets'),
                  (ModoJogo.simples, 'Só pontos'),
                ])
                  ChoiceChip(
                    label: Text(texto),
                    selected: _modo == modo,
                    onSelected: (_) => setState(() => _modo = modo),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _texto(_rotuloPonto, 'O que se marca?', ajuda: 'pontos, gols, cestas, games...'),
            if (_modo == ModoJogo.tempo) ...[
              _numero(_periodos, 'Quantidade de períodos'),
              _numero(_minutos, 'Minutos por período'),
              _texto(_rotuloPeriodo, 'Nome do período', ajuda: 'Tempo, Quarto, Round...'),
            ],
            if (_modo == ModoJogo.sets) ...[
              _numero(_setsVencer, 'Sets para vencer a partida',
                  ajuda: 'Melhor de 3 = 2, melhor de 5 = 3'),
              _numero(_metaSet, 'Pontos para ganhar um set'),
              _numero(_metaDecisivo, 'Pontos no set decisivo',
                  ajuda: '0 = igual aos outros sets'),
              _numero(_diferenca, 'Diferença mínima para fechar o set',
                  ajuda: '2 = precisa abrir 2 pontos; 1 = sem vantagem'),
            ],
            if (_modo != ModoJogo.simples)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Contar faltas',
                    style: TextStyle(color: Colors.white, fontSize: 14)),
                value: _faltas,
                onChanged: (v) => setState(() => _faltas = v),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        TextButton(onPressed: _criar, child: const Text('Começar jogo')),
      ],
    );
  }
}
