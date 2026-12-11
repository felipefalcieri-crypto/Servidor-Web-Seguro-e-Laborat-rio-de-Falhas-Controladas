"""Etapa 8 — cifragem envelope de arquivos (AES-256-GCM).

Formato em disco (.bin):
    b"FC07" | nonce_kek(12) | DEK cifrada+tag(48) | nonce(12) | texto cifrado + tag(16)

- Cada upload recebe uma DEK aleatória de 256 bits.
- O arquivo é cifrado com AES-GCM e nonce novo; o id do arquivo vai como AAD,
  então trocar dois arquivos de lugar no disco também é detectado.
- A DEK é cifrada (embrulhada) com a chave mestra (KEK), que vem do ambiente.
- No download, AESGCM.decrypt só devolve dados depois de conferir a tag.
"""
import os
from cryptography.hazmat.primitives.ciphers.aead import AESGCM

MAGICO = b"FC07"
TAM_NONCE = 12


def _falha_nonce_fixo() -> bool:
    return os.environ.get("FALHA_NONCE_FIXO") == "1"


def cifrar(dados: bytes, kek: bytes, file_id: str) -> bytes:
    aad = file_id.encode()
    if _falha_nonce_fixo():
        # FALHA 6: mesma DEK e mesmo nonce em todos os uploads.
        # (Só fixar o nonce não basta para reproduzir a falha: com DEK nova por
        #  arquivo o par (chave, nonce) continuaria único.)
        # O AAD continua sendo o id: ele só entra na tag, não no fluxo de cifra.
        dek = bytes(32)
        nonce = bytes(TAM_NONCE)
    else:
        dek = AESGCM.generate_key(bit_length=256)
        nonce = os.urandom(TAM_NONCE)
    nonce_kek = os.urandom(TAM_NONCE)
    dek_cifrada = AESGCM(kek).encrypt(nonce_kek, dek, b"dek:" + file_id.encode())
    cifrado = AESGCM(dek).encrypt(nonce, dados, aad)
    return MAGICO + nonce_kek + dek_cifrada + nonce + cifrado


def separar(blob: bytes):
    if blob[:4] != MAGICO:
        raise ValueError("formato desconhecido")
    p = 4
    nonce_kek = blob[p:p + 12]; p += 12
    dek_cifrada = blob[p:p + 48]; p += 48
    nonce = blob[p:p + 12]; p += 12
    return nonce_kek, dek_cifrada, nonce, blob[p:]


def decifrar(blob: bytes, kek: bytes, file_id: str) -> bytes:
    """Lança cryptography.exceptions.InvalidTag se qualquer byte foi alterado."""
    nonce_kek, dek_cifrada, nonce, cifrado = separar(blob)
    dek = AESGCM(kek).decrypt(nonce_kek, dek_cifrada, b"dek:" + file_id.encode())
    return AESGCM(dek).decrypt(nonce, cifrado, file_id.encode())
