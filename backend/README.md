# Backend SavePoint

## Containers

- `api`: serviço web Flask (porta 8080)
- `database`: PostgreSQL (porta 5432)
- `files`: servidor nginx de imagens (porta 8081)

## Executar

```sh
docker compose up --build
```

Endpoints principais:

- `GET /health`
- `POST /auth/login`
- `GET /captures?offset=0&limit=2&tipo=todos&q=`
- `GET /captures/{id}`
- `GET /captures/{id}/comments`
- `POST /captures/{id}/comments`
- `DELETE /comments/{id}`
- `POST /captures/{id}/likes`
