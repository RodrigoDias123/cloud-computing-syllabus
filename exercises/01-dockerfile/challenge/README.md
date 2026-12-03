# Session 01: Images and the Dockerfile — challenge

> Enunciado copiado do [README da raiz](../../../README.md#session-01-images-and-the-dockerfile). As secções a partir de **Submission** são para tu preencheres.

## Challenge (optional)

Folder: `exercises/01-dockerfile/challenge/`

**Goal.** Find out how small the vote image can get, and what you give up.

**Tasks.**

1. Build vote three ways: on `python:3.14-slim`, on `python:3.14-alpine`, and as a multi-stage build whose final stage is `gcr.io/distroless/python3-debian13` (install the dependencies into a virtual environment in the build stage and copy it).
2. For each, record the image size, the time of a clean build (`--no-cache`), and whether `docker exec -it <container> sh` works.
3. Explain which one you would use in production and why.

**Deliverables.** The three Dockerfiles and a `README.md` with the table and the explanation.

---

# Submission

## Files

- `Dockerfile.slim`: vote sobre `python:3.14-slim` (igual ao exercício).
- `Dockerfile.alpine`: vote sobre `python:3.14-alpine`.
- `Dockerfile.distroless`: multi-stage, venv construído em `debian:13-slim`, stage final `gcr.io/distroless/python3-debian13`.
- `README.md`: este ficheiro.

## Commands and outputs

Imagens base puxadas antes (`docker pull`), para o tempo medir só o build e não o download.

```text
$ for v in slim alpine distroless; do
    s=$(date +%s%N)
    docker build -q --no-cache -t vote:$v -f exercises/01-dockerfile/challenge/Dockerfile.$v app/vote
    echo "$v build: $(( ($(date +%s%N)-s)/1000000 )) ms"
  done
slim build: 5706 ms
alpine build: 6405 ms
distroless build: 14340 ms

$ docker images --format 'table {{.Repository}}:{{.Tag}}\t{{.Size}}'
vote:slim                                    256MB
vote:alpine                                  130MB
vote:distroless                              155MB
python:3.14-slim                             206MB
python:3.14-alpine                           77.7MB
gcr.io/distroless/python3-debian13:latest    103MB

$ docker run -d --name c-slim vote:slim          # idem para alpine e distroless
$ docker exec -it c-slim sh -c 'echo shell ok'
shell ok
$ docker exec -it c-alpine sh -c 'echo shell ok'
shell ok
$ docker exec -it c-distroless sh
OCI runtime exec failed: exec failed: unable to start container process: exec: "sh": executable file not found in $PATH

# As três respondem (pedido feito dentro do namespace de rede de cada contentor):
$ docker run --rm --network container:c-$v vote:slim python -c "import urllib.request as u; print(u.urlopen('http://127.0.0.1:8080/').status)"
slim: 200   alpine: 200   distroless: 200

$ docker run --rm --entrypoint /venv/bin/python vote:distroless -V
Python 3.13.5
$ docker run --rm vote:alpine python -V
Python 3.14.10
```

| Imagem | Base | Tamanho | Build limpo (`--no-cache`) | `docker exec -it … sh` |
|---|---|---|---|---|
| `vote:slim` | `python:3.14-slim` | 256 MB | ~5.7 s | Funciona |
| `vote:alpine` | `python:3.14-alpine` | 130 MB | ~6.4 s | Funciona (`sh` do BusyBox) |
| `vote:distroless` | `gcr.io/distroless/python3-debian13` | 155 MB | ~14.3 s | Não funciona: não há shell |

## Explanation

**Tamanho.** Quase toda a diferença vem da imagem base: as dependências do vote acrescentam ~50 MB em qualquer das três. Alpine é a mais pequena porque usa musl e BusyBox em vez de glibc e coreutils. Distroless fica no meio: não tem shell, nem gestor de pacotes, nem pip, mas traz a glibc e a biblioteca standard do Python do Debian.

**Tempo de build.** Slim e alpine são parecidos: as dependências nativas (`pydantic-core`, `markupsafe`) têm wheels `manylinux` e `musllinux` para cp314, por isso nada é compilado. Se faltasse um wheel musl, alpine precisaria de `gcc`/`musl-dev` e o build seria bem mais lento. Distroless é o mais lento porque o stage de build faz `apt-get install python3 python3-venv` antes do `pip install`.

**Armadilha do distroless.** A `python3-debian13` traz o Python **3.13** do Debian (`/usr/bin/python3`), não o 3.14. Um venv aponta para o interpretador que o criou, por isso criá-lo em `python:3.14-slim` (como sugeria o TODO) dava um venv ligado a `/usr/local/bin/python3.14`, que não existe na imagem final. Construí o venv em `debian:13-slim` com o Python do apt, para os caminhos e a versão coincidirem. A consequência é que esta imagem corre 3.13 e as outras duas 3.14.

**O que se perde.**
- *Alpine:* musl em vez de glibc. Há diferenças subtis (DNS, locale, desempenho do alocador) e o risco de builds lentos ou partidos quando um pacote não tem wheel musl.
- *Distroless:* não há shell para depurar (`docker exec … sh` falha). É preciso `kubectl debug` com um contentor efémero ou a tag `:debug`, que inclui BusyBox. O `CMD` tem de estar em forma exec e a versão do Python é imposta pelo Debian.

**Em produção usaria distroless.** A superfície de ataque é a menor: sem shell, sem gestor de pacotes e sem pip, um atacante que consiga executar código tem muito menos ferramentas à mão, e há menos pacotes a gerar CVEs no scanner. Continua em glibc/Debian, o que evita as surpresas do musl, e mesmo assim fica 100 MB abaixo da slim. Os 25 MB a mais que a alpine são um preço baixo por isso. A falta de shell resolve-se com ferramentas de debug em vez de a pôr na imagem. Para endurecer mais, trocaria para a tag `:nonroot`, porque a `latest` corre como root (ver exercício 02).

## AI usage

Usei o Claude Code (Claude) para escrever os três Dockerfiles, correr os builds, medir tamanhos e tempos e redigir este README. Os números da tabela são os outputs reais desses comandos nesta máquina. Ao rever, corrigi o stage de build do distroless: em vez de `python:3.14-slim` (sugerido no TODO), uso `debian:13-slim`, porque a versão do Python tem de coincidir com a da imagem distroless.
