import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const tinta = Color(0xff252139);
const vinho = Color(0xff6e2623);
const papel = Color(0xfff0e8d6);

const estiloEscrito = TextStyle(
  fontFamily: 'cursive',
  fontSize: 34,
  fontWeight: FontWeight.w700,
  height: 1.12,
  color: tinta,
);

const estiloNota = TextStyle(
  fontFamily: 'serif',
  fontSize: 17,
  height: 1.45,
  color: tinta,
);

const estiloFicha = TextStyle(
  fontFamily: 'monospace',
  fontSize: 12,
  height: 1.5,
  color: Color(0xff584c43),
);

class AcaoManuscrita extends StatelessWidget {
  const AcaoManuscrita(this.texto, {super.key, required this.onPressed});

  final String texto;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      foregroundColor: vinho,
      padding: const EdgeInsets.fromLTRB(15, 6, 15, 10),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.rotate(
          angle: -.055,
          child: Text(
            texto,
            textAlign: TextAlign.center,
            style: estiloEscrito.copyWith(
              fontSize: 23,
              color: onPressed == null ? const Color(0xff826e65) : vinho,
            ),
          ),
        ),
        const SizedBox(
          width: 105,
          height: 9,
          child: CustomPaint(painter: _RiscoDeTinta()),
        ),
      ],
    ),
  );
}

class _RiscoDeTinta extends CustomPainter {
  const _RiscoDeTinta();

  @override
  void paint(Canvas canvas, Size size) {
    final tinta = Paint()
      ..color = vinho
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(1, 7)
        ..quadraticBezierTo(size.width * .55, 1, size.width - 2, 3)
        ..moveTo(size.width * .2, 8)
        ..quadraticBezierTo(size.width * .64, 4, size.width - 7, 5),
      tinta,
    );
  }

  @override
  bool shouldRepaint(_RiscoDeTinta oldDelegate) => false;
}

Route<T> virarPagina<T>(Widget pagina) => PageRouteBuilder<T>(
  transitionDuration: const Duration(milliseconds: 520),
  reverseTransitionDuration: const Duration(milliseconds: 420),
  pageBuilder: (context, _, _) => pagina,
  transitionsBuilder: (context, animacao, _, child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;

    return AnimatedBuilder(
      animation: animacao,
      child: child,
      builder: (context, child) {
        final progresso = Curves.easeInOutCubic.transform(animacao.value);
        // A borda esquerda é a lombada da página.
        final matriz = Matrix4.identity()
          ..setEntry(3, 2, 0.0012)
          ..rotateY((1 - progresso) * -math.pi / 2);

        return Transform(
          alignment: Alignment.centerLeft,
          transform: matriz,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.black.withValues(alpha: (1 - progresso) * 0.42),
                  Colors.transparent,
                ],
              ),
            ),
            child: child,
          ),
        );
      },
    );
  },
);

class CapaDoLivro extends StatelessWidget {
  const CapaDoLivro({super.key, required this.abrir});

  final VoidCallback abrir;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
    ),
    child: Scaffold(
      backgroundColor: const Color(0xff35110d),
      body: Semantics(
        label: 'Abrir o diário',
        button: true,
        child: InkWell(
          onTap: abrir,
          child: SizedBox.expand(
            child: Image.asset(
              'lib/assets/capa.png',
              fit: BoxFit.fill,
              excludeFromSemantics: true,
            ),
          ),
        ),
      ),
    ),
  );
}

class PaginaDoLivro extends StatelessWidget {
  const PaginaDoLivro({super.key, required this.titulo, required this.child});

  final String titulo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: papel,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'lib/assets/pergaminho.jpg',
              fit: BoxFit.fill,
              color: const Color(0xfff4f1e6).withValues(alpha: .53),
              colorBlendMode: BlendMode.srcOver,
              excludeFromSemantics: true,
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 530),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(54, 8, 14, 0),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                titulo,
                                style: const TextStyle(
                                  fontFamily: 'serif',
                                  fontWeight: FontWeight.bold,
                                  fontSize: 17,
                                  color: vinho,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Página anterior',
                              onPressed: () => Navigator.maybePop(context),
                              icon: const Icon(Icons.arrow_back_rounded),
                            ),
                          ],
                        ),
                      ),
                      Expanded(child: child),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EtiquetaDePropriedade extends StatelessWidget {
  const EtiquetaDePropriedade({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 390),
        child: Transform.rotate(
          angle: -0.075,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ClipPath(
                clipper: const _PapelRasgado(),
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xfffaf2de), Color(0xffe8dbc0)],
                    ),
                  ),
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(15, 16, 15, 31),
                    padding: const EdgeInsets.fromLTRB(8, 24, 8, 22),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: Color(0xffae785d)),
                        left: BorderSide(color: Color(0xffae785d)),
                        right: BorderSide(color: Color(0xffae785d)),
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Property\nof',
                        textAlign: TextAlign.center,
                        style: estiloEscrito.copyWith(
                          fontSize: 61,
                          color: vinho,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const Positioned(left: -12, top: 8, child: _Fita(angle: -0.55)),
              const Positioned(right: -10, top: 7, child: _Fita(angle: 0.65)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Fita extends StatelessWidget {
  const _Fita({required this.angle});

  final double angle;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: angle,
    child: const SizedBox(
      width: 64,
      height: 19,
      child: ColoredBox(color: Color(0x665d503b)),
    ),
  );
}

class _PapelRasgado extends CustomClipper<Path> {
  const _PapelRasgado();

  @override
  Path getClip(Size size) {
    final largura = size.width;
    final altura = size.height;
    return Path()
      ..lineTo(largura, 0)
      ..lineTo(largura, altura - 24)
      ..lineTo(largura * .88, altura - 19)
      ..lineTo(largura * .81, altura - 27)
      ..lineTo(largura * .69, altura - 12)
      ..lineTo(largura * .61, altura - 17)
      ..lineTo(largura * .52, altura - 6)
      ..lineTo(largura * .41, altura - 12)
      ..lineTo(largura * .33, altura)
      ..lineTo(largura * .23, altura - 7)
      ..lineTo(largura * .12, altura - 2)
      ..lineTo(0, altura - 9)
      ..close();
  }

  @override
  bool shouldReclip(_PapelRasgado oldClipper) => false;
}

class FotoDeCampo extends StatelessWidget {
  const FotoDeCampo({super.key, required this.caminho});

  final String caminho;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 330),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Transform.rotate(
            angle: -.035,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                _MolduraDaFoto(caminho: caminho),
                const Positioned(top: -6, child: _Fita(angle: .13)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MolduraDaFoto extends StatelessWidget {
  const _MolduraDaFoto({required this.caminho});

  final String caminho;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(7, 7, 7, 16),
      decoration: BoxDecoration(
        color: const Color(0xfffaf4e6),
        boxShadow: const [
          BoxShadow(
            color: Color(0x383d2617),
            blurRadius: 5,
            offset: Offset(1, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 240),
          child: Image.file(
            File(caminho),
            width: double.infinity,
            fit: BoxFit.contain,
            cacheWidth: 1000,
            semanticLabel: 'Foto da ocorrência',
            errorBuilder: (context, error, stackTrace) =>
                const Center(child: Text('Foto indisponível.')),
          ),
        ),
      ),
    );
  }
}
