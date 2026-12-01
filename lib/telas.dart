import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'diario.dart';
import 'livro.dart';

const margens = EdgeInsets.fromLTRB(28, 22, 26, 32);

class Identificacao extends StatefulWidget {
  const Identificacao({super.key, required this.diario});

  final Diario diario;

  @override
  State<Identificacao> createState() => _IdentificacaoState();
}

class _IdentificacaoState extends State<Identificacao> {
  static const _tempoDaAbertura = Duration(milliseconds: 5500);

  final _formulario = GlobalKey<FormState>();
  final _nome = TextEditingController();
  Timer? _abertura;
  String? _nomeSalvo;
  bool _carregando = true;
  bool _entrando = false;
  bool _avancou = false;

  @override
  void initState() {
    super.initState();
    _lerNome();
  }

  Future<void> _lerNome() async {
    try {
      final nome = await widget.diario.lerInvestigador();
      if (mounted && nome != null && nome.isNotEmpty) {
        _nomeSalvo = nome;
        _abertura = Timer(_tempoDaAbertura, () => _abrirIndice(nome));
      }
    } catch (_) {
      if (mounted) aviso(context, 'Não foi possível carregar o último nome.');
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  Future<void> _entrar() async {
    if (_entrando || !_formulario.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _entrando = true);
    final nome = _nome.text.trim();
    try {
      await widget.diario.salvarInvestigador(nome);
      _abrirIndice(nome);
    } catch (_) {
      if (mounted) {
        aviso(context, 'Não foi possível gravar o nome. Tente de novo.');
      }
    } finally {
      if (mounted) setState(() => _entrando = false);
    }
  }

  void _abrirIndice(String nome) {
    if (!mounted || _avancou || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _avancou = true;
    _abertura?.cancel();
    Navigator.of(context).pushReplacement(
      virarPagina<void>(IndiceDoDiario(diario: widget.diario, nome: nome)),
    );
  }

  @override
  void dispose() {
    _abertura?.cancel();
    _nome.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PaginaDoLivro(
    titulo: 'Vol. 3',
    child: _carregando
        ? const Center(child: CircularProgressIndicator())
        : Form(
            key: _formulario,
            child: ListView(
              padding: margens,
              children: [
                const SizedBox(height: 34),
                const EtiquetaDePropriedade(),
                const SizedBox(height: 38),
                if (_nomeSalvo case final nome?) ...[
                  Text(
                    nome,
                    textAlign: TextAlign.center,
                    style: estiloEscrito.copyWith(fontSize: 31),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: AcaoManuscrita(
                      'Virar página agora',
                      onPressed: () => _abrirIndice(nome),
                    ),
                  ),
                ] else ...[
                  TextFormField(
                    controller: _nome,
                    enabled: !_entrando,
                    maxLength: 60,
                    style: estiloEscrito.copyWith(fontSize: 25),
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _entrar(),
                    decoration: const InputDecoration(
                      labelText: 'Nome do investigador',
                      prefixIcon: Icon(Icons.edit_outlined),
                      filled: false,
                      border: UnderlineInputBorder(),
                      counterText: '',
                    ),
                    validator: obrigatorio,
                  ),
                  const SizedBox(height: 18),
                  Align(
                    alignment: Alignment.centerRight,
                    child: AcaoManuscrita(
                      _entrando ? 'Abrindo…' : 'Assinar e\ncontinuar',
                      onPressed: _entrando ? null : _entrar,
                    ),
                  ),
                ],
              ],
            ),
          ),
  );
}

class IndiceDoDiario extends StatefulWidget {
  const IndiceDoDiario({super.key, required this.diario, required this.nome});

  final Diario diario;
  final String nome;

  @override
  State<IndiceDoDiario> createState() => _IndiceDoDiarioState();
}

class _IndiceDoDiarioState extends State<IndiceDoDiario> {
  late Future<List<Ocorrencia>> _carregamento;

  @override
  void initState() {
    super.initState();
    _carregamento = widget.diario.lerOcorrencias();
  }

  void _recarregar() {
    final carregamento = widget.diario.lerOcorrencias();
    setState(() {
      _carregamento = carregamento;
    });
  }

  Future<void> _novoRegistro(List<Ocorrencia> registros) async {
    final salvou = await Navigator.of(context).push<bool>(
      virarPagina<bool>(
        Registro(
          nome: widget.nome,
          salvar: (item) =>
              widget.diario.salvarOcorrencias([item, ...registros]),
        ),
      ),
    );
    if (salvou == true && mounted) {
      _recarregar();
      aviso(context, 'Ocorrência registrada.');
    }
  }

  @override
  Widget build(BuildContext context) => PaginaDoLivro(
    titulo: 'Diário 3 · Gravity Falls',
    child: FutureBuilder<List<Ocorrencia>>(
      future: _carregamento,
      builder: (context, estado) {
        if (estado.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (estado.hasError) {
          return ListView(
            padding: margens,
            children: [
              const Text('Não foi possível carregar o diário.'),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: _recarregar,
                child: const Text('Tentar novamente'),
              ),
            ],
          );
        }

        final registros = estado.data!;
        return ListView(
          padding: margens,
          children: [
            const Text('Diário de Anomalias', style: estiloEscrito),
            const SizedBox(height: 9),
            Text('Investigador: ${widget.nome}', style: estiloFicha),
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerLeft,
              child: AcaoManuscrita(
                'Nova ocorrência',
                onPressed: () => _novoRegistro(registros),
              ),
            ),
            const SizedBox(height: 32),
            const Text('Registros de campo', style: estiloNota),
            const SizedBox(height: 10),
            if (registros.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text('Nenhuma ocorrência registrada.'),
              ),
            for (final item in registros)
              DecoratedBox(
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: Color(0xffb9aa96))),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                  leading: Icon(
                    item.foto == null
                        ? Icons.sticky_note_2_outlined
                        : Icons.photo_camera_outlined,
                    color: vinho,
                  ),
                  title: Text(item.titulo, style: estiloNota),
                  subtitle: Text(
                    dataDoRegistro(context, item.data),
                    style: estiloFicha,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push<void>(
                    virarPagina<void>(DetalheDaOcorrencia(item: item)),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class Registro extends StatefulWidget {
  const Registro({super.key, required this.nome, required this.salvar});

  final String nome;
  final Future<void> Function(Ocorrencia) salvar;

  @override
  State<Registro> createState() => _RegistroState();
}

class _RegistroState extends State<Registro> {
  final _formulario = GlobalKey<FormState>();
  final _titulo = TextEditingController();
  final _descricao = TextEditingController();
  final _recursos = RecursosDoCelular();
  String? _foto;
  PosicaoDaFoto _posicaoDaFoto = PosicaoDaFoto.meio;
  Localizacao? _local;
  String? _mensagemFoto;
  String? _mensagemLocal;
  bool _capturando = false;
  bool _localizando = false;
  bool _salvando = false;

  bool get ocupado => _capturando || _localizando || _salvando;

  Widget _fotoEm(PosicaoDaFoto posicao) =>
      _foto != null && _posicaoDaFoto == posicao
      ? FotoDeCampo(caminho: _foto!)
      : const SizedBox.shrink();

  Future<void> _tirarFoto() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _capturando = true;
      _mensagemFoto = null;
    });
    try {
      final foto = await _recursos.tirarFoto();
      if (!mounted || foto == null) return;
      _apagarTemporaria(_foto);
      setState(() => _foto = foto);
    } on PlatformException catch (erro) {
      if (mounted) setState(() => _mensagemFoto = erro.message);
    } finally {
      if (mounted) setState(() => _capturando = false);
    }
  }

  Future<void> _marcarLocal() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _localizando = true;
      _mensagemLocal = null;
    });
    try {
      final local = await _recursos.buscarLocalizacao();
      if (mounted) setState(() => _local = local);
    } on PlatformException catch (erro) {
      if (mounted) setState(() => _mensagemLocal = erro.message);
    } finally {
      if (mounted) setState(() => _localizando = false);
    }
  }

  Future<void> _salvar() async {
    if (ocupado || !_formulario.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _salvando = true);
    try {
      final foto = _foto == null ? null : await _recursos.guardarFoto(_foto!);
      await widget.salvar(
        Ocorrencia(
          titulo: _titulo.text.trim(),
          descricao: _descricao.text.trim(),
          investigador: widget.nome,
          data: DateTime.now(),
          foto: foto,
          posicaoDaFoto: _posicaoDaFoto,
          local: _local,
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) aviso(context, 'Não foi possível salvar. Tente novamente.');
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  void _apagarTemporaria(String? caminho) {
    if (caminho == null) return;
    try {
      File(caminho).deleteSync();
    } on FileSystemException {
      // O Android pode limpar o cache entre usos.
    }
  }

  @override
  void dispose() {
    _apagarTemporaria(_foto);
    _titulo.dispose();
    _descricao.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !ocupado,
    child: PaginaDoLivro(
      titulo: 'Registro de campo',
      child: Form(
        key: _formulario,
        child: ListView(
          padding: margens,
          children: [
            if (_foto != null) ...[
              DropdownButtonFormField<PosicaoDaFoto>(
                initialValue: _posicaoDaFoto,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Posição da foto'),
                onChanged: ocupado
                    ? null
                    : (posicao) {
                        if (posicao != null) {
                          setState(() => _posicaoDaFoto = posicao);
                        }
                      },
                items: [
                  for (final posicao in PosicaoDaFoto.values)
                    DropdownMenuItem(
                      value: posicao,
                      child: Text(posicao.rotulo),
                    ),
                ],
              ),
              const SizedBox(height: 14),
            ],
            _fotoEm(PosicaoDaFoto.topo),
            const Text('Nova ocorrência', style: estiloEscrito),
            const SizedBox(height: 6),
            Text('Anotação de ${widget.nome}', style: estiloFicha),
            const SizedBox(height: 22),
            TextFormField(
              controller: _titulo,
              enabled: !_salvando,
              maxLength: 80,
              style: estiloEscrito.copyWith(fontSize: 25),
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Título',
                counterText: '',
              ),
              validator: obrigatorio,
            ),
            _fotoEm(PosicaoDaFoto.meio),
            const SizedBox(height: 15),
            TextFormField(
              controller: _descricao,
              enabled: !_salvando,
              maxLength: 600,
              minLines: 3,
              maxLines: 5,
              style: estiloNota,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'O que você viu?'),
              validator: obrigatorio,
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: ocupado ? null : _tirarFoto,
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(
                _capturando
                    ? 'Abrindo câmera…'
                    : (_foto == null ? 'Tirar foto' : 'Trocar foto'),
              ),
            ),
            if (_mensagemFoto != null) _erroDoRecurso(_mensagemFoto!),
            const SizedBox(height: 7),
            TextButton.icon(
              onPressed: ocupado ? null : _marcarLocal,
              icon: const Icon(Icons.location_on_outlined),
              label: Text(
                _localizando ? 'Buscando localização…' : 'Marcar localização',
              ),
            ),
            if (_localizando || _salvando)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: LinearProgressIndicator(),
              ),
            if (_local != null) Text(_local!.coordenadas, style: estiloFicha),
            if (_mensagemLocal != null) _erroDoRecurso(_mensagemLocal!),
            _fotoEm(PosicaoDaFoto.fim),
            const SizedBox(height: 18),
            Align(
              alignment: Alignment.centerRight,
              child: AcaoManuscrita(
                _salvando ? 'Salvando…' : 'Salvar ocorrência',
                onPressed: ocupado ? null : _salvar,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _erroDoRecurso(String mensagem) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(mensagem, style: const TextStyle(color: vinho)),
      if (mensagem.contains('permissão'))
        TextButton(
          onPressed: () async {
            try {
              await _recursos.abrirConfiguracoes();
            } on PlatformException {
              if (mounted) {
                aviso(context, 'Abra os ajustes pelo menu do Android.');
              }
            }
          },
          child: const Text('Abrir ajustes do app'),
        ),
    ],
  );
}

class DetalheDaOcorrencia extends StatelessWidget {
  const DetalheDaOcorrencia({super.key, required this.item});

  final Ocorrencia item;

  Widget _fotoEm(PosicaoDaFoto posicao) =>
      item.foto != null && item.posicaoDaFoto == posicao
      ? FotoDeCampo(caminho: item.foto!)
      : const SizedBox.shrink();

  @override
  Widget build(BuildContext context) => PaginaDoLivro(
    titulo: 'Detalhes da ocorrência',
    child: ListView(
      padding: margens,
      children: [
        _fotoEm(PosicaoDaFoto.topo),
        Text(item.titulo, style: estiloEscrito),
        const SizedBox(height: 10),
        Text(dataDoRegistro(context, item.data), style: estiloFicha),
        const SizedBox(height: 24),
        _fotoEm(PosicaoDaFoto.meio),
        Text(item.descricao, style: estiloNota),
        const SizedBox(height: 20),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            item.investigador,
            textAlign: TextAlign.right,
            style: estiloEscrito.copyWith(fontSize: 22),
          ),
        ),
        const SizedBox(height: 28),
        const Text('Localização', style: estiloFicha),
        const SizedBox(height: 5),
        Text(
          item.local?.coordenadas ?? 'Sem coordenadas registradas.',
          style: estiloFicha,
        ),
        _fotoEm(PosicaoDaFoto.fim),
      ],
    ),
  );
}

String? obrigatorio(String? valor) =>
    (valor ?? '').trim().isEmpty ? 'Preencha este campo.' : null;

String dataDoRegistro(BuildContext context, DateTime data) {
  final formatos = MaterialLocalizations.of(context);
  final hora = TimeOfDay.fromDateTime(data);
  return '${formatos.formatShortDate(data)} · ${formatos.formatTimeOfDay(hora)}';
}

void aviso(BuildContext context, String texto) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
