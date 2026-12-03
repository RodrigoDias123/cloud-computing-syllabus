# Session 03: Docker Compose — exercise

> Enunciado copiado do [README da raiz](../../../README.md#session-03-docker-compose). As secções a partir de **Submission** são para tu preencheres.

> **Nota sobre o Starting point:** esta pasta já existe (tem este README e os ficheiros com os TODO), por isso `cp -r origem destino` criaria uma subpasta a mais. Usa antes:
>
> ```bash
> cp -rn exercises/02-image-security/exercise/. exercises/03-compose/exercise/
> ```
>
> `-n` não substitui os ficheiros que já cá estão: nos que dizem "cola aqui o teu ... do exercício anterior", junta tu o conteúdo.


## Exercise (individual)

Folder: `exercises/03-compose/exercise/`

**Goal.** Run the whole voting app with one command, with each service starting only when what it needs is ready.

**Starting point.** Your exercise 02, or its reference solution:

```bash
cp -r exercises/02-image-security/exercise exercises/03-compose/exercise
# or: cp -r solutions/02-image-security exercises/03-compose/exercise
```

**Tasks.**

1. Write `compose.yaml` with the five services: vote, result and worker built from your Dockerfiles, and redis and db from the official images at the versions in `images.txt`. Give the PostgreSQL data a named volume.
2. Put the credentials (PostgreSQL user and password, and a Redis password) in `.env`, outside Git, and list every variable in `.env.example`. Start Redis with the password (`--requirepass`) and pass it to vote and worker.
3. Add a healthcheck to redis, db, vote and result. vote starts when redis is healthy, result when db is healthy, and worker when both are.
4. Make `docker compose up -d --scale vote=3` work. In the README, explain how you solved the ports and how to reach vote and result, and show that requests are answered by different containers (the container ID at the bottom of the page).

**Deliverables.**

- `compose.yaml`, `.env.example`, and the service folders from exercise 02.
- `README.md` with the commands, the output of `docker compose ps` with every service `healthy`, and the answer to task 4.

**Done when.** From a clean clone, `cp .env.example .env` followed by `docker compose up -d --build` starts every service `healthy`, a vote cast on vote appears on result, and `--scale vote=3` runs without errors.

---

# Submission

Aplicação: a voting app do repositório (vote, result, worker, redis, db).

## Files

| File | What it is |
|------|------------|
| `compose.yaml` | Os cinco serviços: vote, result e worker construídos a partir dos Dockerfiles do 02; redis e db das imagens oficiais (`redis:8.8.4-alpine`, `postgres:18.6-alpine`). Volume `db-data` para o PostgreSQL, healthchecks e `depends_on` com `service_healthy`. |
| `.env.example` | Todas as variáveis que o `compose.yaml` lê, com valores de exemplo. O `.env` verdadeiro está no `.gitignore`. |
| `vote/` | Serviço vote (Python/FastAPI) com o Dockerfile do exercício 02. |
| `result/` | Serviço result (Next.js) com o Dockerfile do exercício 02. |
| `worker/` | Serviço worker (Go) com o Dockerfile do exercício 02. |

### Como está montado

- **Credenciais** (tarefa 2): `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB` e `REDIS_PASSWORD` vêm só do `.env`. O compose usa `${VAR:?}`, por isso pára logo com uma mensagem clara se faltar alguma. O db recebe-as como `POSTGRES_*`, e o result e o worker como `PGUSER` / `PGPASSWORD` / `PGDATABASE`. O Redis arranca com `--requirepass "$REDIS_PASSWORD"`, e o vote e o worker recebem a mesma password.
- **Healthchecks** (tarefa 3): redis com `redis-cli ping` (autenticado com `REDISCLI_AUTH`), db com `pg_isready`, vote com `python -c` + `urllib` e result com `node -e` + `fetch`, os dois em `/readyz`. As imagens do vote e do result não têm `curl`, por isso cada uma usa o runtime que já traz. O `/readyz` só responde 200 quando o serviço chega ao Redis / PostgreSQL.
- **Ordem de arranque**: o vote espera que o redis fique `healthy`, o result espera pelo db e o worker pelos dois.

### Tarefa 4: portas com `--scale vote=3`

Uma porta fixa (`"5000:8080"`) não dá para escalar: as três réplicas tentariam publicar a mesma porta da máquina, e a segunda falharia com `port is already allocated`. Por isso o vote publica um **intervalo**, e o Docker dá a cada réplica a primeira porta livre desse intervalo:

- **result**: `5001:8080`, fixa (só há um contentor). Abre-se em <http://localhost:5001>.
- **vote**: `5002-5004:8080`, uma porta por réplica (até 3). Com uma réplica fica em <http://localhost:5002>; com três, em 5002, 5003 e 5004. Para ver a porta de cada réplica: `docker compose ps vote` ou `docker compose port --index 2 vote 8080`.

O intervalo não começa na 5000 de propósito. `5000-5002` inclui a 5001 do result. Como o vote arranca antes do result (o Redis fica `healthy` mais depressa do que o PostgreSQL), uma réplica do vote podia ficar com a 5001, e aí o result já não arrancava. O dev container só faz forward fixo da 5000 e da 5001, mas o VS Code deteta as portas 5002-5004 e faz o forward sozinho (separador **Ports**).

Cada porta dá acesso a uma réplica diferente, e o rodapé da página mostra o container ID de quem respondeu (ver Evidence). Dentro da rede do Compose, o nome `vote` resolve para as três réplicas. Pôr um único ponto de entrada à frente delas é o desafio (nginx).

## Commands

```bash
cd exercises/03-compose/exercise
cp .env.example .env                    # e mudar as passwords
docker compose up -d --build --wait     # espera até tudo estar healthy
docker compose ps

# um voto no vote aparece no result
curl -s localhost:5001/api/results
curl -s -X POST -H 'content-type: application/json' -d '{"vote":"b"}' localhost:5002/api/votes
curl -s localhost:5001/api/results

# escalar o vote
docker compose up -d --scale vote=3 --wait
docker compose ps vote
for p in 5002 5003 5004; do curl -s localhost:$p/ | grep -o 'processed by container ID [0-9a-f]*'; done

# limpar (apaga também o volume da base de dados)
docker compose down -v
```

> No dev container, o Docker corre fora do contentor. Por isso, no terminal do dev container, as portas publicadas respondem em `host.docker.internal` e não em `localhost`. No browser da tua máquina, usa `localhost`.

## Evidence

Docker Compose v5.8.1, a partir de um estado limpo (`docker compose down -v`), em 2026-12-03.

`docker compose up -d --build --wait` e depois `docker compose ps`:

```text
NAME                  IMAGE                  COMMAND                  SERVICE   CREATED          STATUS                    PORTS
voting-app-db-1       postgres:18.6-alpine   "docker-entrypoint.s…"   db        10 seconds ago   Up 10 seconds (healthy)   5432/tcp
voting-app-redis-1    redis:8.8.4-alpine     "docker-entrypoint.s…"   redis     10 seconds ago   Up 10 seconds (healthy)   6379/tcp
voting-app-result-1   voting-app-result      "docker-entrypoint.s…"   result    10 seconds ago   Up 5 seconds (healthy)    0.0.0.0:5001->8080/tcp, [::]:5001->8080/tcp
voting-app-vote-1     voting-app-vote        "uvicorn vote.main:a…"   vote      10 seconds ago   Up 5 seconds (healthy)    0.0.0.0:5002->8080/tcp, [::]:5002->8080/tcp
voting-app-worker-1   voting-app-worker      "/worker"                worker    10 seconds ago   Up 5 seconds
```

O worker não tem healthcheck (o enunciado só o pede para redis, db, vote e result). Está `Up`, e o log mostra `connected` ao postgres e ao redis e depois `processing votes`.

Um voto no vote aparece no result:

```text
$ curl -s localhost:5001/api/results
{"a":0,"b":0,"total":0}
$ curl -s -X POST -H 'content-type: application/json' -d '{"vote":"b"}' localhost:5002/api/votes
{"voter_id":"be84299c33412d06","vote":"b"}
$ curl -s localhost:5001/api/results
{"a":0,"b":1,"total":1}
```

`docker compose up -d --scale vote=3 --wait`, sem erros:

```text
NAME                IMAGE             COMMAND                  SERVICE   CREATED          STATUS                    PORTS
voting-app-vote-1   voting-app-vote   "uvicorn vote.main:a…"   vote      18 seconds ago   Up 12 seconds (healthy)   0.0.0.0:5002->8080/tcp, [::]:5002->8080/tcp
voting-app-vote-2   voting-app-vote   "uvicorn vote.main:a…"   vote      5 seconds ago    Up 5 seconds (healthy)    0.0.0.0:5003->8080/tcp, [::]:5003->8080/tcp
voting-app-vote-3   voting-app-vote   "uvicorn vote.main:a…"   vote      5 seconds ago    Up 5 seconds (healthy)    0.0.0.0:5004->8080/tcp, [::]:5004->8080/tcp
```

O rodapé da página em cada porta mostra um contentor diferente:

```text
5002: processed by container ID 375510c6e069
5003: processed by container ID 08bf9ec09a93
5004: processed by container ID 5d14f818624b
```

## AI usage

Usei o Claude Code (Claude Opus 5.5) para rever o meu primeiro `compose.yaml` e corrigi-lo. A revisão apontou estes problemas:

- faltavam os serviços redis, db e worker e o volume;
- os healthchecks usavam `curl`, que as imagens não têm, e a porta 80 em vez da 8080;
- os intervalos de portas do vote e do result sobrepunham-se;
- os nomes das variáveis no `.env.example` não batiam com os do compose.

Depois, o Claude Code escreveu o `compose.yaml` e o `.env.example` finais, correu a stack do zero para recolher as evidências acima e redigiu esta secção. A escolha do intervalo 5002-5004 para o vote, em vez de começar na 5000, foi dele, pelo motivo explicado na tarefa 4.
