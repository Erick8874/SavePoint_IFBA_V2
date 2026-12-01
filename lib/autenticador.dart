import 'package:save_point/usuario.dart';
import 'package:save_point/servico_api.dart';

class Autenticador {
  static const String usuarioPadrao = "admin";
  static const String senhaPadrao = "admin";

  static Future<Usuario?> login({
    String usuario = usuarioPadrao,
    String senha = senhaPadrao,
  }) async {
    try {
      final dados = await ServicoApi.login(usuario, senha);
      return Usuario(dados['nome'] as String, dados['email'] as String);
    } catch (_) {
      return null;
    }
  }

  static Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 200));
  }
}
