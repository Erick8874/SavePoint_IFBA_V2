// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:save_point/autenticador.dart';
import 'package:save_point/componentes/controles_usuario.dart';
import 'package:save_point/gerenciador_estado.dart';
import 'package:save_point/main.dart';
import 'package:save_point/servico_api.dart';
import 'package:save_point/usuario.dart';

void main() {
  test('Somente a conta admin pode entrar', () async {
    expect(Autenticador.usuarioPadrao, 'admin');
    expect(Autenticador.senhaPadrao, 'admin');
  });

  test('A captura consulta o estado de curtida do usuário', () async {
    final clienteOriginal = ServicoApi.httpClient;
    ServicoApi.httpClient = MockClient((request) async {
      expect(request.url.path, '/captures/1');
      expect(request.url.queryParameters['email'], 'erick@galeria.com');
      return http.Response(jsonEncode({'likes': 2, 'liked': true}), 200);
    });
    addTearDown(() {
      ServicoApi.httpClient.close();
      ServicoApi.httpClient = clienteOriginal;
    });

    final captura = await ServicoApi.captura(1, email: 'erick@galeria.com');

    expect(captura['liked'], isTrue);
    expect(captura['likes'], 2);
  });

  testWidgets('A curtida alterna o coração e não oferece compartilhamento', (
    WidgetTester tester,
  ) async {
    var usuarioCurtiu = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => ControlesUsuario(
              usuarioLogado: true,
              usuarioCurtiu: usuarioCurtiu,
              onAlternarCurtida: () {
                setState(() {
                  usuarioCurtiu = !usuarioCurtiu;
                });
              },
            ),
          ),
        ),
      ),
    );

    expect(find.byTooltip('Curtir captura'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(find.byIcon(Icons.share), findsNothing);
    expect(
      tester.widget<IconButton>(find.byType(IconButton)).color,
      Colors.white70,
    );

    await tester.tap(find.byTooltip('Curtir captura'));
    await tester.pump();

    expect(find.byTooltip('Remover curtida'), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(
      tester.widget<IconButton>(find.byType(IconButton)).color,
      Colors.red,
    );

    await tester.tap(find.byTooltip('Remover curtida'));
    await tester.pump();

    expect(find.byTooltip('Curtir captura'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
  });

  test('As capturas referenciam imagens disponíveis', () async {
    final imagens = Directory('recursos/imagens');
    expect(imagens.existsSync(), isTrue);
    expect(
      imagens
          .listSync()
          .whereType<File>()
          .where((file) => file.path.toLowerCase().endsWith('.jpg'))
          .length,
      greaterThanOrEqualTo(4),
    );
  });

  test('Os comentários estão ligados às capturas existentes', () async {
    final estado = GerenciadorEstado();
    estado.carregarComentarios(1, [
      {
        '_id': 1,
        'capturaId': 1,
        'user': {'email': 'luna@galeria.com', 'name': 'Luna Reis'},
        'content': 'Comentário do backend',
        'datetime': '2026-10-14T19:05:00.000Z',
      },
    ]);
    expect(estado.comentariosDaCaptura(1), hasLength(1));
    expect(estado.comentariosDaCaptura(2), isEmpty);
  });

  test('Curtidas e comentários permanecem durante a sessão', () async {
    final estado = GerenciadorEstado();
    const email = 'erick@galeria.com';
    estado.login(Usuario('Erick Gamer', email));

    estado.carregarComentarios(1, [
      {
        '_id': 1,
        'capturaId': 1,
        'user': {'email': 'luna@galeria.com', 'name': 'Luna Reis'},
        'content': 'Comentário existente',
        'datetime': '2026-10-14T19:05:00.000Z',
      },
    ]);
    estado.adicionarComentario(1, {
      '_id': 2,
      'capturaId': 1,
      'user': {'email': email, 'name': 'Erick Gamer'},
      'content': 'Minha captura favorita.',
      'datetime': '2026-10-14T19:10:00.000Z',
    });
    estado.sincronizarCurtida(1, 1, email, true);

    estado.exibirGaleria();
    estado.exibirDetalhes(1);

    expect(estado.comentariosDaCaptura(1), hasLength(2));
    expect(
      estado.comentariosDaCaptura(1).first['content'],
      'Minha captura favorita.',
    );
    expect(estado.curtidasDaCaptura(1, 0), 1);
    expect(estado.usuarioCurtiuCaptura(1, email), isTrue);

    estado.removerComentario(
      1,
      estado.comentariosDaCaptura(1).first['_id'] as int,
    );
    expect(estado.comentariosDaCaptura(1), hasLength(1));
    estado.carregarComentarios(2, []);
    expect(estado.comentariosDaCaptura(2), isEmpty);
    estado.carregarComentarios(1, []);
    expect(estado.comentariosDaCaptura(1), isEmpty);
  });

  test('O estado das curtidas segue a resposta do backend', () {
    final estado = GerenciadorEstado();
    const email = 'erick@galeria.com';

    estado.sincronizarCurtida(1, 3, email, true);
    estado.sincronizarCurtida(2, 1, email, true);
    estado.sincronizarCurtida(1, 2, email, false);

    expect(estado.curtidasDaCaptura(1, 0), 2);
    expect(estado.usuarioCurtiuCaptura(1, email), isFalse);
    expect(estado.curtidasDaCaptura(2, 0), 1);
    expect(estado.usuarioCurtiuCaptura(2, email), isTrue);
  });

  testWidgets('A galeria inicializa', (WidgetTester tester) async {
    await tester.pumpWidget(const GaleriaBugs());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();

    expect(find.text('SavePoint'), findsOneWidget);
    expect(find.text('Buscar jogo, local ou título'), findsOneWidget);
  });

  testWidgets(
    'A galeria carrega outra página quando a tela não está preenchida',
    (WidgetTester tester) async {
      final capturas = List.generate(
        5,
        (index) => {
          '_id': index + 1,
          'tipo': 'bug',
          'jogo': {'nome': 'Jogo ${index + 1}', 'estudio': 'Estúdio'},
          'captura': {
            'titulo': 'Captura ${index + 1}',
            'descricao': 'Descrição',
            'local': 'Local',
            'plataforma': 'PC',
            'blobs': [],
          },
          'likes': 0,
        },
      );
      final offsetsSolicitados = <int>[];
      final clienteOriginal = ServicoApi.httpClient;
      ServicoApi.httpClient = MockClient((request) async {
        final offset = int.parse(request.url.queryParameters['offset']!);
        final limit = int.parse(request.url.queryParameters['limit']!);
        offsetsSolicitados.add(offset);
        final pagina = capturas.skip(offset).take(limit).toList();

        return http.Response(
          jsonEncode({
            'capturas': pagina,
            'offset': offset,
            'limit': limit,
            'total': capturas.length,
            'has_more': offset + pagina.length < capturas.length,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        ServicoApi.httpClient.close();
        ServicoApi.httpClient = clienteOriginal;
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const GaleriaBugs());
      for (var frame = 0; frame < 5; frame++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(offsetsSolicitados, contains(2));
    },
  );

  testWidgets('Puxar a galeria para baixo recarrega desde o início', (
    WidgetTester tester,
  ) async {
    final capturas = List.generate(
      5,
      (index) => {
        '_id': index + 1,
        'tipo': ['bug', 'local', 'cena', 'bug', 'easter_egg'][index],
        'jogo': {'nome': 'Jogo ${index + 1}', 'estudio': 'Estúdio'},
        'captura': {
          'titulo': 'Captura ${index + 1}',
          'descricao': 'Descrição',
          'local': 'Local',
          'plataforma': 'PC',
          'blobs': [],
        },
        'likes': 0,
      },
    );
    final requisicoes = <Map<String, String?>>[];
    final urlDaImagemAntes = ServicoApi.arquivo(
      'recursos/imagens/HollowKnigth_Referencia.jpg',
    );
    final respostaRefresh = Completer<http.Response>();
    var aguardarRespostaRefresh = false;
    final clienteOriginal = ServicoApi.httpClient;
    ServicoApi.httpClient = MockClient((request) async {
      final offset = int.parse(request.url.queryParameters['offset']!);
      final limit = int.parse(request.url.queryParameters['limit']!);
      final tipo = request.url.queryParameters['tipo'];
      requisicoes.add({'offset': '$offset', 'tipo': tipo});

      final filtradas = capturas
          .where((captura) => tipo == null || captura['tipo'] == tipo)
          .toList();
      final pagina = filtradas.skip(offset).take(limit).toList();
      final resposta = http.Response(
        jsonEncode({
          'capturas': pagina,
          'offset': offset,
          'limit': limit,
          'total': filtradas.length,
          'has_more': offset + pagina.length < filtradas.length,
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
      if (aguardarRespostaRefresh && tipo == null && offset == 0) {
        aguardarRespostaRefresh = false;
        return respostaRefresh.future;
      }
      return resposta;
    });

    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      ServicoApi.httpClient.close();
      ServicoApi.httpClient = clienteOriginal;
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const GaleriaBugs());
    for (var frame = 0; frame < 5; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    await tester.tap(find.widgetWithText(FilterChip, 'Bug'));
    for (var frame = 0; frame < 5; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(requisicoes.last['tipo'], 'bug');

    final inicioAtualizacao = requisicoes.length;
    aguardarRespostaRefresh = true;
    await tester.drag(find.byType(GridView), const Offset(0, 400));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(RefreshIndicator), findsOneWidget);
    expect(find.byType(RefreshProgressIndicator), findsOneWidget);

    respostaRefresh.complete(
      http.Response(
        jsonEncode({
          'capturas': capturas.take(2).toList(),
          'offset': 0,
          'limit': 2,
          'total': capturas.length,
          'has_more': true,
        }),
        200,
        headers: {'content-type': 'application/json'},
      ),
    );
    for (var frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final requisicoesDeAtualizacao = requisicoes.skip(inicioAtualizacao);
    expect(requisicoesDeAtualizacao, isNotEmpty);
    expect(requisicoesDeAtualizacao.first['offset'], '0');
    expect(requisicoesDeAtualizacao.first['tipo'], isNull);
    expect(
      ServicoApi.arquivo('recursos/imagens/HollowKnigth_Referencia.jpg'),
      isNot(urlDaImagemAntes),
    );
  });
}
