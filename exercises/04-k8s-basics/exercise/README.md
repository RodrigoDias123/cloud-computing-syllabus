# Session 04: Kubernetes I, Pods, Deployments and Services — exercise

> Enunciado copiado do [README da raiz](../../../README.md#session-04-kubernetes-i-pods-deployments-and-services). As secções a partir de **Submission** são para tu preencheres.

## Exercise (individual)

Folder: `exercises/04-k8s-basics/exercise/`

**Goal.** Run the front ends of the voting app in the cluster, update them without stopping them, and go back.

**Starting point.** The `lab` cluster from the tutorial, and your exercise 02:

```bash
cp -r exercises/02-image-security/exercise exercises/04-k8s-basics/exercise
# or: cp -r solutions/02-image-security exercises/04-k8s-basics/exercise
```

Redis and PostgreSQL are not in the cluster yet. vote shows its page and fails only when you vote; result shows an empty page and logs `Waiting for db`. Both are expected until session 05.

**Tasks.**

1. Build `vote:1.0` and `vote:2.0` with `--build-arg APP_VERSION=1.0` and `2.0`, and `result:1.0`. Load them into the cluster with `./scripts/load-images.sh lab vote:1.0 vote:2.0 result:1.0`.
2. Write `k8s/vote.yaml` with a Deployment of 3 replicas of `vote:1.0` and a ClusterIP Service, and `k8s/result.yaml` with a Deployment of 1 replica of `result:1.0` and a ClusterIP Service. Use `imagePullPolicy: IfNotPresent`. Create everything with `kubectl apply -f k8s/`.
3. Show that the vote Service answers, from a temporary Pod that requests `http://vote` and gets the page with `Version 1.0`.
4. Update vote to `2.0`, then roll back to `1.0`. Paste the output of `kubectl rollout history deployment/vote`.
5. In the README, in a few lines: what happens when you delete one of the vote Pods, and which object creates the new one.

**Deliverables.**

- `k8s/vote.yaml`, `k8s/result.yaml`.
- `README.md` with the commands and outputs of tasks 3 and 4, and the answer to task 5.

**Done when.** Every resource is created from the YAML files, the vote Service answers by its DNS name, and the rollout history shows the update and the rollback. Live check: task 3.

---

# Submission

Aplicação: os front ends da voting app (vote e result) no cluster `lab` (minikube).

## Files

| File | What it is |
|------|------------|
| `k8s/vote.yaml` | Deployment `vote` com 3 réplicas de `vote:1.0` (`imagePullPolicy: IfNotPresent`, porta 8080) e Service ClusterIP `vote` (porta 80 → 8080). |
| `k8s/result.yaml` | Deployment `result` com 1 réplica de `result:1.0` (`imagePullPolicy: IfNotPresent`, porta 8080) e Service ClusterIP `result` (porta 80 → 8080). |
| `vote/`, `result/`, `worker/` | Código e Dockerfiles copiados do exercício 02. |

## Commands

Todos a partir da raiz do repositório:

```bash
E=exercises/04-k8s-basics/exercise

# Cluster
minikube start -p lab
kubectl config use-context lab

# Tarefa 1: imagens
docker build -t vote:1.0   --build-arg APP_VERSION=1.0 $E/vote
docker build -t vote:2.0   --build-arg APP_VERSION=2.0 $E/vote
docker build -t result:1.0 $E/result
./scripts/load-images.sh lab vote:1.0 vote:2.0 result:1.0

# Tarefa 2: criar tudo a partir dos YAML
kubectl apply -f $E/k8s/
kubectl get pods,deployments,replicasets,services -o wide

# Tarefa 3: o Service vote responde pelo nome DNS
kubectl run tmp --rm -i --restart=Never --quiet --image=curlimages/curl:8.23.0 -- curl -s http://vote | grep -i version

# Tarefa 4: update e rollback
kubectl set image deployment/vote vote=vote:2.0
kubectl annotate deployment/vote kubernetes.io/change-cause="update to vote:2.0" --overwrite
kubectl rollout status deployment/vote
kubectl rollout undo deployment/vote
kubectl annotate deployment/vote kubernetes.io/change-cause="rollback to vote:1.0" --overwrite
kubectl rollout status deployment/vote
kubectl rollout history deployment/vote
```

## Evidence

### Tarefa 3: o Service `vote` responde

A partir de um Pod temporário com `curl`, o pedido a `http://vote` (nome DNS do Service, no mesmo namespace) devolve a página com `Version 1.0`:

```bash
kubectl run tmp --rm -i --restart=Never --quiet --image=curlimages/curl:8.23.0 -- curl -s http://vote | grep -i version
```

```
        <div id="hostname">Version 1.0, processed by container ID vote-6c8d466ff4-7kk7n</div>
```

O nome no fim (`vote-6c8d466ff4-7kk7n`) é o Pod que respondeu. Ao repetir o comando aparecem outros Pods (por exemplo `vote-6c8d466ff4-m65tt`), porque o Service distribui os pedidos pelas 3 réplicas.

### Tarefa 4: update e rollback

Atualizei o vote para `2.0` e voltei a `1.0` com `kubectl rollout undo`. A descrição de cada revisão (`CHANGE-CAUSE`) foi registada com `kubectl annotate deployment/vote kubernetes.io/change-cause="..."`.

```bash
kubectl rollout history deployment/vote
```

```
deployment.apps/vote 
REVISION  CHANGE-CAUSE
2         update to vote:2.0
3         rollback to vote:1.0
5         rollback to vote:1.0
6         rollback to vote:1.0
```

Imagem de cada revisão (`kubectl rollout history deployment/vote --revision=<n>`):

| Revision | Image | O que foi |
|----------|-------|-----------|
| 2 | `vote:2.0` | update para 2.0 |
| 3 | `vote:1.0` | rollback para 1.0 |
| 5 | `vote:2.0` | novo update para 2.0 (repeti a tarefa) |
| 6 | `vote:1.0` | rollback para 1.0, a revisão que está a correr agora |

Notas sobre o histórico:

- **Faltam as revisões 1 e 4.** Um rollback não cria uma revisão nova com outro número. Reutiliza o ReplicaSet da revisão antiga e dá-lhe o número seguinte, por isso o número antigo desaparece da lista.
- **A revisão 5 diz "rollback", mas foi um update para 2.0.** A anotação `change-cause` fica no Deployment e é copiada para cada revisão nova até ser alterada. Antes do segundo update não a mudei, por isso a revisão 5 herdou o texto anterior.

O Deployment ficou outra vez em `vote:1.0`, com 3/3 Pods prontos:

```
NAME              DESIRED   CURRENT   READY   AGE     CONTAINERS   IMAGES     SELECTOR
vote-54bf747b9f   0         0         0       20h     vote         vote:2.0   app=vote,pod-template-hash=54bf747b9f
vote-577c69d79d   0         0         0       20h     vote         vote:1.0   app=vote,pod-template-hash=577c69d79d
vote-6c6c957d79   0         0         0       71s     vote         vote:2.0   app=vote,pod-template-hash=6c6c957d79
vote-6c8d466ff4   3         3         3       6m30s   vote         vote:1.0   app=vote,pod-template-hash=6c8d466ff4
```

### Tarefa 5: apagar um Pod do vote

Quando se apaga um Pod do vote, ficam só 2 dos 3 Pods pedidos. O **ReplicaSet** do Deployment (`vote-6c8d466ff4`) compara o que existe (2) com o que foi pedido (`replicas: 3`) e cria logo um Pod novo, com outro nome e outro IP. O Deployment não cria Pods diretamente: gere os ReplicaSets, e é o ReplicaSet da versão atual que mantém o número de Pods. Durante a troca, o Service continua a responder pelos outros 2 Pods.

```bash
kubectl get pods -l app=vote
kubectl delete pod vote-6c8d466ff4-9h7b8
kubectl get pods -l app=vote
```

```
NAME                    READY   STATUS    RESTARTS   AGE
vote-6c8d466ff4-9h7b8   1/1     Running   0          5m42s
vote-6c8d466ff4-px89f   1/1     Running   0          5m43s
vote-6c8d466ff4-zmq9b   1/1     Running   0          5m43s

pod "vote-6c8d466ff4-9h7b8" deleted from default namespace

NAME                    READY   STATUS    RESTARTS   AGE
vote-6c8d466ff4-px89f   1/1     Running   0          5m44s
vote-6c8d466ff4-sqb6h   1/1     Running   0          1s
vote-6c8d466ff4-zmq9b   1/1     Running   0          5m44s
```

Um segundo depois já há um Pod novo (`vote-6c8d466ff4-sqb6h`). Os eventos do ReplicaSet mostram quem o criou:

```bash
kubectl describe rs vote-6c8d466ff4 | tail -5
```

```
  Normal  SuccessfulDelete  5m55s  replicaset-controller  Deleted pod: vote-6c8d466ff4-m65tt
  Normal  SuccessfulCreate  5m44s  replicaset-controller  Created pod: vote-6c8d466ff4-zmq9b
  Normal  SuccessfulCreate  5m44s  replicaset-controller  Created pod: vote-6c8d466ff4-px89f
  Normal  SuccessfulCreate  5m43s  replicaset-controller  Created pod: vote-6c8d466ff4-9h7b8
  Normal  SuccessfulCreate  1s     replicaset-controller  Created pod: vote-6c8d466ff4-sqb6h
```

E o dono do Pod novo é esse ReplicaSet:

```bash
kubectl get pod vote-6c8d466ff4-sqb6h -o jsonpath='{.metadata.ownerReferences[0].kind}/{.metadata.ownerReferences[0].name}'
```

```
ReplicaSet/vote-6c8d466ff4
```

## AI usage

Usei o Claude Code (Claude Opus 5.5) para:

- dividir o enunciado em passos e lembrar que a pasta já existia (o `cp -r` do Starting point criaria uma subpasta `exercise/exercise`);
- partir do `web.yaml` do tutorial para fazer o `k8s/vote.yaml` e o `k8s/result.yaml`;
- perceber os avisos do `kubectl run -it` na tarefa 3 (trocámos por `-i --quiet` para o output sair limpo);
- recolher o histórico da tarefa 4, correr a tarefa 5 e escrever este README.

O que verifiquei e mudei: no `web.yaml` a porta era 80, mas as minhas imagens ouvem na 8080 (`EXPOSE 8080` nos Dockerfiles do exercício 02). Por isso pus `containerPort: 8080` e `targetPort: 8080`, e mantive a porta 80 no Service para o `http://vote` funcionar sem porta. Também confirmei que o container se chama `vote`, para o `kubectl set image deployment/vote vote=vote:2.0` funcionar. No `rollout history` reparei que a revisão 5 dizia "rollback" mas tinha a imagem `vote:2.0`. Confirmei com `--revision=5` e expliquei o motivo na tarefa 4, em vez de colar o output sem comentário.
