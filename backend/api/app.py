import os
from datetime import datetime, timezone

import psycopg # pyright: ignore[reportMissingImports]
from flask import Flask, jsonify, request # pyright: ignore[reportMissingImports]
from flask_cors import CORS # pyright: ignore[reportMissingModuleSource]

app = Flask(__name__)
CORS(app)

DATABASE_URL = os.getenv(
    "DATABASE_URL",
    "postgresql://savepoint:savepoint@database:5432/savepoint",
)


def db():
    return psycopg.connect(DATABASE_URL)


def capture_row(row, user_email=None):
    capture_id = row["id"]
    with db() as conn:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT type, file FROM capture_blobs WHERE capture_id = %s",
                (capture_id,),
            )
            blobs = [
                {"type": blob[0], "file": blob[1]}
                for blob in cur.fetchall()
            ]
            cur.execute(
                "SELECT COUNT(*), "
                "COALESCE(BOOL_OR(users.email = %s), FALSE) "
                "FROM capture_likes "
                "JOIN users ON users.id = capture_likes.user_id "
                "WHERE capture_likes.capture_id = %s",
                (user_email, capture_id),
            )
            likes, liked = cur.fetchone()
    return {
        "_id": row["id"],
        "tipo": row["type"],
        "jogo": {"nome": row["game_name"], "estudio": row["studio"]},
        "captura": {
            "titulo": row["title"],
            "descricao": row["description"],
            "local": row["location"],
            "plataforma": row["platform"],
            "blobs": blobs,
        },
        "likes": likes,
        "liked": liked,
    }


@app.get("/health")
def health():
    return jsonify({"status": "ok"})


@app.post("/auth/login")
def login():
    data = request.get_json(silent=True) or {}
    with db() as conn:
        with conn.cursor(row_factory=psycopg.rows.dict_row) as cur:
            cur.execute(
                "SELECT username, name, email FROM users "
                "WHERE username = %s AND password = %s",
                (data.get("usuario"), data.get("senha")),
            )
            user = cur.fetchone()
    if not user:
        return jsonify({"error": "Credenciais invalidas"}), 401
    return jsonify({"usuario": user["username"], "nome": user["name"], "email": user["email"]})


@app.get("/captures")
def captures():
    offset = max(int(request.args.get("offset", 0)), 0)
    limit = min(max(int(request.args.get("limit", 2)), 1), 50)
    capture_type = request.args.get("tipo")
    query = request.args.get("q", "").strip()
    user_email = request.args.get("email")

    where = []
    params = []
    if capture_type:
        where.append("type = %s")
        params.append(capture_type)
    if query:
        where.append(
            "(title ILIKE %s OR game_name ILIKE %s OR location ILIKE %s)"
        )
        pattern = f"%{query}%"
        params.extend([pattern, pattern, pattern])
    clause = " WHERE " + " AND ".join(where) if where else ""

    with db() as conn:
        with conn.cursor(row_factory=psycopg.rows.dict_row) as cur:
            cur.execute(
                "SELECT COUNT(*) AS total FROM captures" + clause,
                params,
            )
            total = cur.fetchone()["total"]
            cur.execute(
                "SELECT id, type, game_name, studio, title, description, "
                "location, platform, likes FROM captures" + clause
                + " ORDER BY id LIMIT %s OFFSET %s",
                params + [limit, offset],
            )
            rows = cur.fetchall()

    items = [capture_row(row, user_email) for row in rows]
    return jsonify({
        "capturas": items,
        "offset": offset,
        "limit": limit,
        "total": total,
        "has_more": offset + len(items) < total,
    })


@app.get("/captures/<int:capture_id>")
def capture(capture_id):
    user_email = request.args.get("email")
    with db() as conn:
        with conn.cursor(row_factory=psycopg.rows.dict_row) as cur:
            cur.execute(
                "SELECT id, type, game_name, studio, title, description, "
                "location, platform, likes FROM captures WHERE id = %s",
                (capture_id,),
            )
            row = cur.fetchone()
    if not row:
        return jsonify({"error": "Captura nao encontrada"}), 404
    return jsonify(capture_row(row, user_email))


@app.get("/captures/<int:capture_id>/comments")
def comments(capture_id):
    with db() as conn:
        with conn.cursor(row_factory=psycopg.rows.dict_row) as cur:
            cur.execute(
                "SELECT c.id, c.capture_id, c.datetime, c.content, "
                "u.id AS user_id, u.email, u.name "
                "FROM comments c JOIN users u ON u.id = c.user_id "
                "WHERE c.capture_id = %s ORDER BY c.datetime DESC",
                (capture_id,),
            )
            rows = cur.fetchall()

    result = []
    for row in rows:
        value = row["datetime"]
        if isinstance(value, datetime):
            value = value.isoformat()
        result.append({
            "_id": row["id"],
            "capturaId": row["capture_id"],
            "user": {
                "userId": row["email"],
                "email": row["email"],
                "name": row["name"],
            },
            "datetime": value,
            "content": row["content"],
        })
    return jsonify({"comentarios": result})


@app.post("/captures/<int:capture_id>/comments")
def add_comment(capture_id):
    data = request.get_json(silent=True) or {}
    content = str(data.get("content", "")).strip()
    email = str(data.get("email", "")).strip()
    name = str(data.get("name", "")).strip()
    if not content or not email:
        return jsonify({"error": "Dados invalidos"}), 400
    with db() as conn:
        with conn.cursor(row_factory=psycopg.rows.dict_row) as cur:
            cur.execute("SELECT id FROM users WHERE email = %s", (email,))
            user = cur.fetchone()
            if not user:
                cur.execute(
                    "INSERT INTO users (username, password, name, email) "
                    "VALUES (%s, %s, %s, %s) RETURNING id",
                    (email, "", name or email, email),
                )
                user = cur.fetchone()
            cur.execute(
                "INSERT INTO comments (capture_id, user_id, datetime, content) "
                "VALUES (%s, %s, %s, %s) RETURNING id",
                (capture_id, user["id"], datetime.now(timezone.utc), content),
            )
            comment_id = cur.fetchone()["id"]
            cur.execute(
                "SELECT u.name, u.email FROM users u WHERE u.id = %s",
                (user["id"],),
            )
            user_data = cur.fetchone()
        conn.commit()
    return jsonify({
        "_id": comment_id,
        "capturaId": capture_id,
        "user": {
            "userId": user_data["email"],
            "email": user_data["email"],
            "name": user_data["name"],
        },
        "datetime": datetime.now(timezone.utc).isoformat(),
        "content": content,
    }), 201


@app.delete("/comments/<int:comment_id>")
def delete_comment(comment_id):
    with db() as conn:
        with conn.cursor() as cur:
            cur.execute("DELETE FROM comments WHERE id = %s", (comment_id,))
        conn.commit()
    return "", 204


@app.post("/captures/<int:capture_id>/likes")
def toggle_like(capture_id):
    data = request.get_json(silent=True) or {}
    email = str(data.get("email", "")).strip()
    if not email:
        return jsonify({"error": "Email obrigatorio"}), 400
    with db() as conn:
        with conn.cursor(row_factory=psycopg.rows.dict_row) as cur:
            cur.execute(
                "SELECT id FROM captures WHERE id = %s FOR UPDATE",
                (capture_id,),
            )
            if not cur.fetchone():
                return jsonify({"error": "Captura nao encontrada"}), 404
            cur.execute("SELECT id FROM users WHERE email = %s", (email,))
            user = cur.fetchone()
            if not user:
                return jsonify({"error": "Usuario nao encontrado"}), 404
            cur.execute(
                "SELECT 1 FROM capture_likes "
                "WHERE capture_id = %s AND user_id = %s",
                (capture_id, user["id"]),
            )
            liked = cur.fetchone() is not None
            if liked:
                cur.execute(
                    "DELETE FROM capture_likes WHERE capture_id = %s AND user_id = %s",
                    (capture_id, user["id"]),
                )
            else:
                cur.execute(
                    "INSERT INTO capture_likes (capture_id, user_id) VALUES (%s, %s)",
                    (capture_id, user["id"]),
                )
            cur.execute(
                "SELECT COUNT(*) AS likes FROM capture_likes "
                "WHERE capture_id = %s",
                (capture_id,),
            )
            likes = cur.fetchone()["likes"]
            cur.execute(
                "UPDATE captures SET likes = %s WHERE id = %s",
                (likes, capture_id),
            )
        conn.commit()
    return jsonify({"likes": likes, "liked": not liked})
