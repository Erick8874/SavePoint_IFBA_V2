import 'package:flutter/material.dart';
import 'package:save_point/usuario.dart';

enum EmExibicao { telaGaleria, telaDetalhes, telaLogin }

class GerenciadorEstado extends ChangeNotifier {
  EmExibicao _exibicao = EmExibicao.telaGaleria;
  EmExibicao get exibicao => _exibicao;

  EmExibicao _telaAnterior = EmExibicao.telaGaleria;

  int _idCaptura = -1;
  int get idCaptura => _idCaptura;

  Usuario? _usuario;
  Usuario? get usuario => _usuario;
  bool get usuarioLogado => _usuario != null;

  final Map<int, int> _curtidasPorCaptura = {};
  final Set<String> _capturasCurtidasPorUsuario = {};
  final Map<int, List<Map<String, dynamic>>> _comentariosPorCaptura = {};

  int curtidasDaCaptura(int idCaptura, int curtidasIniciais) {
    return _curtidasPorCaptura[idCaptura] ?? curtidasIniciais;
  }

  bool usuarioCurtiuCaptura(int idCaptura, String email) {
    return _capturasCurtidasPorUsuario.contains('$email:$idCaptura');
  }

  void sincronizarCurtida(
    int idCaptura,
    int curtidas,
    String email,
    bool usuarioCurtiu,
  ) {
    final chave = '$email:$idCaptura';
    _curtidasPorCaptura[idCaptura] = curtidas;
    if (usuarioCurtiu) {
      _capturasCurtidasPorUsuario.add(chave);
    } else {
      _capturasCurtidasPorUsuario.remove(chave);
    }
    notifyListeners();
  }

  void carregarComentarios(int idCaptura, List<dynamic> comentarios) {
    _comentariosPorCaptura[idCaptura] = comentarios
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
    notifyListeners();
  }

  List<Map<String, dynamic>> comentariosDaCaptura(int idCaptura) {
    return List<Map<String, dynamic>>.of(
      _comentariosPorCaptura[idCaptura] ?? const [],
    );
  }

  void adicionarComentario(int idCaptura, Map<String, dynamic> comentario) {
    _comentariosPorCaptura
        .putIfAbsent(idCaptura, () => [])
        .insert(0, Map<String, dynamic>.from(comentario));
    notifyListeners();
  }

  void removerComentario(int idCaptura, int idComentario) {
    final comentarios = _comentariosPorCaptura[idCaptura];
    if (comentarios == null) {
      return;
    }

    comentarios.removeWhere((comentario) => comentario['_id'] == idComentario);
    notifyListeners();
  }

  void exibirGaleria() {
    _exibicao = EmExibicao.telaGaleria;
    notifyListeners();
  }

  void exibirDetalhes(int idCaptura) {
    _exibicao = EmExibicao.telaDetalhes;
    _idCaptura = idCaptura;
    notifyListeners();
  }

  void exibirLogin() {
    _telaAnterior = _exibicao;
    _exibicao = EmExibicao.telaLogin;
    notifyListeners();
  }

  void voltarDaLogin() {
    _exibicao = _telaAnterior;
    notifyListeners();
  }

  void login(Usuario? usuario) {
    _usuario = usuario;
    notifyListeners();
  }

  void logout() {
    _usuario = null;
    notifyListeners();
  }
}

GerenciadorEstado estadoApp = GerenciadorEstado();
