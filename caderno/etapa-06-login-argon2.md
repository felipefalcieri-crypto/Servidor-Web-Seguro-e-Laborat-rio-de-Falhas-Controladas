# Etapa 6 — Login com Argon2id

- **Data / hora início:** AAAA-MM-DD hh:mm
- **Autor(es):**
- **Máquina:** (hostname / SO)
- **Ficha:** 07 — loja.mercado-cedro.lab

## Hipótese (escrita ANTES de executar)

Com p=2 e m ≤ 192 MiB, existe uma combinação (t, m) cuja mediana fica perto de 350 ms neste hardware. O login no app levará esse tempo (cabeçalho `X-Argon2-ms` / log) e a mesma senha gerará hashes diferentes por causa do sal.

A tabela completa de medições é gerada em `etapa-06-argon2-medicoes.md`.

## Comandos executados

```bash
python3 app/benchmark_argon2.py                 # 20 execuções por combinação
cat app/argon2_params.json
cd servidor && docker compose up -d --build app && cd ..
curl --cacert $RAIZ -D - -o /dev/null https://$D/login -d usuario=ana -d senha=... | grep -i x-argon2
docker compose -f servidor/docker-compose.yml exec app python -c "from argon2 import PasswordHasher as P; p=P(); print(p.hash('x')); print(p.hash('x'))"
```

## Evidência

> Cole a saída relevante ou a captura de tela. Mascare senhas e chaves privadas (ex.: `INT_PASS=****`).

```
(saída)
```

## Conclusão

- A hipótese se confirmou? ( ) sim ( ) parcialmente ( ) não
- Por quê:
