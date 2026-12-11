#!/usr/bin/env python3
"""FALHA 6 — nonce reutilizado no AES-GCM.

Modo demonstração (padrão): mesma chave + mesmo nonce cifrando dois textos conhecidos.
    C1 ⊕ C2 = P1 ⊕ P2   → quem conhece P1 recupera P2 sem a chave.
Compara com nonce aleatório (o XOR deixa de revelar qualquer coisa).

Modo app:  python3 f6_nonce_reutilizado.py --app arq1.bin arq2.bin [--conhecido arquivo_claro_1]
    Lê dois arquivos cifrados pelo app (FALHA_NONCE_FIXO=1) e faz o XOR dos textos cifrados.
    Para copiar do contêiner:  docker compose cp app:/dados/arquivos ./copia
"""
import argparse
import os
import sys
from pathlib import Path

from cryptography.hazmat.primitives.ciphers.aead import AESGCM

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "app"))


def xor(a: bytes, b: bytes) -> bytes:
    return bytes(x ^ y for x, y in zip(a, b))


def mostra(rotulo, b: bytes):
    print(f"{rotulo:<26} {b[:48].hex()}{'…' if len(b) > 48 else ''}")


def demo():
    chave = AESGCM.generate_key(bit_length=256)
    P1 = b"PEDIDO 0001 | cliente0007 | cartao final 4242 | R$ 159,90"
    P2 = b"PEDIDO 0002 | cliente0042 | cartao final 1881 | R$ 873,15"
    gcm = AESGCM(chave)

    print("== Nonce FIXO (falha) ==")
    nonce = bytes(12)
    C1 = gcm.encrypt(nonce, P1, None)[:-16]   # remove a tag de 16 bytes
    C2 = gcm.encrypt(nonce, P2, None)[:-16]
    mostra("C1 ⊕ C2", xor(C1, C2))
    mostra("P1 ⊕ P2", xor(P1, P2))
    print("C1 ⊕ C2 == P1 ⊕ P2 ?", xor(C1, C2) == xor(P1, P2))
    recuperado = xor(xor(C1, C2), P1)
    print("P2 recuperado sem a chave:", recuperado.decode())

    print("\n== Nonce ALEATÓRIO (correção) ==")
    C1 = gcm.encrypt(os.urandom(12), P1, None)[:-16]
    C2 = gcm.encrypt(os.urandom(12), P2, None)[:-16]
    print("C1 ⊕ C2 == P1 ⊕ P2 ?", xor(C1, C2) == xor(P1, P2))
    print("Tentativa de recuperar P2:", xor(xor(C1, C2), P1)[:40])
    print("\nObs.: no GCM, repetir o nonce também vaza a chave de autenticação H, permitindo forjar tags.")


def modo_app(a1: Path, a2: Path, conhecido: Path | None):
    import cripto_arquivo
    _, _, n1, c1 = cripto_arquivo.separar(a1.read_bytes())
    _, _, n2, c2 = cripto_arquivo.separar(a2.read_bytes())
    c1, c2 = c1[:-16], c2[:-16]
    print("nonce 1:", n1.hex()); print("nonce 2:", n2.hex())
    print("Nonces iguais?", n1 == n2)
    x = xor(c1, c2)
    mostra("C1 ⊕ C2", x)
    if conhecido:
        p1 = conhecido.read_bytes()
        print("P2 recuperado (primeiros bytes):", xor(x, p1)[:200])


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--app", nargs=2, type=Path, metavar=("ARQ1_BIN", "ARQ2_BIN"))
    ap.add_argument("--conhecido", type=Path, help="texto claro do primeiro arquivo")
    a = ap.parse_args()
    modo_app(*a.app, a.conhecido) if a.app else demo()
