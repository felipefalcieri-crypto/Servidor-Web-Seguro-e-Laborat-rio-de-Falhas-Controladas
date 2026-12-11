# Etapa 6 — Login com Argon2id

- **Data / hora início:** 2026-12-11
- **Autor(es):** Felipe Macedo
- **Máquina:** Felipe — Windows 11 + WSL 2 (Ubuntu), Docker Desktop
- **Ficha:** 07 — Argon2id ~350 ms · memória máx. 192 MiB · 2 threads

## Hipótese (escrita ANTES de executar)

Com p=2 e m ≤ 192 MiB, existe uma combinação (t, m) cuja mediana fica perto de 350 ms neste hardware. O login no app levará esse tempo e a mesma senha gerará hashes diferentes por causa do sal.

## Comandos executados

```bash
python3 app/benchmark_argon2.py                      # grade completa, 20 execuções por combinação (no WSL)
cat app/argon2_params.json
docker compose -f servidor/docker-compose.yml exec app python benchmark_argon2.py --prever 7 128   # dentro do contêiner
# cadastro e login de "ana" pelo navegador; depois login isolado via curl
docker compose -f servidor/docker-compose.yml logs app | grep -E "cadastro|login"
docker compose -f servidor/docker-compose.yml exec app python -c "import sqlite3;[print(n,h) for n,h in sqlite3.connect('/dados/app.db').execute('select nome,hash from usuarios')]"
docker compose -f servidor/docker-compose.yml exec app python -c "from argon2 import PasswordHasher as P;p=P(time_cost=7,memory_cost=131072,parallelism=2);print(p.hash('mesma-senha-123'));print(p.hash('mesma-senha-123'))"
```

## Evidência

### Benchmark (tabela completa em `etapa-06-argon2-medicoes.md`)

```
Escolhido: t=7 m=128 MiB p=2 → mediana 353.3 ms (meta 350 ms)
```

### Confirmação dentro do contêiner (ambiente real do app)

```
t=7 m=128 MiB p=2: mediana 347.0 ms (média 353.8 ± 40.9)
```

### Tempos de login registrados pelo app

```
2026-12-11 16:57:47,957 INFO cadastro usuario=ana
2026-12-11 16:57:58,637 INFO login usuario=ana ok=True argon2_ms=523.8
2026-12-11 16:57:58,684 INFO login usuario=ana ok=True argon2_ms=525.9
2026-12-11 17:03:32,052 INFO login usuario=ana ok=True argon2_ms=392.9
```

### Formato do hash armazenado e efeito do sal

```
$ ... select nome,hash from usuarios
ana $argon2id$v=19$m=131072,t=7,p=2$Z9d45kiGQI8vDYyZT5tctg$YUpfCq2cOY7FuPIqRo6hpe4JzT4kTZzAhvQ+TFs2hG0

$ ... p.hash('mesma-senha-123') duas vezes
$argon2id$v=19$m=131072,t=7,p=2$E4+JocC2KcSKHuqz2rdm/A$fq9gME6E+ZdBDZXQN7443wiJ7UVcHHqwztuVOg2CL2w
$argon2id$v=19$m=131072,t=7,p=2$pB1Bdj+/o5cIM3L8/N7ZBA$BVzCFCHTTO36YF6vJGFBgXw6Ycr7PAytzIRjLy9tl5U

Formato: $argon2id$v=19$m=<memória KiB>,t=<iterações>,p=<threads>$<sal base64, 16 bytes>$<hash base64, 32 bytes>
```

## Conclusão

- A hipótese se confirmou? (x) sim ( ) parcialmente ( ) não
- Por quê: a combinação t=7, m=128 MiB, p=2 teve mediana de 353,3 ms no WSL e 347,0 ms dentro do contêiner, ambas a menos de 1% da meta de 350 ms, com memória abaixo do limite de 192 MiB e as 2 threads exigidas. O hash guarda algoritmo, versão, parâmetros e sal no próprio texto (`$argon2id$v=19$m=131072,t=7,p=2$...`), e a mesma senha gera hashes diferentes por causa do sal aleatório de 16 bytes.
- Observações:
  - O login isolado levou 392,9 ms, dentro da variação medida (desvio-padrão de ±40,9 ms).
  - Os dois logins de ~525 ms ocorreram simultaneamente (47 ms de diferença, formulário enviado duas vezes pelo navegador) e disputaram CPU nos dois workers do app. Isso mostra que o custo do Argon2id cresce sob carga, o que também limita ataques de força bruta pelo próprio site, mas exige dimensionar o número de workers.
  - Com mais de uma combinação perto da meta, a preferência é pela de maior memória, que encarece ataques com GPU/ASIC. Aqui, 128 MiB foi a mais próxima dos 350 ms.