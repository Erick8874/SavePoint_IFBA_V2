# SavePoint

O SavePoint é um aplicativo móvel desenvolvido em Flutter para armazenar, visualizar e comentar capturas de tela de jogos. Nesta segunda versão, os dados deixaram de ser armazenados em arquivos JSON estáticos e passaram a ser fornecidos por uma API REST integrada a um banco de dados PostgreSQL.

## Arquitetura do projeto

O projeto utiliza três containers Docker:

- `api`: API REST desenvolvida em Flask na porta `8080`.
- `database`: banco PostgreSQL na porta `5432`.
- `files`: servidor Nginx para disponibilizar as imagens na porta `8081`.

O aplicativo Flutter envia requisições HTTP para a API. A API consulta ou altera os dados no PostgreSQL e o servidor de arquivos entrega as imagens das capturas.

## Pré-requisitos

Instale os seguintes programas antes de executar o projeto:

- Flutter SDK
- Docker Desktop
- Android Studio ou um emulador Android configurado

Verifique as instalações com:

```powershell
flutter --version
docker --version
docker compose version
```

## Executar o back-end

Na pasta principal do projeto, execute:

```powershell
docker compose up --build
```

Os containers iniciam na seguinte ordem: PostgreSQL, API e servidor de arquivos.

Para verificar se a API está funcionando:

```text
http://localhost:8080/health
```

Para verificar o servidor de imagens:

```text
http://localhost:8081/
```

Para encerrar os containers, pressione `Ctrl+C`. Para encerrar e remover os containers:

```powershell
docker compose down
```

Não use `docker compose down -v` durante os testes, pois essa opção remove o volume do banco e apaga os dados persistidos.

## Executar o aplicativo

Com o Docker em execução, instale as dependências do Flutter:

```powershell
flutter pub get
```

Inicie um emulador Android e execute:

```powershell
flutter run
```

O aplicativo está configurado por padrão para acessar os containers através de `10.0.2.2`, endereço usado pelo emulador Android para alcançar o computador hospedeiro.

## Login

Usuário padrão:

- Usuário: `admin`
- Senha: `admin`

Outros usuários disponíveis no banco podem ser consultados no arquivo `backend/db/init.sql`.

## Principais recursos

- Login de usuários.
- Listagem paginada de capturas.
- Lazy-loading ao percorrer a galeria.
- Busca no servidor por título, jogo e localização.
- Filtro por tipo de captura.
- Visualização detalhada das capturas.
- Comentários armazenados no banco de dados.
- Exclusão de comentários.
- Curtidas persistidas no banco de dados.
- Entrega das imagens por servidor Nginx.

## Integração com a API

A classe `lib/servico_api.dart` concentra as chamadas HTTP feitas pelo aplicativo.

Principais endpoints:

- `GET /health`: verifica o funcionamento da API.
- `POST /auth/login`: autentica um usuário.
- `GET /captures`: lista capturas com paginação, filtro e busca.
- `GET /captures/{id}?email=...`: retorna uma captura específica e, quando
  informado, se o usuário já curtiu.
- `GET /captures/{id}/comments`: lista os comentários de uma captura.
- `POST /captures/{id}/comments`: adiciona um comentário.
- `DELETE /comments/{id}`: remove um comentário.
- `POST /captures/{id}/likes`: alterna a curtida de um usuário.

As curtidas são mantidas em `capture_likes`; o total e o estado do usuário são
reconsultados no banco ao carregar a captura. Novas instalações não recebem
comentários de demonstração: a lista começa vazia e mostra comentários enviados
pelos usuários.

Na galeria, o aplicativo solicita inicialmente duas capturas. Conforme o usuário aproxima-se do fim da lista, novas capturas são solicitadas à API com um novo valor de deslocamento, implementando lazy-loading.

## Banco de dados

O PostgreSQL utiliza as seguintes tabelas principais:

- `users`: usuários do aplicativo.
- `captures`: dados das capturas.
- `capture_blobs`: arquivos associados às capturas.
- `comments`: comentários das capturas.
- `capture_likes`: relação entre usuários e capturas curtidas.

O volume Docker `savepoint-db` persiste os dados mesmo após reiniciar ou recriar os containers. A primeira inicialização executa o script `backend/db/init.sql`, responsável por criar as tabelas e inserir os dados iniciais.

Se o banco já havia sido inicializado antes da remoção dos comentários de
demonstração, o script de inicialização não é executado novamente. Para apagar
somente os quatro comentários de exemplo sem remover curtidas ou outros dados:

```powershell
docker compose exec -T database psql -U savepoint -d savepoint -c "DELETE FROM comments WHERE (capture_id, content) IN ((1, 'Acho que já vi algo parecido em outro jogo.'), (2, 'Como é que pega isso agora???'), (3, 'Japantown a noite é a parte mais bonita de Night City.'), (4, 'Esse aí se quebrou kkkk.'));"
```

## Substituição dos arquivos JSON

Na primeira avaliação, capturas e comentários eram carregados de arquivos JSON. Nesta versão, esses arquivos foram removidos e substituídos por dados armazenados no PostgreSQL.

As imagens continuam em arquivos, mas agora são entregues por um servidor web em container separado. Os dados estruturais, comentários e curtidas são fornecidos pela API e persistidos no banco.

## Executar em um celular físico

Em um celular físico conectado à mesma rede Wi-Fi do computador, substitua `10.0.2.2` pelo endereço IP local do computador.

Execute o aplicativo informando os endereços da API e dos arquivos:

```powershell
flutter run --dart-define=API_BASE_URL=http://SEU_IP:8080 --dart-define=FILES_BASE_URL=http://SEU_IP:8081
```

Substitua `SEU_IP` pelo endereço IPv4 exibido pelo computador.

## Testar o projeto

Analisar o código Flutter:

```powershell
flutter analyze
```

Executar os testes:

```powershell
flutter test
```
