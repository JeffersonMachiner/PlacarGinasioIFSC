import 'package:flutter/material.dart';
import '../services/placar_sync_service.dart';

/// Diálogo para configurar o servidor do placar web.
///
/// Se [gerarRetrato] for informado, aparece o botão "Testar", que envia o
/// estado ATUAL da partida ao servidor com os dados digitados (sem precisar
/// salvar antes). É uma função, e não um mapa pronto, para o cronômetro não
/// ficar desatualizado enquanto o diálogo está aberto.
Future<void> mostrarConfigServidor(
  BuildContext context, {
  Map<String, dynamic> Function()? gerarRetrato,
}) {
  return showDialog(
    context: context,
    builder: (_) => _ConfigServidorDialog(gerarRetrato: gerarRetrato),
  );
}

class _ConfigServidorDialog extends StatefulWidget {
  const _ConfigServidorDialog({this.gerarRetrato});
  final Map<String, dynamic> Function()? gerarRetrato;

  @override
  State<_ConfigServidorDialog> createState() => _ConfigServidorDialogState();
}

class _ConfigServidorDialogState extends State<_ConfigServidorDialog> {
  final _servico = PlacarSyncService.instance;

  late final TextEditingController _url;
  late final TextEditingController _token;
  late bool _ativo;

  bool _testando = false;
  String? _resultado;
  bool _resultadoOk = false;

  @override
  void initState() {
    super.initState();
    _url = TextEditingController(text: _servico.url);
    _token = TextEditingController(text: _servico.token);
    _ativo = _servico.ativo;
  }

  @override
  void dispose() {
    _url.dispose();
    _token.dispose();
    super.dispose();
  }

  Future<void> _testar() async {
    setState(() {
      _testando = true;
      _resultado = null;
    });

    final erro = await _servico.testar(
      urlTeste: _url.text,
      tokenTeste: _token.text,
      retrato: widget.gerarRetrato!(),
    );

    if (!mounted) return;
    setState(() {
      _testando = false;
      _resultadoOk = erro == null;
      _resultado = erro ?? 'Conexão OK! O servidor recebeu o placar.';
    });
  }

  Future<void> _salvar() async {
    if (_ativo && !PlacarSyncService.urlValida(_url.text)) {
      setState(() {
        _resultadoOk = false;
        _resultado = 'Informe uma URL válida (http:// ou https://) para ativar.';
      });
      return;
    }

    await _servico.salvarConfig(
      novaUrl: _url.text,
      novoToken: _token.text,
      novoAtivo: _ativo,
    );
    if (!mounted) return;
    Navigator.pop(context);

    // Já manda o estado atual para o placar web mostrar a partida.
    if (_ativo && widget.gerarRetrato != null) {
      _servico.enviar(widget.gerarRetrato!());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF161616),
      title: const Text('Placar web', style: TextStyle(color: Colors.white)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Enviar placar ao servidor',
                  style: TextStyle(color: Colors.white, fontSize: 14)),
              value: _ativo,
              onChanged: (v) => setState(() => _ativo = v),
            ),
            TextField(
              controller: _url,
              keyboardType: TextInputType.url,
              autocorrect: false,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'URL do servidor',
                hintText: 'http://192.168.0.10:3000/api/placar',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _token,
              obscureText: true,
              autocorrect: false,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Token (opcional)',
                helperText: 'Enviado como Authorization: Bearer',
              ),
            ),
            if (_resultado != null) ...[
              const SizedBox(height: 14),
              Text(
                _resultado!,
                style: TextStyle(
                  color: _resultadoOk ? Colors.greenAccent : Colors.redAccent,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (widget.gerarRetrato != null)
          TextButton(
            onPressed: _testando ? null : _testar,
            child: _testando
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Testar'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        TextButton(onPressed: _salvar, child: const Text('Salvar')),
      ],
    );
  }
}
