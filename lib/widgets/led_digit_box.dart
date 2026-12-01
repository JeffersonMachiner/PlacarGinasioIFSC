import 'package:flutter/material.dart';

/// Paleta do painel físico.
const corLedAmbar = Color(0xFFFFB000); // cronômetro
const corLedVermelho = Color(0xFFFF1E10); // pontos, sets/faltas, período
const corLed = corLedAmbar; // compatibilidade com código antigo
const corChapa = Color(0xFF111111); // chapa preta do painel
const corVidro = Color(0xFF080808); // fundo das caixas de LED

/// Desenha dígitos de 7 segmentos formados por pontos (matriz de LEDs),
/// imitando os displays do placar de ginásio.
class _DotDigitPainter extends CustomPainter {
  _DotDigitPainter({
    required this.texto,
    required this.cor,
    required this.alturaDigito,
  });

  final String texto;
  final Color cor;
  final double alturaDigito;

  /// Segmentos acesos de cada caractere, na ordem a, b, c, d, e, f, g.
  static const Map<String, List<bool>> _mapa = {
    '0': [true, true, true, true, true, true, false],
    '1': [false, true, true, false, false, false, false],
    '2': [true, true, false, true, true, false, true],
    '3': [true, true, true, true, false, false, true],
    '4': [false, true, true, false, false, true, true],
    '5': [true, false, true, true, false, true, true],
    '6': [true, false, true, true, true, true, true],
    '7': [true, true, true, false, false, false, false],
    '8': [true, true, true, true, true, true, true],
    '9': [true, true, true, true, false, true, true],
    '-': [false, false, false, false, false, false, true],
    ' ': [false, false, false, false, false, false, false],
  };

  double get _larguraDigito => alturaDigito * 0.62;
  double get _larguraColuna => alturaDigito * 0.22;
  double get _espaco => alturaDigito * 0.14;
  double get _raio => alturaDigito * 0.035;

  /// Largura total ocupada pelo texto informado.
  static double larguraDe(String texto, double alturaDigito) {
    double largura = 0;
    for (var i = 0; i < texto.length; i++) {
      largura += texto[i] == ':' ? alturaDigito * 0.22 : alturaDigito * 0.62;
      if (i != texto.length - 1) largura += alturaDigito * 0.14;
    }
    return largura;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final aceso = Paint()..color = cor;
    final apagado = Paint()..color = cor.withOpacity(0.10);
    final brilho = Paint()
      ..color = cor.withOpacity(0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

    double dx = 0;

    for (final caractere in texto.split('')) {
      if (caractere == ':') {
        final cx = dx + _larguraColuna / 2;
        for (final cy in [alturaDigito * 0.32, alturaDigito * 0.68]) {
          canvas.drawCircle(Offset(cx, cy), _raio * 1.7, brilho);
          canvas.drawCircle(Offset(cx, cy), _raio * 1.15, aceso);
        }
        dx += _larguraColuna + _espaco;
        continue;
      }

      final segmentos = _mapa[caractere] ?? _mapa[' ']!;
      _desenharDigito(canvas, dx, segmentos, aceso, apagado, brilho);
      dx += _larguraDigito + _espaco;
    }
  }

  void _desenharDigito(
    Canvas canvas,
    double dx,
    List<bool> segmentos,
    Paint aceso,
    Paint apagado,
    Paint brilho,
  ) {
    final margem = _raio * 1.8;
    final esquerda = dx + margem;
    final direita = dx + _larguraDigito - margem;
    final topo = margem;
    final meio = alturaDigito / 2;
    final base = alturaDigito - margem;

    final linhas = <List<Offset>>[
      _pontosHorizontais(esquerda, direita, topo), // a
      _pontosVerticais(direita, topo, meio), // b
      _pontosVerticais(direita, meio, base), // c
      _pontosHorizontais(esquerda, direita, base), // d
      _pontosVerticais(esquerda, meio, base), // e
      _pontosVerticais(esquerda, topo, meio), // f
      _pontosHorizontais(esquerda, direita, meio), // g
    ];

    for (var i = 0; i < linhas.length; i++) {
      for (final ponto in linhas[i]) {
        if (segmentos[i]) {
          canvas.drawCircle(ponto, _raio * 1.8, brilho);
          canvas.drawCircle(ponto, _raio, aceso);
        } else {
          canvas.drawCircle(ponto, _raio * 0.85, apagado);
        }
      }
    }
  }

  List<Offset> _pontosHorizontais(double x0, double x1, double y) {
    const total = 4;
    return List.generate(
      total,
      (i) => Offset(x0 + (x1 - x0) * (i / (total - 1)), y),
    );
  }

  List<Offset> _pontosVerticais(double x, double y0, double y1) {
    const total = 4;
    return List.generate(
      total,
      (i) => Offset(x, y0 + (y1 - y0) * (i / (total - 1))),
    );
  }

  @override
  bool shouldRepaint(_DotDigitPainter old) =>
      old.texto != texto || old.cor != cor || old.alturaDigito != alturaDigito;
}

/// Caixa de LED do painel: moldura metálica, vidro escuro e dígitos matriciais.
class LedDisplay extends StatelessWidget {
  const LedDisplay({
    super.key,
    required this.valor,
    this.cor = corLedVermelho,
    this.alturaDigito = 60,
    this.paddingHorizontal = 14,
    this.paddingVertical = 12,
  });

  final String valor;
  final Color cor;
  final double alturaDigito;
  final double paddingHorizontal;
  final double paddingVertical;

  @override
  Widget build(BuildContext context) {
    final largura = _DotDigitPainter.larguraDe(valor, alturaDigito);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: paddingHorizontal,
        vertical: paddingVertical,
      ),
      decoration: BoxDecoration(
        color: corVidro,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFF3A3A3A), width: 2),
        boxShadow: [
          BoxShadow(
            color: cor.withOpacity(0.18),
            blurRadius: 26,
            spreadRadius: 1,
          ),
          const BoxShadow(
            color: Colors.black87,
            blurRadius: 6,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: CustomPaint(
        size: Size(largura, alturaDigito),
        painter: _DotDigitPainter(
          texto: valor,
          cor: cor,
          alturaDigito: alturaDigito,
        ),
      ),
    );
  }
}

/// Rótulo branco serigrafado na chapa (PONTOS, PERÍODO, SETS/FALTAS...).
class LedLabel extends StatelessWidget {
  const LedLabel({super.key, required this.texto, this.fontSize = 26});

  final String texto;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Text(
      texto,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w900,
        fontSize: fontSize,
        height: 1.05,
        letterSpacing: 1.5,
      ),
    );
  }
}

/// Parafuso decorativo dos cantos da chapa.
class Parafuso extends StatelessWidget {
  const Parafuso({super.key, this.tamanho = 12});
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamanho,
      height: tamanho,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF2B2B2B),
        border: Border.all(color: const Color(0xFF4A4A4A), width: 1),
      ),
    );
  }
}

/// Mantido para compatibilidade com o código anterior.
class LedDigitBox extends StatelessWidget {
  const LedDigitBox({
    super.key,
    required this.valor,
    this.fontSize = 48,
    this.corDigito = corLedVermelho,
  });

  final String valor;
  final double fontSize;
  final Color corDigito;

  @override
  Widget build(BuildContext context) =>
      LedDisplay(valor: valor, cor: corDigito, alturaDigito: fontSize);
}
