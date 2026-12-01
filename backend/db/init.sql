CREATE TABLE IF NOT EXISTS users (
    id SERIAL PRIMARY KEY,
    username VARCHAR(100) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    name VARCHAR(150) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL
);

CREATE TABLE IF NOT EXISTS captures (
    id SERIAL PRIMARY KEY,
    type VARCHAR(30) NOT NULL,
    game_name VARCHAR(150) NOT NULL,
    studio VARCHAR(150) NOT NULL,
    title VARCHAR(200) NOT NULL,
    description TEXT NOT NULL,
    location VARCHAR(150) NOT NULL,
    platform VARCHAR(50) NOT NULL,
    likes INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS capture_blobs (
    id SERIAL PRIMARY KEY,
    capture_id INTEGER NOT NULL REFERENCES captures(id) ON DELETE CASCADE,
    type VARCHAR(30) NOT NULL DEFAULT 'image',
    file VARCHAR(255) NOT NULL
);

CREATE TABLE IF NOT EXISTS comments (
    id SERIAL PRIMARY KEY,
    capture_id INTEGER NOT NULL REFERENCES captures(id) ON DELETE CASCADE,
    user_id INTEGER NOT NULL REFERENCES users(id),
    datetime TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    content TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS capture_likes (
    capture_id INTEGER NOT NULL REFERENCES captures(id) ON DELETE CASCADE,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    PRIMARY KEY (capture_id, user_id)
);

INSERT INTO users (username, password, name, email)
VALUES
  ('admin', 'admin', 'Administrador', 'admin'),
  ('jamelao', 'senha', 'JamelãoProSkater', 'jamelao@galeria.com'),
  ('luna', 'senha', 'Luna Reis', 'luna@galeria.com'),
  ('v', 'senha', 'V', 'V@galeria.com'),
  ('quasenada', 'senha', 'Quase Nada Prime', 'QuaseNada@galeria.com')
ON CONFLICT (username) DO NOTHING;

INSERT INTO captures (id, type, game_name, studio, title, description, location, platform)
VALUES
  (1, 'easter_egg', 'Hollow Knight', 'Team Cherry', 'Uma referência em Hallownest', 'Isso é tão familiar...', 'Hallownest', 'PC'),
  (2, 'local', 'The Witcher 3: Wild Hunt', 'CD Projekt Red', 'Montanhas de Kaer Morhen', 'O jogo já começa com essa paisagem.', 'Kaer Morhen', 'PC'),
  (3, 'cena', 'Cyberpunk 2077', 'CD Projekt Red', 'Um lugar legal em Night City', 'Um dos melhores lugares do jogo.', 'Night City', 'PC'),
  (4, 'bug', 'Batman: Arkham Knight', 'Rocksteady Studios', 'Esse aí não apronta mais kkkk', 'O Batman tá poucas ideias.', 'Gotham City', 'PC'),
  (5, 'bug', 'The Witcher 3: Wild Hunt', 'CD Projekt Red', 'Carpeado bugado', 'Carpeado ficou suspenso no ar durante a exploração.', 'Skellige', 'Não informado'),
  (6, 'cena', 'Red Dead Redemption 2', 'Rockstar Games', 'A gangue se aproxima da mansão', 'Uma cena noturna mostra a gangue avançando em direção a uma mansão.', 'Mansão Braithwaite', 'Não informado'),
  (7, 'local', 'Cyberpunk 2077', 'CD Projekt Red', 'Despedida de Night City', 'Vista panorâmica de Night City ao entardecer.', 'Night City', 'PC'),
  (8, 'easter_egg', 'Cyberpunk 2077', 'CD Projekt Red', 'Referência ao Death Stranding', 'Objeto em exposição encontrado durante a missão The Hunt.', 'Night City', 'PC')
ON CONFLICT (id) DO NOTHING;

SELECT setval(
  pg_get_serial_sequence('captures', 'id'),
  COALESCE(MAX(id), 1),
  true
) FROM captures;

INSERT INTO capture_blobs (capture_id, type, file)
VALUES
  (1, 'image', 'recursos/imagens/HollowKnigth_Referencia.jpg'),
  (2, 'image', 'recursos/imagens/TheWitcher3_Local.jpg'),
  (3, 'image', 'recursos/imagens/Cyberpunk2077_Local_Legal.jpg'),
  (4, 'image', 'recursos/imagens/BatmanArkhamKnigth_Quebrado.jpg'),
  (5, 'image', 'recursos/imagens/Carpeado_Bugado.jpg'),
  (6, 'image', 'recursos/imagens/Red_Dead_2_Cena.JPG'),
  (7, 'image', 'recursos/imagens/NigthCity_Lugar.jpg'),
  (8, 'image', 'recursos/imagens/CyberPunk_Easteregg.JPG')
ON CONFLICT DO NOTHING;

INSERT INTO comments (id, capture_id, user_id, datetime, content)
VALUES
  (1, 1, 2, '2026-10-14T18:20:00Z', 'Acho que já vi algo parecido em outro jogo.')
ON CONFLICT (id) DO NOTHING;

SELECT setval(
  pg_get_serial_sequence('comments', 'id'),
  COALESCE(MAX(id), 1),
  true
) FROM comments;

INSERT INTO comments (capture_id, user_id, datetime, content)
VALUES
  (2, 3, '2026-10-14T19:05:00Z', 'Como é que pega isso agora???'),
  (3, 4, '2026-10-14T20:15:00Z', 'Japantown a noite é a parte mais bonita de Night City.'),
  (4, 5, '2026-10-14T21:10:00Z', 'Esse aí se quebrou kkkk.');
