#!/usr/bin/env python3
"""Etapa 6.2 — mede combinações de Argon2id e escolhe a mais próxima da meta da Ficha 07.

Ficha 07: meta ~350 ms · memória máx. 192 MiB · 2 threads.

Uso:
    python3 benchmark_argon2.py                       # grade completa, 20 execuções por ponto
    python3 benchmark_argon2.py --execucoes 30
    python3 benchmark_argon2.py --prever 3 96         # roda só t=3, m=96 MiB (arguição: prever e medir)

Saídas:
    argon2_params.json                    (parâmetros escolhidos; lidos pelo app)
    ../caderno/etapa-06-argon2-medicoes.md (tabela + hardware, para o caderno)
    argon2_medicoes.csv
"""
import argparse
import csv
import datetime as dt
import json
import os
import platform
import statistics
import subprocess
import time
from pathlib import Path

from argon2.low_level import Type, hash_secret

META_MS = 350
MEM_MAX_MIB = 192
THREADS = 2
MEMORIAS_MIB = [32, 64, 96, 128, 160, 192]
AQUI = Path(__file__).resolve().parent


def hardware() -> dict:
    info = {"so": platform.platform(), "python": platform.python_version(),
            "nucleos_logicos": os.cpu_count(), "cpu": platform.processor() or "?"}
    try:
        for linha in open("/proc/cpuinfo"):
            if linha.startswith("model name"):
                info["cpu"] = linha.split(":", 1)[1].strip(); break
        for linha in open("/proc/meminfo"):
            if linha.startswith("MemTotal"):
                info["ram_gib"] = round(int(linha.split()[1]) / 1024 / 1024, 1); break
    except OSError:
        try:  # macOS
            info["cpu"] = subprocess.check_output(["sysctl", "-n", "machdep.cpu.brand_string"], text=True).strip()
            info["ram_gib"] = round(int(subprocess.check_output(["sysctl", "-n", "hw.memsize"])) / 2**30, 1)
        except Exception:
            pass
    try:
        import argon2
        info["argon2_cffi"] = argon2.__version__ if hasattr(argon2, "__version__") else "?"
    except Exception:
        pass
    return info


def medir(t: int, m_mib: int, p: int, n: int) -> list[float]:
    senha = b"senha-de-teste-sintetica"
    tempos = []
    hash_secret(senha, os.urandom(16), t, m_mib * 1024, p, 32, Type.ID)  # aquecimento
    for _ in range(n):
        sal = os.urandom(16)
        t0 = time.perf_counter()
        hash_secret(senha, sal, t, m_mib * 1024, p, 32, Type.ID)
        tempos.append((time.perf_counter() - t0) * 1000)
    return tempos


def resumo(t, m, p, tempos):
    return {"t": t, "m_mib": m, "p": p, "n": len(tempos),
            "media_ms": statistics.mean(tempos), "mediana_ms": statistics.median(tempos),
            "desvio_ms": statistics.stdev(tempos) if len(tempos) > 1 else 0.0,
            "min_ms": min(tempos), "max_ms": max(tempos)}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--execucoes", type=int, default=20)
    ap.add_argument("--prever", nargs=2, type=int, metavar=("T", "M_MIB"))
    a = ap.parse_args()
    assert a.execucoes >= 20 or a.prever, "a ficha pede 20 ou mais execuções"

    if a.prever:
        t, m = a.prever
        assert m <= MEM_MAX_MIB, f"memória acima do limite da ficha ({MEM_MAX_MIB} MiB)"
        r = resumo(t, m, THREADS, medir(t, m, THREADS, a.execucoes))
        print(f"t={t} m={m} MiB p={THREADS}: mediana {r['mediana_ms']:.1f} ms "
              f"(média {r['media_ms']:.1f} ± {r['desvio_ms']:.1f})")
        return

    hw = hardware()
    print("Hardware:", hw)
    resultados = []
    for m in MEMORIAS_MIB:
        t = 1
        while True:
            r = resumo(t, m, THREADS, medir(t, m, THREADS, a.execucoes))
            resultados.append(r)
            print(f"t={t:2d} m={m:3d} MiB p={THREADS}  mediana={r['mediana_ms']:7.1f} ms  "
                  f"média={r['media_ms']:7.1f} ± {r['desvio_ms']:5.1f}")
            if r["mediana_ms"] > META_MS * 1.6 or t >= 20:
                break
            t += 1

    # Mais próxima da meta; empate (diferença < 5%) → prefere mais memória (mais cara para GPU/ASIC)
    def chave(r):
        return (round(abs(r["mediana_ms"] - META_MS) / META_MS / 0.05), -r["m_mib"])
    melhor = min(resultados, key=chave)
    print(f"\nEscolhido: t={melhor['t']} m={melhor['m_mib']} MiB p={THREADS} "
          f"→ mediana {melhor['mediana_ms']:.1f} ms (meta {META_MS} ms)")

    (AQUI / "argon2_params.json").write_text(json.dumps({
        "time_cost": melhor["t"], "memory_cost": melhor["m_mib"] * 1024, "parallelism": THREADS,
        "mediana_ms": round(melhor["mediana_ms"], 1), "medido_em": dt.datetime.now().isoformat(timespec="seconds"),
        "hardware": hw}, indent=2, ensure_ascii=False) + "\n")

    with open(AQUI / "argon2_medicoes.csv", "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(resultados[0])); w.writeheader(); w.writerows(resultados)

    caderno = AQUI.parent / "caderno" / "etapa-06-argon2-medicoes.md"
    caderno.parent.mkdir(exist_ok=True)
    linhas = [f"# Etapa 6 — medições Argon2id ({dt.datetime.now():%Y-%m-%d %H:%M})", "",
              "## Hardware", "", *[f"- **{k}**: {v}" for k, v in hw.items()], "",
              f"Meta da ficha: ~{META_MS} ms · memória máx. {MEM_MAX_MIB} MiB · {THREADS} threads · "
              f"{a.execucoes} execuções por combinação.", "",
              "| t | m (MiB) | p | mediana (ms) | média (ms) | desvio (ms) | mín | máx |",
              "|---|---|---|---|---|---|---|---|"]
    for r in resultados:
        marca = " **←**" if r is melhor else ""
        linhas.append(f"| {r['t']} | {r['m_mib']} | {r['p']} | {r['mediana_ms']:.1f}{marca} | "
                      f"{r['media_ms']:.1f} | {r['desvio_ms']:.1f} | {r['min_ms']:.1f} | {r['max_ms']:.1f} |")
    linhas += ["", f"**Escolhido:** t={melhor['t']}, m={melhor['m_mib']} MiB, p={THREADS} "
               f"(mediana {melhor['mediana_ms']:.1f} ms).", ""]
    caderno.write_text("\n".join(linhas))
    print(f"Tabela gravada em {caderno}")


if __name__ == "__main__":
    main()
