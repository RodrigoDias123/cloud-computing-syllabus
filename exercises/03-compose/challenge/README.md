# Session 03: Docker Compose — challenge

## Challenge (optional)

Folder: `exercises/03-compose/challenge/`

**Goal.** Put a reverse proxy in front of the scaled vote service and watch it spread the load.

**Tasks.**

1. Add an `nginx` service that is the only one publishing a port, and that forwards to `vote:8080`. Remove the published port from vote.
2. Scale vote to 3 and send traffic with the load generator in `app/seed/`, from your machine to the port nginx publishes (see `app/seed/README.md`).
3. Count how many requests each vote container answered (`docker compose logs vote`) and explain the result. Then find out how nginx resolves `vote` and what happens to that when you scale from 3 to 5 while nginx is running.

**Deliverables.** `compose.yaml`, the nginx configuration, and a `README.md` with the counts and the explanation.

---

# Submission

## Files

| File | What it is |
|------|------------|
| `compose.yaml` | O Compose do exercício 03 com um serviço `nginx` a mais. O nginx é o único que publica uma porta (`8088:80`); o vote deixou de ter `ports:`. O vote, o result e o worker são construídos a partir de `../exercise/`. |
| `nginx/nginx.conf` | `server` na porta 80 com `proxy_pass http://vote:8080`. Montado em `/etc/nginx/conf.d/default.conf`. |
| `.env.example` | As variáveis que o `compose.yaml` lê (iguais às do exercício 03). O `.env` verdadeiro não vai para o Git. |

## Commands and outputs

Desta pasta (`exercises/03-compose/challenge`):

```bash
cp .env.example .env
docker compose up -d --build --wait --scale vote=3
```

Só o nginx publica uma porta:

```
$ docker ps --format '{{.Names}} {{.Ports}}' | grep voting-challenge
voting-challenge-nginx-1 0.0.0.0:8088->80/tcp, [::]:8088->80/tcp
voting-challenge-vote-1 8080/tcp
voting-challenge-vote-3 8080/tcp
voting-challenge-vote-2 8080/tcp
voting-challenge-result-1 8080/tcp
voting-challenge-db-1 5432/tcp
voting-challenge-redis-1 6379/tcp
```

O dev container não tem Python, por isso corri o gerador de carga (`app/seed`) num container `python:3.14-slim` com `--network host`, apontado à porta do nginx (a partir da raiz do repositório):

```bash
docker run --rm --network host -v "$PWD/app/seed:/seed:ro" -w /seed python:3.14-slim \
  sh -c 'pip install -q -r requirements.txt && python -m seed votes --url http://localhost:8088/ -a 600 -b 300 -c 30 -q'
```

### Tarefa 2 e 3: 3 réplicas

```
Sending 900 votes to http://localhost:8088/ (form mode, 30 at a time)
             Result
┌─────────────────────┬────────┐
│ Accepted for a      │ 600    │
│ Accepted for b      │ 300    │
│ Time                │ 0.39 s │
│ Requests per second │ 2317   │
└─────────────────────┴────────┘
```

Cada voto aceite escreve `Received vote for ...` no log da réplica que o atendeu:

```
$ docker compose logs vote | grep "Received vote" | cut -d" " -f1 | sort | uniq -c
    300 vote-1
    302 vote-2
    298 vote-3
```

### Como o nginx resolve `vote`

O DNS interno do Docker (`127.0.0.11`) devolve um IP por réplica:

```
$ docker compose exec nginx nslookup vote 127.0.0.11
Name:	vote
Address: 172.19.0.7
Name:	vote
Address: 172.19.0.5
Name:	vote
Address: 172.19.0.8
```

### Tarefa 3: escalar de 3 para 5 com o nginx a correr

```
$ docker compose up -d --wait --scale vote=5
 Container voting-challenge-vote-5  Healthy
 Container voting-challenge-vote-4  Healthy
 ...
```

O nginx não foi recriado (`StartedAt` igual antes e depois: `2026-12-13T20:42:19Z`), e o DNS já devolve 5 IPs. Mesmo assim, 1000 votos novos só chegaram às 3 réplicas antigas:

```
$ docker compose logs --since 2026-12-13T20:42:51Z vote | grep 'Received vote' | cut -d' ' -f1 | sort | uniq -c
    334 vote-1
    333 vote-2
    333 vote-3
```

`vote-4` e `vote-5` estão saudáveis mas receberam 0 pedidos. Depois de recarregar a configuração do nginx:

```
$ docker compose exec nginx nginx -s reload
$ docker compose logs --since 2026-12-13T20:43:04Z vote | grep 'Received vote' | cut -d' ' -f1 | sort | uniq -c
    200 vote-1
    203 vote-2
    204 vote-3
    196 vote-4
    197 vote-5
```

## Explanation

**Distribuição com 3 réplicas.** `proxy_pass http://vote:8080` faz o nginx tratar `vote` como um grupo de servidores, um por cada IP que o DNS devolveu, e usar **round-robin** (um pedido para cada, à vez). Daí os ~300 pedidos por réplica. A diferença de 1 ou 2 pedidos vem de o nginx ter vários processos (`worker_processes auto`, 10 nesta máquina), e cada um ter o seu próprio contador de round-robin.

**Como o nginx resolve `vote`.** Com um nome fixo no `proxy_pass`, o nginx resolve-o **uma única vez, quando arranca** (ou quando recarrega a configuração), com o resolver do sistema, que no Docker é o `127.0.0.11`. Guarda a lista de IPs e nunca mais pergunta ao DNS.

**O que acontece ao escalar de 3 para 5 com o nginx a correr.** O Docker cria `vote-4` e `vote-5` e acrescenta-os ao DNS, mas o nginx continua com a lista antiga de 3 IPs. As réplicas novas ficam paradas: estão saudáveis e consomem recursos, mas não recebem nenhum pedido. O mesmo acontece ao contrário: ao reduzir de 5 para 3, o nginx continuaria a tentar enviar pedidos para IPs que já não existem, até ser recarregado.

**Como corrigir.**
- `nginx -s reload` (ou reiniciar o nginx) depois de cada `--scale`: é o que fiz acima, e as 5 réplicas passaram a receber ~200 pedidos cada.
- Ou resolver o nome em tempo de execução: `resolver 127.0.0.11 valid=10s;` e `set $upstream http://vote:8080; proxy_pass $upstream;`. Com uma variável no `proxy_pass`, o nginx volta a perguntar ao DNS quando a resposta expira, e apanha as réplicas novas sem reload.

No Kubernetes este problema não existe da mesma forma: o Service tem um IP fixo e o kube-proxy atualiza sozinho a lista de Pods por trás dele.

## AI usage

Usei o Claude Code (Claude Opus 5.5) para escrever o `compose.yaml` (a partir do do exercício 03) e o `nginx.conf`, correr o stack, o gerador de carga e as contagens, e escrever este README. Os números são os outputs reais desses comandos.

O que mudou em relação ao que os TODO sugeriam: o dev container não tem Python, por isso o `seed` corre dentro de um container `python:3.14-slim` com `--network host`, em vez de `scripts/setup.sh`. Para contar só os pedidos de cada fase usei `docker compose logs --since <hora>`. Usei a porta 8088 para o nginx, para não chocar com a 8080, que uso para o port-forward do Gateway do exercício 06.
