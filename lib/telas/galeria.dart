import 'package:flutter/material.dart';
import 'package:save_point/autenticador.dart';
import 'package:save_point/componentes/cartao_captura.dart';
import 'package:save_point/gerenciador_estado.dart';
import 'package:save_point/util/tipo_captura.dart';
import 'package:toast/toast.dart';
import 'package:save_point/servico_api.dart';

class Galeria extends StatefulWidget {
  const Galeria({super.key});

  @override
  State<StatefulWidget> createState() => _GaleriaState();
}

class _GaleriaState extends State<Galeria> {
  List<dynamic> _todasCapturas = [];
  List<dynamic> _capturas = [];
  bool _carregandoCapturas = false;
  bool _atualizandoPorPull = false;
  bool _falhaAoCarregarCapturas = false;
  String _filtro = "";
  String _tipoSelecionado = TipoCaptura.todos;

  final TextEditingController _controladorFiltro = TextEditingController();
  final ScrollController _controladorLista = ScrollController();
  int _proximaPagina = 0;
  bool _carregandoMais = false;
  bool _possuiMais = true;
  static const int _tamanhoPagina = 2;

  @override
  void initState() {
    super.initState();
    ToastContext().init(context);
    _carregarCapturas();
    _controladorLista.addListener(_ouvirFimDaLista);
  }

  @override
  void dispose() {
    _controladorFiltro.dispose();
    _controladorLista.dispose();
    super.dispose();
  }

  Future<List<dynamic>> _acessarCapturas({bool reiniciar = false}) async {
    if (reiniciar) {
      _proximaPagina = 0;
      _possuiMais = true;
    }
    final dados = await ServicoApi.capturas(
      offset: reiniciar ? 0 : _proximaPagina,
      limit: _tamanhoPagina,
      tipo: _tipoSelecionado,
      filtro: _filtro,
    );
    final capturas = dados['capturas'] as List<dynamic>;
    _possuiMais = dados['has_more'] as bool;
    _proximaPagina += capturas.length;
    return capturas;
  }

  void _ouvirFimDaLista() {
    if (_controladorLista.position.pixels >=
            _controladorLista.position.maxScrollExtent - 200 &&
        !_carregandoMais &&
        _possuiMais &&
        !_carregandoCapturas) {
      _carregarMaisCapturas();
    }
  }

  void _carregarSeViewportNaoPreenchida() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !_controladorLista.hasClients ||
          _carregandoCapturas ||
          _carregandoMais ||
          !_possuiMais) {
        return;
      }

      if (_controladorLista.position.extentAfter <= 200) {
        _carregarMaisCapturas();
      }
    });
  }

  bool _correspondeFiltro(dynamic captura, String filtro) {
    final termo = filtro.trim().toLowerCase();
    if (termo.isEmpty) {
      return true;
    }

    final texto =
        '${captura["captura"]["titulo"]} ${captura["jogo"]["nome"]} ${captura["captura"]["local"]}'
            .toLowerCase();
    return texto.contains(termo);
  }

  bool _correspondeTipo(dynamic captura) {
    if (_tipoSelecionado == TipoCaptura.todos) {
      return true;
    }
    return captura["tipo"] == _tipoSelecionado;
  }

  List<dynamic> _filtrarCapturas() {
    return _todasCapturas
        .where(_correspondeTipo)
        .where((captura) => _correspondeFiltro(captura, _filtro))
        .toList();
  }

  Future<void> _carregarCapturas() async {
    if (!mounted) {
      return;
    }

    setState(() {
      _carregandoCapturas = true;
      _falhaAoCarregarCapturas = false;
    });

    try {
      final capturas = await _acessarCapturas(reiniciar: true);
      if (!mounted) {
        return;
      }

      setState(() {
        _todasCapturas = capturas;
        _capturas = _filtrarCapturas();
        _carregandoCapturas = false;
      });
      _carregarSeViewportNaoPreenchida();
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _capturas = [];
        _carregandoCapturas = false;
        _falhaAoCarregarCapturas = true;
      });
    }
  }

  Future<void> _atualizarCapturas() async {
    _controladorFiltro.text = "";
    _filtro = "";
    _tipoSelecionado = TipoCaptura.todos;
    ServicoApi.invalidarCacheImagens();
    setState(() {
      _atualizandoPorPull = true;
      _capturas = _filtrarCapturas();
    });
    try {
      await _carregarCapturas();
    } finally {
      if (mounted) {
        setState(() => _atualizandoPorPull = false);
      }
    }
  }

  Future<void> _carregarMaisCapturas() async {
    if (_carregandoMais || !_possuiMais) return;
    setState(() => _carregandoMais = true);
    try {
      final novas = await _acessarCapturas();
      if (!mounted) return;
      setState(() {
        _todasCapturas.addAll(novas);
        _capturas = _filtrarCapturas();
        _carregandoMais = false;
      });
      _carregarSeViewportNaoPreenchida();
    } catch (_) {
      if (!mounted) return;
      setState(() => _carregandoMais = false);
    }
  }

  void _aplicarFiltro(String filtro) {
    _filtro = filtro;
    _carregarCapturas();
  }

  void _selecionarTipo(String tipo) {
    _tipoSelecionado = tipo;
    _carregarCapturas();
  }

  Future<void> _alternarSessao() async {
    if (estadoApp.usuarioLogado) {
      await Autenticador.logout();
      estadoApp.logout();
      Toast.show(
        "Você saiu da conta. Continuando como visitante",
        duration: Toast.lengthLong,
        gravity: Toast.bottom,
      );
      return;
    }

    estadoApp.exibirLogin();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("SavePoint"),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              tooltip: estadoApp.usuarioLogado ? "Sair" : "Entrar",
              onPressed: _alternarSessao,
              icon: Icon(estadoApp.usuarioLogado ? Icons.logout : Icons.login),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: TextField(
              controller: _controladorFiltro,
              onChanged: _aplicarFiltro,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: "Buscar jogo, local ou título",
                suffixIcon: Icon(Icons.search),
              ),
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              children: TipoCaptura.filtros.map((tipo) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    selected: _tipoSelecionado == tipo,
                    label: Text(TipoCaptura.rotulo(tipo)),
                    avatar: Icon(TipoCaptura.icone(tipo), size: 16),
                    onSelected: (_) => _selecionarTipo(tipo),
                  ),
                );
              }).toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                estadoApp.usuarioLogado
                    ? "Logado como ${estadoApp.usuario!.nome}"
                    : "Modo visitante: veja as capturas. Entre para curtir e comentar.",
                style: const TextStyle(fontSize: 12, color: Colors.white70),
              ),
            ),
          ),
          Expanded(
            child: _carregandoCapturas && !_atualizandoPorPull
                ? const Center(child: CircularProgressIndicator())
                : _falhaAoCarregarCapturas
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 80),
                      const Icon(Icons.error_outline, size: 40),
                      Center(
                        child: const Text(
                          "Não foi possível carregar as capturas",
                        ),
                      ),
                      Center(
                        child: TextButton.icon(
                          onPressed: _carregarCapturas,
                          icon: Icon(Icons.refresh),
                          label: Text("Tentar novamente"),
                        ),
                      ),
                    ],
                  )
                : RefreshIndicator(
                    color: Colors.deepPurpleAccent,
                    onRefresh: _atualizarCapturas,
                    child: _capturas.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [
                              SizedBox(height: 80),
                              Icon(Icons.search_off, size: 40),
                              Center(child: Text("Nenhuma captura encontrada")),
                            ],
                          )
                        : GridView.builder(
                            scrollDirection: Axis.vertical,
                            physics: const AlwaysScrollableScrollPhysics(),
                            controller: _controladorLista,
                            padding: const EdgeInsets.all(6),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 6,
                                  mainAxisSpacing: 6,
                                  childAspectRatio: 0.62,
                                ),
                            itemCount:
                                _capturas.length +
                                ((_carregandoMais || _possuiMais) ? 1 : 0),
                            itemBuilder: (context, index) {
                              if (index >= _capturas.length) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(12),
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }
                              return CartaoCaptura(captura: _capturas[index]);
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}
