#!/usr/bin/env python3
"""FALHA 5 — MD5 e SHA-256 sem sal vs. Argon2id.

1. Gera um dicionário sintético e uma base sintética de usuários (nenhum dado real).
2. Guarda as mesmas senhas em três esquemas: MD5, SHA-256 sem sal, Argon2id (parâmetros da etapa 6).
3. Roda um ataque de dicionário próprio contra cada esquema e mede tentativas/segundo.

Uso: python3 f5_senhas_fracas.py [--usuarios 200] [--dicionario 20000] [--tempo-argon2 20]
Saída: tabela no terminal + falhas/saida/f5/resultado.md
"""
import argparse
import hashlib
import json
import random
import time
from collections import Counter
from pathlib import Path

from argon2 import PasswordHasher
from argon2.exceptions import VerifyMismatchError

AQUI = Path(__file__).resolve().parent
SAIDA = AQUI / "saida" / "f5"

SILABAS = ["ma", "ce", "dro", "lo", "ja", "pa", "go", "ra", "ti", "su", "ve", "no", "be", "la", "fu"]
SUFIXOS = ["", "1", "12", "123", "2024", "2025", "2026", "!", "@1", "#"]


def dicionario_sintetico(n: int, rng: random.Random) -> list[str]:
    palavras = set()
    while len(palavras) < n:
        base = "".join(rng.choice(SILABAS) for _ in range(rng.randint(2, 4)))
        if rng.random() < 0.3:
            base = base.capitalize()
        palavras.add(base + rng.choice(SUFIXOS))
    return sorted(palavras)


def carregar_params():
    p = AQUI.parent / "app" / "argon2_params.json"
    d = json.loads(p.read_text()) if p.exists() else {"time_cost": 3, "memory_cost": 131072, "parallelism": 2}
    return PasswordHasher(time_cost=d["time_cost"], memory_cost=d["memory_cost"], parallelism=d["parallelism"]), d


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--usuarios", type=int, default=200)
    ap.add_argument("--dicionario", type=int, default=20000)
    ap.add_argument("--tempo-argon2", type=float, default=20.0, help="segundos de ataque ao Argon2id")
    ap.add_argument("--semente", type=int, default=7)
    a = ap.parse_args()
    rng = random.Random(a.semente)
    SAIDA.mkdir(parents=True, exist_ok=True)

    dic = dicionario_sintetico(a.dicionario, rng)
    # 70% dos usuários escolhem senha do dicionário (com repetições); 30% senha aleatória forte
    senhas = [rng.choice(dic[:2000]) if rng.random() < 0.7
              else "".join(rng.choice("abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789") for _ in range(16))
              for _ in range(a.usuarios)]
    usuarios = [f"cliente{i:04d}" for i in range(a.usuarios)]
    ph, params = carregar_params()

    print(f"Base sintética: {a.usuarios} usuários · dicionário de {len(dic)} palavras")
    print("Gerando hashes Argon2id da base (pode levar alguns segundos)...")
    base_md5 = {u: hashlib.md5(s.encode()).hexdigest() for u, s in zip(usuarios, senhas)}
    base_sha = {u: hashlib.sha256(s.encode()).hexdigest() for u, s in zip(usuarios, senhas)}
    base_a2 = {u: ph.hash(s) for u, s in zip(usuarios, senhas)}

    repetidos = Counter(base_sha.values())
    iguais = sum(c for c in repetidos.values() if c > 1)
    print(f"Sem sal: {iguais} usuários têm hash idêntico a pelo menos outro (mesma senha → mesmo hash).")
    a2_iguais = len(base_a2) - len(set(base_a2.values()))
    print(f"Argon2id: {a2_iguais} hashes repetidos (o sal aleatório torna cada hash único).")
    (SAIDA / "amostra_base.json").write_text(json.dumps(
        {u: {"md5": base_md5[u], "sha256": base_sha[u], "argon2id": base_a2[u]} for u in usuarios[:5]},
        indent=2))

    resultados = []

    # --- Ataques a esquemas sem sal: 1 hash por palavra testa TODOS os usuários de uma vez ---
    for nome, f, base in [("MD5", hashlib.md5, base_md5), ("SHA-256 sem sal", hashlib.sha256, base_sha)]:
        alvo = {}
        for u, h in base.items():
            alvo.setdefault(h, []).append(u)
        quebrados = set()
        t0 = time.perf_counter()
        for w in dic:
            us = alvo.get(f(w.encode()).hexdigest())
            if us:
                quebrados.update(us)
        dt = time.perf_counter() - t0
        resultados.append({"esquema": nome, "tentativas": len(dic), "segundos": dt,
                           "tentativas_s": len(dic) / dt, "quebrados": len(quebrados),
                           "obs": "cada tentativa testa todos os usuários"})

    # --- Argon2id: cada tentativa vale para UM usuário (sal próprio) e custa ~meta ms ---
    quebrados, tentativas = set(), 0
    t0 = time.perf_counter()
    limite = t0 + a.tempo_argon2
    for u in usuarios:
        for w in dic:
            tentativas += 1
            try:
                ph.verify(base_a2[u], w)
                quebrados.add(u)
                break
            except VerifyMismatchError:
                pass
            if time.perf_counter() > limite:
                break
        if time.perf_counter() > limite:
            break
    dt = time.perf_counter() - t0
    taxa = tentativas / dt
    total = len(dic) * a.usuarios
    resultados.append({"esquema": f"Argon2id (t={params['time_cost']}, m={params['memory_cost']//1024} MiB, p={params['parallelism']})",
                       "tentativas": tentativas, "segundos": dt, "tentativas_s": taxa,
                       "quebrados": len(quebrados),
                       "obs": f"parou em {a.tempo_argon2:.0f} s; dicionário inteiro × todos os usuários "
                              f"levaria ~{total / taxa / 86400:.1f} dias nesta máquina"})

    linhas = ["| Esquema | Tentativas | Tempo (s) | Tentativas/s | Usuários quebrados | Observação |",
              "|---|---|---|---|---|---|"]
    for r in resultados:
        linhas.append(f"| {r['esquema']} | {r['tentativas']:,} | {r['segundos']:.3f} | {r['tentativas_s']:,.1f} | "
                      f"{r['quebrados']}/{a.usuarios} | {r['obs']} |")
    md5, a2 = resultados[0]["tentativas_s"], resultados[2]["tentativas_s"]
    linhas += ["", f"MD5 é ~{md5 / a2:,.0f}× mais rápido de atacar que o Argon2id nesta máquina (CPU, 1 núcleo)."]
    tabela = "\n".join(linhas)
    print("\n" + tabela)
    (SAIDA / "resultado.md").write_text(f"# Falha 5 — {time.strftime('%F %T')}\n\n{tabela}\n")
    print(f"\nGravado em {SAIDA / 'resultado.md'}")


if __name__ == "__main__":
    main()
