# Session 02: Image security — exercise

> Enunciado copiado do [README da raiz](../../../README.md#session-02-image-security). As secções a partir de **Submission** são para tu preencheres.

> **Nota sobre o Starting point:** esta pasta já existe (tem este README e os ficheiros com os TODO), por isso `cp -r origem destino` criaria uma subpasta a mais. Usa antes:
>
> ```bash
> cp -rn exercises/01-dockerfile/exercise/. exercises/02-image-security/exercise/
> ```
>
> `-n` não substitui os ficheiros que já cá estão: nos que dizem "cola aqui o teu ... do exercício anterior", junta tu o conteúdo.


## Exercise (individual)

Folder: `exercises/02-image-security/exercise/`

**Goal.** Make your three images run without root, carry no secrets and have no fixable critical vulnerabilities.

**Starting point.** Your exercise 01, or its reference solution:

```bash
cp -r exercises/01-dockerfile/exercise exercises/02-image-security/exercise
# or: cp -r solutions/01-dockerfile exercises/02-image-security/exercise
```

**Tasks.**

1. Make vote, result and worker run as a non-root user, given by its numeric UID in `USER`. Show it with `docker run --rm <image> id` for vote and result, and with `docker image inspect --format '{{.Config.User}}' <image>` for worker (a distroless image has no `id` command).
2. Extend each `.dockerignore` to leave out `.env`, `.git`, `*.pem` and `*.key`. Prove it: create a `result/.env` with a fake value, build result, and show that the file is not in the image.
3. Build result once with `FROM node:20` and save the Trivy report as `trivy-before.txt`. Change the base image and save the new report as `trivy-after.txt`. Use `--severity CRITICAL,HIGH --ignore-unfixed` for both. The final report has no `CRITICAL`.
4. Scan the final vote and worker images the same way and save the reports as `trivy-vote.txt` and `trivy-worker.txt`. Neither has a `CRITICAL`.
5. Write the Trivy version and the date of the scans in the README.

**Deliverables.**

- `vote/`, `result/`, `worker/` with the updated Dockerfiles and `.dockerignore` files.
- `trivy-before.txt`, `trivy-after.txt`, `trivy-vote.txt`, `trivy-worker.txt`.
- `README.md` with the output of task 1, the proof of task 2, and the version and date of task 5.

**Done when.** No image runs as root, the `.env` is not in the result image, none of the final reports has a `CRITICAL`, and the Trivy version is stated. The reports you submit are what counts: a vulnerability published after your submission does not count against you.

---

# Submission

Aplicação: a voting app (vote, result, worker).

## Files

| File | What it is |
|------|------------|
| `vote/Dockerfile` | Imagem do vote (`python:3.14-slim`) com o utilizador `app` (UID 10001) e `USER 10001`. |
| `vote/.dockerignore` | Exclui `.git`, `.env`, `.env.*` (exceto `.env.example`), `*.pem`, `*.key` e lixo de Python/Node/editores. |
| `result/Dockerfile` | Multi-stage Next.js. A base é o build-arg `NODE_IMAGE` (por defeito `node:22-alpine`, para o "antes" `node:20`). O stage final remove npm/yarn/corepack e corre com `USER 1000`. |
| `result/.dockerignore` | Igual ao do vote. |
| `worker/Dockerfile` | Multi-stage Go: binário estático em `gcr.io/distroless/static-debian13:nonroot` com `USER 65532`. |
| `worker/.dockerignore` | Igual ao do vote. |
| `trivy-before.txt` | Trivy do result com `FROM node:20`. |
| `trivy-after.txt` | Trivy do result final (`node:22-alpine`, sem npm). |
| `trivy-vote.txt` | Trivy do vote final. |
| `trivy-worker.txt` | Trivy do worker final. |

## Commands

```bash
E=exercises/02-image-security/exercise

# Código das aplicações (o vote e o result vêm do exercício 01, o worker de app/worker)
cp -rn exercises/01-dockerfile/exercise/vote/.   $E/vote/
cp -rn exercises/01-dockerfile/exercise/result/. $E/result/
cp -rn app/worker/.                              $E/worker/

# Tarefa 2: segredo falso que NÃO pode entrar na imagem (result/.env está no .gitignore)
echo "PGPASSWORD=fake-secret-123" > $E/result/.env

# Builds
docker build -t vote:2.0 --build-arg APP_VERSION=2.0 $E/vote
docker build -t worker:2.0 $E/worker
docker build -t result:before --build-arg NODE_IMAGE=node:20 $E/result
docker build -t result:2.0 $E/result

# Tarefa 1: utilizador não-root
docker run --rm vote:2.0 id
docker run --rm result:2.0 id
docker image inspect --format '{{.Config.User}}' worker:2.0

# Tarefa 2: o .env não está na imagem
docker run --rm result:2.0 ls -la
docker run --rm result:2.0 sh -c 'test -e /app/.env && echo "ENCONTRADO" || echo ".env não existe na imagem"'

# Tarefas 3 e 4: Trivy
trivy image --severity CRITICAL,HIGH --ignore-unfixed result:before > $E/trivy-before.txt
trivy image --severity CRITICAL,HIGH --ignore-unfixed result:2.0    > $E/trivy-after.txt
trivy image --severity CRITICAL,HIGH --ignore-unfixed vote:2.0      > $E/trivy-vote.txt
trivy image --severity CRITICAL,HIGH --ignore-unfixed worker:2.0    > $E/trivy-worker.txt

# Tarefa 5
trivy --version
```

## Evidence

### Tarefa 1: não-root

```text
$ docker run --rm vote:2.0 id
uid=10001(app) gid=10001(app) groups=10001(app)

$ docker run --rm result:2.0 id
uid=1000(node) gid=1000(node) groups=1000(node),1000(node)

$ docker image inspect --format '{{.Config.User}}' worker:2.0
65532
```

### Tarefa 2: o `.env` não entra na imagem

```text
$ cat exercises/02-image-security/exercise/result/.env
PGPASSWORD=fake-secret-123

$ docker run --rm result:2.0 ls -la
total 32
drwxr-xr-x    1 root     root          4096 Dec  2 20:12 .
drwxr-xr-x    1 root     root          4096 Dec  2 20:20 ..
drwxr-xr-x    1 root     root          4096 Dec  2 20:12 .next
drwxr-xr-x   28 root     root          4096 Dec  2 20:12 node_modules
-rw-r--r--    1 root     root          1258 Dec  2 20:12 package.json
drwxr-xr-x    2 root     root          4096 Dec  2 19:46 public
-rw-r--r--    1 root     root          7638 Dec  2 20:12 server.js

$ docker run --rm result:2.0 sh -c 'test -e /app/.env && echo "ENCONTRADO" || echo ".env não existe na imagem"'
.env não existe na imagem
```

### Tarefas 3 e 4: Trivy (`--severity CRITICAL,HIGH --ignore-unfixed`)

| Relatório | Imagem | Resultado |
|-----------|--------|-----------|
| `trivy-before.txt` | result com `node:20` | SO (debian): 1402 (HIGH 1348, **CRITICAL 54**); Node.js: 31 (HIGH 29, **CRITICAL 2**) |
| `trivy-after.txt` | result com `node:22-alpine`, sem npm | SO (alpine): 7 (HIGH 7, **CRITICAL 0**); Node.js: nenhuma |
| `trivy-vote.txt` | vote final | SO (debian): 1 (HIGH 1, **CRITICAL 0**); Python: 5 (HIGH 5, **CRITICAL 0**) |
| `trivy-worker.txt` | worker final | 0 vulnerabilidades (SO e binário Go) |

Com `node:22-alpine` ainda ficava um CRITICAL (`cross-spawn` 7.0.6, CVE-2026-137199) em
`usr/local/lib/node_modules/npm/`, ou seja, no npm que já vem dentro da imagem base. A app não
precisa do npm para correr (`node server.js`), por isso o stage final apaga npm, npx, corepack e yarn.

### Tarefa 5: versão e data

```text
$ trivy --version
Version: 0.76.2
Vulnerability DB:
  Version: 2
  UpdatedAt: 2026-12-02 19:16:36 UTC
```

Data dos scans: **2026-12-02**.

## AI usage

Usei o Claude Code (Claude Opus 5.5) para copiar o código das aplicações, escrever os Dockerfiles e os `.dockerignore`, correr os builds, as provas e os scans do Trivy, e preencher este README.

O que verifiquei e mudei: com `node:22-alpine` o relatório do result ainda tinha um CRITICAL (`cross-spawn`). Vimos no JSON do Trivy que o pacote estava no npm da imagem base e não no código da app, por isso o stage final passou a apagar o npm, o yarn e o corepack. Confirmei que a app continua a arrancar (`node server.js`) e voltei a correr o scan. Revi os outputs de `id`, do `inspect` e do `.env` antes de os colar aqui.
