"""App mínima — Ficha 07 (Mercado Cedro).

Etapa 6: cadastro/login com Argon2id (argon2-cffi), parâmetros em argon2_params.json.
Etapa 7: cookie Secure/HttpOnly/SameSite com token HMAC-SHA-256.
Etapa 8: upload/download com cifragem envelope AES-256-GCM.
/admin: só chega aqui pelo Nginx com certificado de cliente válido (mTLS).

Variáveis de ambiente: SESSION_KEY, MASTER_KEY (hex, 32 bytes), DADOS (pasta, padrão /dados).
Chaves de falha (somente na branch de falhas): FALHA_NONCE_FIXO, FALHA_COOKIE_INSEGURO,
FALHA_TOKEN_SEM_HMAC.
"""
import html
import io
import json
import logging
import os
import re
import sqlite3
import time
import uuid
from pathlib import Path

from argon2 import PasswordHasher
from argon2.exceptions import InvalidHashError, VerificationError, VerifyMismatchError
from cryptography.exceptions import InvalidTag
from flask import Flask, abort, g, jsonify, make_response, redirect, request, send_file

import cripto_arquivo
import sessao

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
log = logging.getLogger("ficha07")

DADOS = Path(os.environ.get("DADOS", "/dados"))
ARQUIVOS = DADOS / "arquivos"
ARQUIVOS.mkdir(parents=True, exist_ok=True)
KEK = bytes.fromhex(os.environ["MASTER_KEY"])
assert len(KEK) == 32, "MASTER_KEY deve ter 32 bytes (64 hex)"
_ = bytes.fromhex(os.environ["SESSION_KEY"])

# ---------- Argon2id ----------
_params_path = Path(os.environ.get("ARGON2_PARAMS", Path(__file__).with_name("argon2_params.json")))
if _params_path.exists():
    P = json.loads(_params_path.read_text())
else:  # valor inicial seguro até a equipe rodar o benchmark
    P = {"time_cost": 3, "memory_cost": 128 * 1024, "parallelism": 2}
    log.warning("argon2_params.json ausente; usando padrão %s", P)
ph = PasswordHasher(time_cost=P["time_cost"], memory_cost=P["memory_cost"],
                    parallelism=P["parallelism"], hash_len=32, salt_len=16)
HASH_FALSO = ph.hash("senha-inexistente-para-tempo-constante")

app = Flask(__name__)
app.config["MAX_CONTENT_LENGTH"] = 10 * 1024 * 1024

USUARIO_OK = re.compile(r"^[a-z0-9_.-]{3,32}$")


def db():
    if "db" not in g:
        g.db = sqlite3.connect(DADOS / "app.db")
        g.db.row_factory = sqlite3.Row
        g.db.executescript("""
            CREATE TABLE IF NOT EXISTS usuarios(
                nome TEXT PRIMARY KEY, hash TEXT NOT NULL, criado REAL NOT NULL);
            CREATE TABLE IF NOT EXISTS arquivos(
                id TEXT PRIMARY KEY, dono TEXT NOT NULL, nome TEXT NOT NULL,
                tamanho INTEGER NOT NULL, criado REAL NOT NULL);
        """)
    return g.db


@app.teardown_appcontext
def _fecha(_exc):
    d = g.pop("db", None)
    if d is not None:
        d.close()


def usuario_atual():
    return sessao.validar(request.cookies.get("sessao", ""))


def pagina(corpo: str, status: int = 200):
    r = make_response(f"""<!doctype html><html lang="pt-BR"><meta charset="utf-8">
<title>Mercado Cedro (LAB)</title>
<style>body{{font-family:system-ui,sans-serif;max-width:46rem;margin:2rem auto;padding:0 1rem}}
form{{margin:1rem 0;padding:1rem;border:1px solid #ccc;border-radius:6px}}
input{{margin:.2rem 0}} code{{background:#f3f3f3;padding:0 .3rem}}</style>
<h1>Mercado Cedro <small>(ambiente de laboratório · Ficha 07)</small></h1>{corpo}</html>""", status)
    r.headers["Content-Security-Policy"] = "default-src 'self'; style-src 'unsafe-inline'"
    return r


@app.get("/")
def inicio():
    u = usuario_atual()
    if not u:
        return pagina("""
<form method="post" action="/cadastro"><h2>Cadastro</h2>
 <input name="usuario" placeholder="usuário" required><br>
 <input name="senha" type="password" placeholder="senha (mín. 10)" required><br>
 <button>Cadastrar</button></form>
<form method="post" action="/login"><h2>Login</h2>
 <input name="usuario" placeholder="usuário" required><br>
 <input name="senha" type="password" placeholder="senha" required><br>
 <button>Entrar</button></form>""")
    linhas = "".join(
        f'<li><a href="/arquivos/{r["id"]}">{html.escape(r["nome"])}</a> ({r["tamanho"]} bytes)</li>'
        for r in db().execute("SELECT * FROM arquivos WHERE dono=? ORDER BY criado", (u,)))
    return pagina(f"""<p>Logado como <b>{html.escape(u)}</b> ·
<form method="post" action="/logout" style="display:inline;border:0;padding:0"><button>Sair</button></form></p>
<form method="post" action="/upload" enctype="multipart/form-data"><h2>Enviar arquivo (cifrado em repouso)</h2>
 <input type="file" name="arquivo" required> <button>Enviar</button></form>
<h2>Seus arquivos</h2><ul>{linhas or "<li>nenhum</li>"}</ul>""")


@app.post("/cadastro")
def cadastro():
    u = request.form.get("usuario", "").strip().lower()
    s = request.form.get("senha", "")
    if not USUARIO_OK.match(u) or len(s) < 10:
        return pagina("<p>Usuário inválido ou senha com menos de 10 caracteres.</p>", 400)
    try:
        db().execute("INSERT INTO usuarios VALUES(?,?,?)", (u, ph.hash(s), time.time()))
        db().commit()
    except sqlite3.IntegrityError:
        return pagina("<p>Usuário já existe.</p>", 409)
    log.info("cadastro usuario=%s", u)
    return pagina('<p>Cadastrado. <a href="/">Entrar</a></p>', 201)


@app.post("/login")
def login():
    u = request.form.get("usuario", "").strip().lower()
    s = request.form.get("senha", "")
    t0 = time.perf_counter()
    linha = db().execute("SELECT hash FROM usuarios WHERE nome=?", (u,)).fetchone()
    ok = False
    try:
        # Usuário inexistente também paga o custo do Argon2id (não revela quem existe).
        ok = ph.verify(linha["hash"] if linha else HASH_FALSO, s) and linha is not None
    except (VerifyMismatchError, VerificationError, InvalidHashError):
        ok = False
    ms = (time.perf_counter() - t0) * 1000
    log.info("login usuario=%s ok=%s argon2_ms=%.1f", u, ok, ms)
    if not ok:
        return pagina("<p>Usuário ou senha incorretos.</p>", 401)
    if ph.check_needs_rehash(linha["hash"]):  # parâmetros mudaram: atualiza o hash
        db().execute("UPDATE usuarios SET hash=? WHERE nome=?", (ph.hash(s), u))
        db().commit()
    inseguro = os.environ.get("FALHA_COOKIE_INSEGURO") == "1"
    r = redirect("/", 303)
    r.set_cookie("sessao", sessao.emitir(u), max_age=1800, path="/",
                 secure=not inseguro, httponly=not inseguro, samesite="Strict")
    r.headers["X-Argon2-ms"] = f"{ms:.1f}"
    return r


@app.post("/logout")
def logout():
    r = redirect("/", 303)
    r.delete_cookie("sessao", path="/")
    return r


@app.get("/api/eu")
def api_eu():
    u = usuario_atual()
    if not u:
        return jsonify(erro="token ausente, inválido ou expirado"), 401
    return jsonify(usuario=u)


@app.post("/upload")
def upload():
    u = usuario_atual()
    if not u:
        abort(401)
    f = request.files.get("arquivo")
    if not f or not f.filename:
        abort(400)
    dados = f.read()
    fid = uuid.uuid4().hex
    (ARQUIVOS / f"{fid}.bin").write_bytes(cripto_arquivo.cifrar(dados, KEK, fid))
    db().execute("INSERT INTO arquivos VALUES(?,?,?,?,?)",
                 (fid, u, Path(f.filename).name[:200], len(dados), time.time()))
    db().commit()
    log.info("upload usuario=%s id=%s bytes=%d", u, fid, len(dados))
    return redirect("/", 303)


@app.get("/arquivos/<fid>")
def download(fid):
    u = usuario_atual()
    if not u or not re.fullmatch(r"[0-9a-f]{32}", fid):
        abort(401)
    r = db().execute("SELECT * FROM arquivos WHERE id=? AND dono=?", (fid, u)).fetchone()
    if not r:
        abort(404)
    try:
        claro = cripto_arquivo.decifrar((ARQUIVOS / f"{fid}.bin").read_bytes(), KEK, fid)
    except (InvalidTag, ValueError):
        log.error("INTEGRIDADE VIOLADA arquivo=%s", fid)
        return pagina("<p>Falha de integridade: o arquivo foi alterado em disco. Nada foi entregue.</p>", 500)
    return send_file(io.BytesIO(claro), download_name=r["nome"], as_attachment=True)


@app.get("/admin")
def admin():
    # Defesa em profundidade: o Nginx já barrou quem não tem certificado válido.
    if request.headers.get("X-SSL-Client-Verify") != "SUCCESS":
        abort(403)
    usuarios = db().execute("SELECT nome, criado FROM usuarios ORDER BY criado").fetchall()
    lista = "".join(f"<li>{html.escape(x['nome'])}</li>" for x in usuarios)
    return pagina(f"""<h2>Área administrativa (mTLS)</h2>
<p>Certificado: <code>{html.escape(request.headers.get('X-SSL-Client-DN', ''))}</code>
 · serial <code>{html.escape(request.headers.get('X-SSL-Client-Serial', ''))}</code></p>
<h3>Usuários</h3><ul>{lista or '<li>nenhum</li>'}</ul>""")


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=5000)
