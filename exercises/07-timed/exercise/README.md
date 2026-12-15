# Session 07: Kubernetes IV, scheduling, RBAC and securityContext — exercise

> Enunciado copiado do [README da raiz](../../../README.md#session-07-kubernetes-iv-scheduling-rbac-and-securitycontext). As secções a partir de **Submission** são para tu preencheres.

## Exercise (individual, timed)

Folder: `exercises/07-timed/exercise/`

**Goal.** Solve Kubernetes tasks from sessions 04 to 06 in a limited time, with only the documentation.

**Format.**

- 8 tasks in the namespace `timed`, in 60 minutes, on the `lab` cluster.
- Topics: Deployments, Services, rolling update and rollback, ConfigMaps and Secrets, probes and limits, PVCs, HTTPRoutes, NetworkPolicies.
- The only help allowed is the documentation at https://kubernetes.io/docs/. No AI, no notes, no earlier exercises.
- The trainer publishes the tasks at the start of the session, in `sessions/07-scheduling-rbac/timed-exercise.md`. Sync your fork to get them.

At the end of the 60 minutes, the trainer runs a verification script on your machine and records the result. Then commit its output as `exercises/07-timed/exercise/result.txt`. The recorded result is what counts.

**Done when.** 7 or 8 tasks are correct for a 2; 4 to 6 for a 1; fewer than 4 for a 0.

If you miss the session, you do the exercise at another time agreed with the trainer, with the same tasks and the same time.

---

# Submission

> **Como foi feito.** Faltei à sessão 07 e não fiz a prova cronometrada. O formador disse-me que não ia dar um enunciado, que fizesse o tutorial e seguisse os objetivos do exercício a partir dele, e autorizou o uso de IA. As 8 tarefas abaixo foram definidas por nós, uma por cada tema do enunciado. **Não são as tarefas oficiais, não houve limite de 60 minutos e não há `result.txt`**, porque esse ficheiro sai do script de verificação do formador.

Aplicação: um nginx (`web`) e um Redis no namespace `timed` do cluster `lab`.

## Files

| File | What it is |
|------|------------|
| `k8s/01-config.yaml` | ConfigMap `web`: o endereço do Redis e a página do nginx. |
| `k8s/02-web.yaml` | Deployment `web` (3 réplicas de `nginx:1.30.6-alpine`, configuração, probes, requests e limits) e Service ClusterIP `web`. |
| `k8s/03-redis.yaml` | PVC `redis-data`, Deployment `redis` (`Recreate`, dados no PVC, password do Secret) e Service `redis`. |
| `k8s/04-httproute.yaml` | HTTPRoute `web.localhost` → Service `web`, pelo Gateway `timed`. |
| `k8s/05-netpol.yaml` | NetworkPolicies: nega toda a entrada, e abre só Gateway → web e web → redis. |
| `check.sh` | Verificação própria das 8 tarefas. Não é o script do formador. |
| `tutorial.md` | Registo do tutorial da sessão 07 (scheduling, drain, RBAC e securityContext). |
| `scheduling.yaml`, `rbac.yaml`, `security-context.yaml` | Cópias dos ficheiros do tutorial. |

## Commands

A partir da raiz do repositório:

```bash
E=exercises/07-timed/exercise
minikube start -p lab
./scripts/07-prepare.sh lab

# Secret (a password não está em nenhum ficheiro) e manifestos
kubectl create secret generic redis -n timed --from-literal=password=<password>
kubectl apply -n timed -f $E/k8s/
kubectl rollout status -n timed deployment/web

# Tarefa 3: update e rollback
kubectl set image -n timed deployment/web nginx=nginx:1.31.8-alpine
kubectl annotate -n timed deployment/web kubernetes.io/change-cause="update para nginx 1.31.8" --overwrite
kubectl rollout status -n timed deployment/web
kubectl rollout undo -n timed deployment/web
kubectl rollout history -n timed deployment/web

# Verificação
./$E/check.sh
```

## Evidence

| # | Tema | Tarefa |
|---|------|--------|
| 1 | Deployments | `web` com 3 réplicas |
| 2 | Services | ClusterIP `web` na porta 80 |
| 3 | Rolling update e rollback | nginx `1.30.6` → `1.31.8` → `1.30.6` |
| 4 | ConfigMaps e Secrets | Configuração no ConfigMap `web`, password no Secret `redis` |
| 5 | Probes e limits | Readiness e liveness HTTP, requests e limits |
| 6 | PVCs | Os dados do Redis sobrevivem à substituição do Pod |
| 7 | HTTPRoutes | `web.localhost` pelo Gateway `timed` |
| 8 | NetworkPolicies | Nega tudo, abre só dois caminhos |

```
$ ./exercises/07-timed/exercise/check.sh
ok    1 Deployment: réplicas prontas (3)
ok    2 Service: endpoints (3)
ok    3 Rollback: imagem atual (nginx:1.30.6-alpine)
ok    3 Rollback: revisões no histórico (2)
ok    4 ConfigMap: variável no Pod (redis)
ok    4 Secret: password presente no Pod (sim)
ok    5 Probes: readiness e liveness (//)
ok    5 Limits: memória (64Mi)
ok    6 PVC: o Pod do Redis foi substituído (sim)
ok    6 PVC: o valor sobreviveu (v31634)
ok    7 HTTPRoute: web.localhost pelo Gateway (rc=0)
ok    8 NetworkPolicy: web chega ao redis (sim)
ok    8 NetworkPolicy: outro Pod não chega ao redis (rc=28)
ok    8 NetworkPolicy: outro Pod não chega ao web (rc=28)
14 de 14 verificações certas
```

`rc` é o código de saída do `curl`: `0` é sucesso e `28` é timeout, ou seja, a ligação foi bloqueada. `//` são os dois caminhos das probes (`/` e `/`).

Tarefa 3:

```
$ kubectl rollout history -n timed deployment/web
deployment.apps/web
REVISION  CHANGE-CAUSE
2         update para nginx 1.31.8
3         nginx 1.30.6
```

A revisão 1 não aparece porque o rollback a reutilizou e lhe deu o número 3.
