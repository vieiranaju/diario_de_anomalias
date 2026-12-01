import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'diario.dart';
import 'livro.dart';
import 'telas.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const DiarioDeAnomalias());
}

class DiarioDeAnomalias extends StatelessWidget {
  const DiarioDeAnomalias({super.key});

  @override
  Widget build(BuildContext context) {
    final cores = ColorScheme.fromSeed(
      seedColor: vinho,
      primary: vinho,
      onPrimary: const Color(0xffffedc9),
      surface: papel,
      onSurface: tinta,
      error: const Color(0xff902c23),
    );
    final tema = ThemeData(colorScheme: cores, useMaterial3: true);

    return MaterialApp(
      title: 'Diário de Anomalias',
      debugShowCheckedModeBanner: false,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: tema.copyWith(
        textTheme: tema.textTheme.apply(bodyColor: tinta, displayColor: tinta),
        inputDecorationTheme: const InputDecorationTheme(
          border: UnderlineInputBorder(),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ),
      home: const _Entrada(),
    );
  }
}

class _Entrada extends StatefulWidget {
  const _Entrada();

  @override
  State<_Entrada> createState() => _EntradaState();
}

class _EntradaState extends State<_Entrada> {
  final _diario = Diario();
  bool _aberto = false;

  Future<void> _abrir() async {
    if (_aberto) return;
    _aberto = true;
    await Navigator.of(context)
        .push<void>(virarPagina<void>(Identificacao(diario: _diario)));
    _aberto = false;
  }

  @override
  Widget build(BuildContext context) => CapaDoLivro(abrir: _abrir);
}
