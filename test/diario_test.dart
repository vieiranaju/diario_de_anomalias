import 'package:diario_de_anomalias/diario.dart';
import 'package:diario_de_anomalias/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  const canal = MethodChannel('diario/recursos');

  test('restaura a posição escolhida e abre registros antigos', () {
    final dados = <String, dynamic>{
      'titulo': 'Rastro',
      'descricao': 'Pegadas na trilha.',
      'investigador': 'Pines',
      'data': '2026-12-01T14:20:00',
      'foto': '/foto.jpg',
    };
    expect(Ocorrencia.deJson(dados).posicaoDaFoto, PosicaoDaFoto.meio);

    for (final posicao in PosicaoDaFoto.values) {
      dados['posicaoDaFoto'] = posicao.name;
      final registro = Ocorrencia.deJson(dados);
      expect(Ocorrencia.deJson(registro.paraJson()).posicaoDaFoto, posicao);
    }
  });

  testWidgets('nega a câmera, salva com localização e reabre o diário', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final mensageiro = tester.binding.defaultBinaryMessenger;
    mensageiro.setMockMethodCallHandler(canal, (chamada) async {
      if (chamada.method == 'tirarFoto') {
        throw PlatformException(
          code: 'permissao',
          message: 'Sem permissão de câmera. Você pode salvar sem foto.',
        );
      }
      expect(chamada.method, 'buscarLocalizacao');
      return {'latitude': -23.16, 'longitude': -49.97};
    });
    addTearDown(() => mensageiro.setMockMethodCallHandler(canal, null));

    Future<void> tocar(String texto) async {
      final alvo = find.text(texto);
      await tester.ensureVisible(alvo);
      await tester.tap(alvo);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(const DiarioDeAnomalias());
    expect(find.text('Abrir o diário'), findsNothing);
    expect(
      tester.getRect(find.byType(Image)),
      const Rect.fromLTWH(0, 0, 412, 915),
    );
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.text('Property\nof'), findsOneWidget);
    await tocar('Assinar e\ncontinuar');
    expect(find.text('Preencha este campo.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Pines');
    await tocar('Assinar e\ncontinuar');
    await tocar('Nova ocorrência');
    await tester.enterText(find.byType(TextFormField).at(0), 'Rastro na mata');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Pegadas na trilha.',
    );
    await tocar('Tirar foto');
    expect(find.textContaining('Sem permissão de câmera'), findsOneWidget);
    await tocar('Marcar localização');
    expect(find.text('-23.16000, -49.97000'), findsOneWidget);
    await tocar('Salvar ocorrência');
    expect(find.text('Rastro na mata'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const DiarioDeAnomalias());
    await tester.tapAt(const Offset(400, 900));
    await tester.pumpAndSettle();
    expect(find.text('Pines'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Virar página agora'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tocar('Rastro na mata');
    expect(find.text('Pegadas na trilha.'), findsOneWidget);
    expect(find.text('-23.16000, -49.97000'), findsOneWidget);
  });
}
