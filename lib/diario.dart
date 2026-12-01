import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PosicaoDaFoto {
  topo('Antes do título'),
  meio('Antes das anotações'),
  fim('No fim da página');

  const PosicaoDaFoto(this.rotulo);
  final String rotulo;

  static PosicaoDaFoto deJson(Object? valor) =>
      values.firstWhere((posicao) => posicao.name == valor, orElse: () => meio);
}

class Ocorrencia {
  const Ocorrencia({
    required this.titulo,
    required this.descricao,
    required this.investigador,
    required this.data,
    this.foto,
    this.local,
    this.posicaoDaFoto = PosicaoDaFoto.meio,
  });

  final String titulo;
  final String descricao;
  final String investigador;
  final DateTime data;
  final String? foto;
  final Localizacao? local;
  final PosicaoDaFoto posicaoDaFoto;

  factory Ocorrencia.deJson(Map<String, dynamic> json) => Ocorrencia(
    titulo: json['titulo'] as String,
    descricao: json['descricao'] as String,
    investigador: json['investigador'] as String,
    data: DateTime.parse(json['data'] as String),
    foto: json['foto'] as String?,
    posicaoDaFoto: PosicaoDaFoto.deJson(json['posicaoDaFoto']),
    local: json['local'] == null
        ? null
        : Localizacao.deJson(json['local'] as Map<String, dynamic>),
  );

  Map<String, Object?> paraJson() => {
    'titulo': titulo,
    'descricao': descricao,
    'investigador': investigador,
    'data': data.toIso8601String(),
    'foto': foto,
    'posicaoDaFoto': posicaoDaFoto.name,
    'local': local?.paraJson(),
  };
}

class Localizacao {
  const Localizacao(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  factory Localizacao.deJson(Map<String, dynamic> json) => Localizacao(
    (json['latitude'] as num).toDouble(),
    (json['longitude'] as num).toDouble(),
  );

  Map<String, double> paraJson() => {
    'latitude': latitude,
    'longitude': longitude,
  };

  String get coordenadas =>
      '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
}

class Diario {
  final _preferencias = SharedPreferencesAsync();

  Future<String?> lerInvestigador() => _preferencias.getString('investigador');

  Future<void> salvarInvestigador(String nome) =>
      _preferencias.setString('investigador', nome);

  Future<List<Ocorrencia>> lerOcorrencias() async {
    final dados = await _preferencias.getStringList('ocorrencias') ?? [];
    return dados
        .map(
          (item) => Ocorrencia.deJson(jsonDecode(item) as Map<String, dynamic>),
        )
        .toList();
  }

  Future<void> salvarOcorrencias(List<Ocorrencia> ocorrencias) =>
      _preferencias.setStringList(
        'ocorrencias',
        ocorrencias.map((item) => jsonEncode(item.paraJson())).toList(),
      );
}

class RecursosDoCelular {
  static const _canal = MethodChannel('diario/recursos');

  Future<String?> tirarFoto() => _canal.invokeMethod<String>('tirarFoto');

  Future<String?> guardarFoto(String caminho) =>
      _canal.invokeMethod<String>('guardarFoto', caminho);

  Future<Localizacao> buscarLocalizacao() async {
    final local = await _canal.invokeMapMethod<String, double>(
      'buscarLocalizacao',
    );
    return Localizacao.deJson(local!);
  }

  Future<void> abrirConfiguracoes() =>
      _canal.invokeMethod<void>('configuracoes');
}
