# Etapa 1 — Ambiente e ficha

- **Data / hora início:** 2026-12-11 11:16
- **Autor(es):** Felipe Macedo
- **Máquina:** Felipe — Windows 11 + WSL 2 (Ubuntu), Docker Desktop
- **Ficha:** 07 — loja.mercado-cedro.lab

## Hipótese (escrita ANTES de executar)

Com o `.gitignore` configurado, nenhuma chave (`*.key.pem`), `.p12` ou `app.env` aparecerá em `git status` mesmo depois de gerada.

## Comandos executados

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -r app/requirements.txt
git init
git add -A
git status
# depois das etapas 2 e 3 (chaves já existentes):
git add -A && git status --short
git check-ignore -v ca/raiz/private/raiz.key.pem ca/intermediaria/private/intermediaria.key.pem cliente/admin/admin.p12 servidor/segredos/app.env
```

## Evidência

Ficha 07 (`ficha.env`): SANs loja/pagamentos/cdn.mercado-cedro.lab · RSA 3072 · TLS 1.3 só, secp256r1, AES-128/256-GCM · Argon2id ~350 ms, ≤192 MiB, p=2.

`git status` inicial: 56 arquivos, apenas scripts, configs (`.cnf`, `.conf`, `docker-compose.yml`, `ficha.env`) e `.md`. Nenhum `.venv`, chave, `.p12` ou segredo.

```
On branch master
No commits yet
Changes to be committed:
        new file:   .gitignore
        new file:   README.md
        new file:   RELATORIO.md
        new file:   app/Dockerfile
        ...
        new file:   servidor/instalar-certs.sh
        new file:   servidor/nginx/nginx.conf
```

Depois de gerar as chaves da raiz, da intermediária, do servidor e do admin (etapas 2 e 3):

```
$ git add -A && git status --short && git commit -m "Etapas 2 e 3: CA e certificados"
On branch main
nothing to commit, working tree clean
```

```
$ git check-ignore -v ca/raiz/private/raiz.key.pem ca/intermediaria/private/intermediaria.key.pem cliente/admin/admin.p12 servidor/segredos/app.env
.gitignore:13:ca/raiz/          ca/raiz/private/raiz.key.pem
.gitignore:14:ca/intermediaria/ ca/intermediaria/private/intermediaria.key.pem
.gitignore:17:cliente/*/        cliente/admin/admin.p12
.gitignore:8:segredos/          servidor/segredos/app.env
```

## Conclusão

- A hipótese se confirmou? (x) sim ( ) parcialmente ( ) não
- Por quê: mesmo com as chaves privadas e o `.p12` já existentes no disco, o Git não detectou nada novo para versionar, e o `git check-ignore` mostra a regra do `.gitignore` que bloqueia cada arquivo sensível. O repositório pode ser compartilhado sem expor material criptográfico.