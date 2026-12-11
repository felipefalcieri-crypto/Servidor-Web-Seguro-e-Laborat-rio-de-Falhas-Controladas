"""Etapa 7 — token de sessão assinado com HMAC-SHA-256.

token = base64url(json{"u": usuario, "exp": epoch}) + "." + base64url(HMAC(chave, parte1))
"""
import base64
import hashlib
import hmac
import json
import os
import time


def _b64e(b: bytes) -> str:
    return base64.urlsafe_b64encode(b).rstrip(b"=").decode()


def _b64d(s: str) -> bytes:
    return base64.urlsafe_b64decode(s + "=" * (-len(s) % 4))


def _chave() -> bytes:
    return bytes.fromhex(os.environ["SESSION_KEY"])


def _sem_hmac() -> bool:
    return os.environ.get("FALHA_TOKEN_SEM_HMAC") == "1"


def emitir(usuario: str, validade_s: int = 1800) -> str:
    corpo = _b64e(json.dumps({"u": usuario, "exp": int(time.time()) + validade_s},
                             separators=(",", ":")).encode())
    if _sem_hmac():
        return corpo + ".-"                      # FALHA 7: sem assinatura
    sig = hmac.new(_chave(), corpo.encode(), hashlib.sha256).digest()
    return corpo + "." + _b64e(sig)


def validar(token: str):
    """Devolve o usuário ou None."""
    try:
        corpo, sig = token.split(".", 1)
        if not _sem_hmac():
            esperado = hmac.new(_chave(), corpo.encode(), hashlib.sha256).digest()
            # comparação em tempo constante
            if not hmac.compare_digest(esperado, _b64d(sig)):
                return None
        dados = json.loads(_b64d(corpo))
        if int(dados["exp"]) < time.time():
            return None
        return str(dados["u"])
    except Exception:
        return None
