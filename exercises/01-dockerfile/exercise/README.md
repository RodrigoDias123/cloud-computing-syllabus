# Session 01: Images and the Dockerfile — exercise

> Enunciado copiado do [README da raiz](../../../README.md#session-01-images-and-the-dockerfile). As secções a partir de **Submission** são para tu preencheres.

## Exercise (individual)

Folder: `exercises/01-dockerfile/exercise/`

**Goal.** Package the three services you build yourself (vote, result and worker) as container images.

**Starting point.** Copy the source of the three services into your exercise folder:

```bash
mkdir -p exercises/01-dockerfile/exercise
cp -r app/vote app/result app/worker exercises/01-dockerfile/exercise/
```

**Tasks.**

1. Write `vote/Dockerfile`. Install the dependencies (`requirements.txt`) before copying the code. Start the service with uvicorn on port 8080 (`uvicorn vote.main:app`, see `vote/README.md`). Declare `ARG APP_VERSION` and pass it to `ENV APP_VERSION`, so the page shows the version given at build time.
2. Write `result/Dockerfile` as a multi-stage build. Copy `package.json` and `package-lock.json` and run `npm ci` before copying the code, then `npm run build`. The final stage contains only the standalone server that the build writes to `.next/standalone/`, with `.next/static/` and `public/` copied next to it, and sets `PORT=8080` (see `result/README.md`).
3. Write `worker/Dockerfile` as a multi-stage build. The build stage downloads the modules (`go mod download`) before copying the code and builds a static binary (`CGO_ENABLED=0`). The final stage contains only the binary.
4. Write a `.dockerignore` in each service folder that leaves out at least `.git`, `.venv`, `__pycache__`, `node_modules`, `.next` and editor files.
5. Measure and fill this table in the README:

   | Measure | Value |
   |---------|-------|
   | worker image size, single stage (build with the build stage only) | |
   | worker image size, multi-stage | |
   | vote rebuild time after changing `vote/main.py`, code copied before the install | |
   | vote rebuild time after changing `vote/main.py`, code copied after the install | |

6. Build vote with `--build-arg APP_VERSION=1.0`, run it, and request the page.

**Deliverables.**

- `vote/`, `result/` and `worker/`, each with its `Dockerfile` and `.dockerignore`.
- `README.md` with the build commands, the table, and the command and output of the request in task 6.

**Done when.** The three images build from a clean clone with the commands in the README, the final worker image has no Go toolchain, the vote page shows `Version 1.0`, and the table is filled with measured values.

---

# Submission

Aplicação: a voting app do repositório (vote, result e worker), sem alterações ao código.

## Files

| File | What it is |
|------|------------|
| `vote/Dockerfile` | Imagem do vote (Python / FastAPI) num só stage. Instala o `requirements.txt` com `pip` antes de copiar o código, recebe `ARG APP_VERSION` e passa-o para `ENV APP_VERSION`, e arranca com `uvicorn vote.main:app` na porta 8080. |
| `vote/Dockerfile.wrong-order` | O mesmo Dockerfile do vote, mas com o código copiado antes do `pip install`. Serve só para medir o tempo de rebuild da tarefa 5. |
| `vote/.dockerignore` | Deixa fora do build context: `.git`, `.venv`, `__pycache__`, `node_modules`, `.next`, `.env` e os ficheiros de editores. |
| `result/Dockerfile` | Imagem do result (Next.js) em multi-stage. O stage `build` corre `npm ci` antes de copiar o código e depois `npm run build`. O stage final tem só o servidor standalone (`.next/standalone/`), com `.next/static/` e `public/` ao lado, e `PORT=8080`. |
| `result/.dockerignore` | O mesmo que no vote. |
| `worker/Dockerfile` | Imagem do worker (Go) em multi-stage. O stage `build` corre `go mod download` antes de copiar o código e compila um binário estático (`CGO_ENABLED=0`). O stage final (`distroless/static`) tem só o binário. |
| `worker/.dockerignore` | O mesmo que no vote. |
| `README.md` | Este ficheiro: comandos, medições e evidência. |

## Commands

A partir da raiz do repositório:

```bash
# Build das três imagens
docker build -t vote:1.0 --build-arg APP_VERSION=1.0 exercises/01-dockerfile/exercise/vote
docker build -t result:1.0 exercises/01-dockerfile/exercise/result
docker build -t worker:1.0 exercises/01-dockerfile/exercise/worker

# Tarefa 6: correr o vote e pedir a página
docker rm -f vote 2>/dev/null
docker run -d --rm --name vote -p 8080:8080 vote:1.0
curl -i http://localhost:8080/
docker rm -f vote
```

No macOS a porta 5000 costuma estar ocupada pelo AirPlay Receiver, por isso uso a 8080 no host.

## Evidence

### Tarefa 6: página do vote com `APP_VERSION=1.0`

```text
$ curl -i http://localhost:8080/
HTTP/1.1 200 OK
...
        <div id="hostname">Version 1.0, processed by container ID b30da3bb9acd</div>
...
```

### A imagem final do worker não tem a toolchain do Go

```text
$ docker run --rm --entrypoint go worker:1.0 version
docker: Error response from daemon: failed to create task for container: failed to create shim task: OCI runtime create failed: runc create failed: unable to start container process: error during container init: exec: "go": executable file not found in $PATH
```

### Tamanho das imagens

```text
$ docker image ls
vote:1.0      256MB
result:1.0    330MB
worker:1.0    21.3MB
```

### Tarefa 5: medições

| Measure | Value |
|---------|-------|
| worker image size, single stage (build with the build stage only) | 1.67 GB |
| worker image size, multi-stage | 21.3 MB |
| vote rebuild time after changing `vote/main.py`, code copied before the install | ~7.7 s (7.75 / 7.38 / 8.12 s) |
| vote rebuild time after changing `vote/main.py`, code copied after the install | ~0.49 s (0.48 / 0.51 / 0.49 s) |

Como medi (a partir da raiz do repositório):

```bash
# Tamanho do worker: só o stage de build vs. imagem final multi-stage
docker build --target build -t worker:single exercises/01-dockerfile/exercise/worker
docker build -t worker:multi exercises/01-dockerfile/exercise/worker
docker image ls worker

# Tempo de rebuild do vote: um build primeiro para aquecer a cache, depois
# muda-se vote/main.py (um valor diferente em cada build) e mede-se o rebuild.
V=exercises/01-dockerfile/exercise/vote
docker build -t vote:wrong-order -f $V/Dockerfile.wrong-order $V
docker build -t vote:1.0 --build-arg APP_VERSION=1.0 $V

echo "# change $(date +%s%N)" >> $V/vote/main.py
time docker build -t vote:wrong-order -f $V/Dockerfile.wrong-order $V   # código antes do install
echo "# change $(date +%s%N)" >> $V/vote/main.py
time docker build -t vote:1.0 --build-arg APP_VERSION=1.0 $V            # código depois do install

sed -i '/^# change/d' $V/vote/main.py   # repõe o main.py original
```

```text
worker:single  1.67GB
worker:multi   21.3MB

wrong-order run 1: 7.752 s    right-order run 1: 0.475 s
wrong-order run 2: 7.380 s    right-order run 2: 0.505 s
wrong-order run 3: 8.119 s    right-order run 3: 0.492 s
```

O que as medições mostram:

- **Multi-stage no worker:** a imagem final é cerca de 80 vezes mais pequena (1.67 GB para 21.3 MB). Só leva o binário estático, sem a toolchain do Go nem o código-fonte.
- **Ordem das instruções no vote:** com o código copiado antes do `pip install`, qualquer mudança no código invalida a layer da instalação e as dependências são todas reinstaladas (~7.7 s). Com o `requirements.txt` copiado e instalado primeiro, essa layer vem da cache e só a cópia do código é refeita (~0.5 s), cerca de 15 vezes mais rápido.

## AI usage

Usei o Claude Code (Claude Opus 5.5) para:

- rever os Dockerfiles e os `.dockerignore` contra o enunciado e fazer build e testes das três imagens;
- trocar a instalação do vote de `uv` para `pip`, como pede o enunciado;
- criar o `vote/Dockerfile.wrong-order` e fazer as medições da tarefa 5;
- escrever o rascunho deste README.

O que mudei ou decidi eu:

- Na primeira revisão, a IA aceitou o `uv` no vote e sugeriu só referi-lo no README. Eu pedi para usar o `pip`, porque é o que o enunciado pede e é o que vem na imagem `python:3.14-slim`, sem copiar binários de outra imagem.
- As primeiras medições do rebuild com o código antes do install deram ~0.6 s, porque o `main.py` tinha o mesmo conteúdo de um build anterior e tudo veio da cache. Foram descartadas e repetidas com uma alteração diferente em cada build (`# change $(date +%s%N)`), que deu os ~7.7 s da tabela.
- Usei a porta 8080 em vez da 5000 do README da sessão, porque no meu computador a 5000 está ocupada.
- Confirmei que os comandos do README fazem build das três imagens e que a página mostra `Version 1.0`.
