# Session 05: Kubernetes II, configuration, probes and storage — exercise

> Enunciado copiado do [README da raiz](../../../README.md#session-05-kubernetes-ii-configuration-probes-and-storage). As secções a partir de **Submission** são para tu preencheres.

> **Nota sobre o Starting point:** esta pasta já existe (tem este README e os ficheiros com os TODO), por isso `cp -r origem destino` criaria uma subpasta a mais. Usa antes:
>
> ```bash
> cp -rn exercises/04-k8s-basics/exercise/. exercises/05-k8s-config/exercise/
> ```
>
> `-n` não substitui os ficheiros que já cá estão: nos que dizem "cola aqui o teu ... do exercício anterior", junta tu o conteúdo.


## Exercise (individual)

Folder: `exercises/05-k8s-config/exercise/`

**Goal.** Run the whole voting app in the cluster, configured from outside the images, with the votes kept when the database Pod is replaced.

**Starting point.** The `lab` cluster with `local-path` as the default StorageClass and the Redis of the tutorial running, and your exercise 04:

```bash
cp -r exercises/04-k8s-basics/exercise exercises/05-k8s-config/exercise
# or: cp -r solutions/04-k8s-basics exercises/05-k8s-config/exercise
```

Build `worker:1.0` and load it into the cluster (`./scripts/load-images.sh lab worker:1.0`).

**Tasks.**

1. Create a ConfigMap with the configuration of vote, result and worker (`REDIS_HOST`, `PGHOST`, `PGDATABASE`, `PGUSER`, and the two vote options) and a Secret with `PGPASSWORD` (Redis already has its own). No credential goes in the ConfigMap.
2. Give vote and result a readiness probe and a liveness probe on port 8080, and requests and limits. Use the health endpoints both services provide, `/healthz` and `/readyz` (see `app/README.md`).
3. Run PostgreSQL in a Deployment with 1 replica and the `Recreate` strategy, its password from the Secret, its data on a PVC (mounted at `/var/lib/postgresql`) and a Service called `db`.
4. Run worker in a Deployment with its configuration from the ConfigMap and the Secrets, and requests and limits.
5. Prove persistence: cast votes on vote (`kubectl port-forward service/vote 5000:8080`), see them on result (`kubectl port-forward service/result 5001:8080`), delete the PostgreSQL Pod, and show that result still has the votes once the new Pod is ready.

**Deliverables.**

- The manifests in `k8s/` (`kubectl apply -f k8s/` creates everything except Redis).
- `README.md` with the commands and outputs of task 5.

**Done when.** A vote cast on vote appears on result, no credential is in a ConfigMap, the probes and limits are set, and the votes survive the deletion of the PostgreSQL Pod. Live check: task 5.

---


# Submission

Aplicação: a voting app completa (vote, result, worker, Redis e PostgreSQL) no cluster `lab` (minikube, 2 nós).

## Files

| File | What it is |
|------|------------|
| `k8s/config.yaml` | ConfigMap `voting` com a configuração de vote, result e worker: `REDIS_HOST`, `PGHOST`, `PGDATABASE`, `PGUSER`, `OPTION_A` e `OPTION_B`. Sem credenciais. |
| `k8s/db.yaml` | PVC `db-data` (1Gi, `local-path`), Deployment `db` (PostgreSQL 18, 1 réplica, estratégia `Recreate`, password do Secret `db`, dados montados em `/var/lib/postgresql`, readiness `pg_isready`, requests e limits) e Service `db` (5432). |
| `k8s/vote.yaml` | Deployment `vote` (3 réplicas de `vote:1.0`) com a configuração do ConfigMap, `REDIS_PASSWORD` do Secret `redis`, readiness `/readyz` e liveness `/healthz` na 8080, requests e limits. Service `vote` (8080). |
| `k8s/result.yaml` | Deployment `result` (1 réplica de `result:1.0`) com a configuração do ConfigMap, `PGPASSWORD` do Secret `db`, readiness `/readyz` e liveness `/healthz` na 8080, requests e limits. Service `result` (8080). |
| `k8s/worker.yaml` | Deployment `worker` (1 réplica de `worker:1.0`) com a configuração do ConfigMap, `REDIS_PASSWORD` e `PGPASSWORD` dos Secrets, requests e limits. Sem Service (não abre portas). |
| `redis.yaml` | Redis do tutorial da sessão 05 (fica fora de `k8s/`, como pede o enunciado). |
| `storage.sh` | Script do tutorial que torna a `local-path` a StorageClass por omissão. |
| `vote/`, `result/`, `worker/` | Código e Dockerfiles copiados do exercício 04. |

Os dois Secrets (`redis` e `db`) não estão em nenhum ficheiro: são criados com `kubectl create secret`, para nenhuma password ficar no Git.

## Commands

Todos a partir da raiz do repositório:

```bash
E=exercises/05-k8s-config/exercise

# Cluster e StorageClass (tutorial)
minikube start -p lab
kubectl config use-context lab
$E/storage.sh lab

# Redis (tutorial)
kubectl create secret generic redis --from-literal=password=<password-do-redis>
kubectl apply -f $E/redis.yaml

# worker:1.0 no cluster
docker build -t worker:1.0 $E/worker
./scripts/load-images.sh lab worker:1.0

# Secret do PostgreSQL (tarefa 1)
kubectl create secret generic db --from-literal=PGPASSWORD=<password-do-postgres>

# Tarefas 1 a 4: ConfigMap, PostgreSQL, vote, result e worker
kubectl apply -f $E/k8s/
kubectl get pods,svc,pvc

# Tarefa 5: persistência (cada port-forward num terminal à parte)
kubectl port-forward service/vote 5000:8080
kubectl port-forward service/result 5001:8080

for v in a a a b b; do curl -s -X POST localhost:5000/api/votes -H "Content-Type: application/json" -d "{\"vote\":\"$v\"}"; echo; done
curl -s localhost:5001/api/results
kubectl delete pod -l app=db
kubectl wait --for=condition=Ready pod -l app=db --timeout=120s
curl -s localhost:5001/api/results
```

## Evidence

### Tarefa 5: os votos sobrevivem à substituição do Pod do PostgreSQL

Com os dois `port-forward` ativos. Antes de votar, o result está a zeros:

```
$ curl -s localhost:5001/api/results
{"a":0,"b":0,"total":0}
```

Cinco votos no vote, 3 em Cats (`a`) e 2 em Dogs (`b`). Cada pedido sem cookie conta como um votante novo:

```
$ for v in a a a b b; do curl -s -X POST localhost:5000/api/votes -H "Content-Type: application/json" -d "{\"vote\":\"$v\"}"; echo; done
{"voter_id":"cf2f6845966f495d","vote":"a"}
{"voter_id":"8bc5dae9ddbbf940","vote":"a"}
{"voter_id":"733e633e0369abd2","vote":"a"}
{"voter_id":"9083a3cc17f3ebd1","vote":"b"}
{"voter_id":"7f6058579db70ecc","vote":"b"}
```

O worker passa-os do Redis para o PostgreSQL:

```
$ kubectl logs deploy/worker --tail=5
{"time":"2026-12-09T15:42:04.008536138Z","level":"INFO","msg":"vote saved","voter_id":"cf2f6845966f495d","vote":"a"}
{"time":"2026-12-09T15:42:04.013524305Z","level":"INFO","msg":"vote saved","voter_id":"8bc5dae9ddbbf940","vote":"a"}
{"time":"2026-12-09T15:42:04.021167055Z","level":"INFO","msg":"vote saved","voter_id":"733e633e0369abd2","vote":"a"}
{"time":"2026-12-09T15:42:04.027611263Z","level":"INFO","msg":"vote saved","voter_id":"9083a3cc17f3ebd1","vote":"b"}
{"time":"2026-12-09T15:42:04.03306993Z","level":"INFO","msg":"vote saved","voter_id":"7f6058579db70ecc","vote":"b"}
```

E o result mostra-os:

```
$ curl -s localhost:5001/api/results
{"a":3,"b":2,"total":5}
```

Apago o Pod do PostgreSQL e espero pelo novo:

```
$ kubectl get pods -l app=db
NAME                 READY   STATUS    RESTARTS   AGE
db-755b48689-w5244   1/1     Running   0          14m
$ kubectl delete pod -l app=db
pod "db-755b48689-w5244" deleted from default namespace
$ kubectl wait --for=condition=Ready pod -l app=db --timeout=120s
pod/db-755b48689-2vvvj condition met
$ kubectl get pods -l app=db
NAME                 READY   STATUS    RESTARTS   AGE
db-755b48689-2vvvj   1/1     Running   0          1s
```

O Pod novo (`db-755b48689-2vvvj`) tem outro nome, mas o result continua com os mesmos votos:

```
$ curl -s localhost:5001/api/results
{"a":3,"b":2,"total":5}
```

Os votos sobrevivem porque estão no PVC `db-data`, e não no Pod. O Pod novo montou o mesmo volume em `/var/lib/postgresql`:

```
$ kubectl get pvc db-data
NAME      STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
db-data   Bound    pvc-361e4531-3daf-448a-9179-7f98d8faed54   1Gi        RWO            local-path     <unset>                 14m
```

### Tarefas 1 a 4: verificação

Nenhuma credencial no ConfigMap (as passwords estão nos Secrets `redis` e `db`):

```
$ kubectl get configmap voting -o jsonpath='{.data}'
{"OPTION_A":"Cats","OPTION_B":"Dogs","PGDATABASE":"votes","PGHOST":"db","PGUSER":"postgres","REDIS_HOST":"redis"}
```

Probes, requests e limits de cada Deployment:

```
$ kubectl get deploy -o custom-columns='NAME:.metadata.name,READINESS:...readinessProbe.httpGet.path,LIVENESS:...livenessProbe.httpGet.path,REQ_CPU:...,REQ_MEM:...,LIM_MEM:...'
NAME     READINESS   LIVENESS   REQ_CPU   REQ_MEM   LIM_MEM
db       <none>      <none>     100m      128Mi     256Mi
redis    <none>      <none>     50m       64Mi      128Mi
result   /readyz     /healthz   50m       128Mi     256Mi
vote     /readyz     /healthz   50m       64Mi      128Mi
worker   <none>      <none>     50m       32Mi      64Mi
```

O `db` e o `redis` aparecem com `<none>` porque as probes deles não são HTTP: o `db` usa `pg_isready` (exec) e TCP, e o `redis` usa `redis-cli ping` (exec) e TCP.

### Problema encontrado: `enableServiceLinks: false`

Ao aplicar o vote novo, o Pod ficou em `CrashLoopBackOff`:

```
vote: invalid configuration: REDIS_PORT input should be a valid integer, unable to parse string as an integer
```

O Kubernetes injeta em cada Pod variáveis com o endereço dos Services que já existem no namespace. Com um Service chamado `redis`, o Pod recebe `REDIS_PORT=tcp://10.106.14.179:6379`, e o vote espera só o número da porta. A solução foi pôr `enableServiceLinks: false` no vote, no result e no worker. Os três chegam aos outros serviços pelo nome DNS (`REDIS_HOST: redis`, `PGHOST: db`), por isso não precisam dessas variáveis.

## AI usage

Usei o Claude Code (Claude Opus 5.5) para:

- dividir o enunciado em passos e verificar o estado do cluster em cada um (StorageClass, Redis, imagem do worker nos dois nós, Secrets);
- diagnosticar o `CrashLoopBackOff` do vote a partir dos logs do Pod;

O que verifiquei e mudei:

- Os Secrets foram criados por mim com `kubectl create secret`, e as passwords não estão em nenhum ficheiro. No README só aparecem como `<password-...>`.
- Mudei a porta dos Services do vote e do result de 80 (exercício 04) para 8080, para os comandos `port-forward ... 5000:8080` do enunciado funcionarem tal como estão.
- O `enableServiceLinks: false` foi a correção do `CrashLoopBackOff` descrito acima. Confirmei nos logs a causa (`REDIS_PORT` com `tcp://...`) antes de mudar os manifestos.
- Confirmei com `kubectl diff -f k8s/` que o cluster ficou igual aos ficheiros, e que `kubectl apply -f k8s/` cria tudo exceto o Redis.
