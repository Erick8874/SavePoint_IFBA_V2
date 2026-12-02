import 'dart:convert';

import 'package:http/http.dart' as http;

class ServicoApi {
  static http.Client httpClient = http.Client();
  static int _imageRefreshVersion = 0;

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );

  static const String filesBaseUrl = String.fromEnvironment(
    'FILES_BASE_URL',
    defaultValue: 'http://10.0.2.2:8081',
  );

  static Uri _uri(String path, [Map<String, dynamic>? query]) {
    return Uri.parse('$baseUrl$path').replace(queryParameters: query);
  }

  static Future<Map<String, dynamic>> login(
    String usuario,
    String senha,
  ) async {
    final resposta = await httpClient.post(
      _uri('/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'usuario': usuario, 'senha': senha}),
    );
    if (resposta.statusCode != 200) {
      throw Exception('Login inválido');
    }
    return jsonDecode(resposta.body) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> capturas({
    required int offset,
    required int limit,
    String tipo = 'todos',
    String filtro = '',
  }) async {
    final query = <String, dynamic>{
      'offset': '$offset',
      'limit': '$limit',
      if (tipo != 'todos') 'tipo': tipo,
      if (filtro.trim().isNotEmpty) 'q': filtro.trim(),
    };
    final resposta = await httpClient.get(_uri('/captures', query));
    if (resposta.statusCode != 200) {
      throw Exception('Falha ao carregar capturas');
    }
    return jsonDecode(resposta.body) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> captura(int id, {String? email}) async {
    final query = email == null ? null : {'email': email};
    final resposta = await httpClient.get(_uri('/captures/$id', query));
    if (resposta.statusCode != 200) {
      throw Exception('Captura não encontrada');
    }
    return jsonDecode(resposta.body) as Map<String, dynamic>;
  }

  static Future<List<dynamic>> comentarios(int idCaptura) async {
    final resposta = await httpClient.get(
      _uri('/captures/$idCaptura/comments'),
    );
    if (resposta.statusCode != 200) {
      throw Exception('Falha ao carregar comentários');
    }
    final dados = jsonDecode(resposta.body) as Map<String, dynamic>;
    return dados['comentarios'] as List<dynamic>;
  }

  static Future<Map<String, dynamic>> adicionarComentario(
    int idCaptura,
    String email,
    String nome,
    String conteudo,
  ) async {
    final resposta = await httpClient.post(
      _uri('/captures/$idCaptura/comments'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'name': nome, 'content': conteudo}),
    );
    if (resposta.statusCode != 201) {
      throw Exception('Falha ao adicionar comentário');
    }
    return jsonDecode(resposta.body) as Map<String, dynamic>;
  }

  static Future<void> removerComentario(int idComentario) async {
    final resposta = await httpClient.delete(_uri('/comments/$idComentario'));
    if (resposta.statusCode != 204) {
      throw Exception('Falha ao remover comentário');
    }
  }

  static Future<Map<String, dynamic>> alternarCurtida(
    int idCaptura,
    String email,
  ) async {
    final resposta = await httpClient.post(
      _uri('/captures/$idCaptura/likes'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email}),
    );
    if (resposta.statusCode != 200) {
      throw Exception('Falha ao alterar curtida');
    }
    return jsonDecode(resposta.body) as Map<String, dynamic>;
  }

  static String arquivo(String caminho) {
    final nome = caminho.split('/').last;
    return Uri.parse('$filesBaseUrl/$nome')
        .replace(queryParameters: {'v': '$_imageRefreshVersion'})
        .toString();
  }

  static void invalidarCacheImagens() {
    _imageRefreshVersion++;
  }
}
