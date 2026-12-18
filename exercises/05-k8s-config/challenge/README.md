# Session 05: Kubernetes II, configuration, probes and storage — challenge

## Challenge (optional)

Folder: `exercises/05-k8s-config/challenge/`

**Goal.** Run PostgreSQL as a StatefulSet and compare it with your Deployment.

**Tasks.**

1. Replace the PostgreSQL Deployment with a StatefulSet of 1 replica that uses `volumeClaimTemplates` and a headless Service.
2. Compare, with commands and outputs: the Pod names, what happens to the PVC when you delete the StatefulSet, and what happens to the PVC when you scale it to 2.
3. Explain when you would choose each one.

**Deliverables.** The manifests and a `README.md` with the comparison.

---

# Submission

Cluster `lab` (minikube, 2 nós), namespace `ch05`, com a app completa do exercício 05 (`../exercise/redis.yaml` e `../exercise/k8s/`). Os Secrets `redis` e `db` foram criados com passwords aleatórias, só para este teste.

## Files

| File | What it is |
|------|------------|
| `db-statefulset.yaml` | Headless Service `db` (`clusterIP: None`) e StatefulSet `db` com 1 réplica de PostgreSQL 18, `serviceName: db` e `volumeClaimTemplates` (`data`, 1Gi). A mesma configuração, probes e limits do `../exercise/k8s/db.yaml`. |

Para comparar, o Deployment é o do exercício: `../exercise/k8s/db.yaml` (PVC `db-data` escrito à parte, Deployment com `Recreate` e Service ClusterIP).

## Commands

A partir de `exercises/05-k8s-config`:

```bash
kubectl create namespace ch05
kubectl create secret generic redis -n ch05 --from-literal=password=<password>
kubectl create secret generic db    -n ch05 --from-literal=PGPASSWORD=<password>
kubectl apply -n ch05 -f exercise/redis.yaml -f exercise/k8s/      # com o Deployment

# Deployment: escalar para 2, voltar a 1 e apagar
kubectl scale deployment/db -n ch05 --replicas=2
kubectl scale deployment/db -n ch05 --replicas=1
kubectl delete deployment db -n ch05
kubectl delete pvc db-data -n ch05 && kubectl delete service db -n ch05

# StatefulSet: criar, escalar para 2, voltar a 1, apagar e recriar
kubectl apply -n ch05 -f challenge/db-statefulset.yaml
kubectl scale statefulset/db -n ch05 --replicas=2
kubectl scale statefulset/db -n ch05 --replicas=1
kubectl delete statefulset db -n ch05
kubectl apply -n ch05 -f challenge/db-statefulset.yaml

kubectl delete namespace ch05
```

## Evidence

### 1. Nomes dos Pods

**Deployment:** nome do Deployment + hash do ReplicaSet + sufixo aleatório. Muda sempre que o Pod é recriado.

```
$ kubectl get pods -n ch05 -l app=db
NAME                 READY   STATUS    RESTARTS   AGE
db-755b48689-w4km8   1/1     Running   0          16s
```

**StatefulSet:** nome do StatefulSet + número de ordem. É sempre `db-0`, mesmo depois de apagado e recriado:

```
$ kubectl get pods -n ch05 -l app=db -o wide
NAME   READY   STATUS    RESTARTS   AGE   IP              NODE      NOMINATED NODE   READINESS GATES
db-0   1/1     Running   0          9s    10.244.104.68   lab-m02   <none>           <none>
```

Com o headless Service, cada Pod tem também um nome DNS estável:

```
$ nslookup db-0.db.ch05.svc.cluster.local
Name:	db-0.db.ch05.svc.cluster.local
Address: 10.244.104.68

$ kubectl get service db -n ch05
NAME   TYPE        CLUSTER-IP   EXTERNAL-IP   PORT(S)    AGE
db     ClusterIP   None         <none>        5432/TCP   9s
```

O PVC também tem nome previsível (`<template>-<statefulset>-<n>`):

```
$ kubectl get pvc -n ch05
NAME        STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
data-db-0   Bound    pvc-d67c80b4-0a38-476c-b140-c4a568c129c4   1Gi        RWO            local-path     <unset>                 9s
```

### 2. O que acontece ao PVC quando se apaga

**Deployment:** o PVC `db-data` é um objeto à parte e fica:

```
$ kubectl delete deployment db -n ch05
deployment.apps "db" deleted from ch05 namespace
$ kubectl get pods,pvc -n ch05 -l app=db
No resources found in ch05 namespace.
NAME      STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
db-data   Bound    pvc-7dd97d8e-5ee5-4e65-be07-e961b40d693f   1Gi        RWO            local-path     <unset>                 62s
```

Mas `kubectl delete -f exercise/k8s/db.yaml` apagava-o também, porque o PVC está no mesmo ficheiro.

**StatefulSet:** os PVCs criados pelo `volumeClaimTemplates` **ficam** quando o StatefulSet é apagado (a política por omissão é `Retain`):

```
$ kubectl delete statefulset db -n ch05
statefulset.apps "db" deleted from ch05 namespace
$ kubectl get pods,pvc -n ch05 -l app=db
No resources found in ch05 namespace.
NAME        STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
data-db-0   Bound    pvc-d67c80b4-0a38-476c-b140-c4a568c129c4   1Gi        RWO            local-path     <unset>                 51s
data-db-1   Bound    pvc-85aadafd-09bc-4218-83b1-67f2fedebabd   1Gi        RWO            local-path     <unset>                 25s
```

Ao recriar o StatefulSet, o novo `db-0` volta a montar o `data-db-0` (o mesmo volume `pvc-d67c80b4...`), e os votos continuam lá:

```
$ kubectl apply -n ch05 -f challenge/db-statefulset.yaml
statefulset.apps/db created
$ kubectl exec -n ch05 db-0 -- psql -U postgres -d votes -tAc "select vote, count(*) from votes group by vote order by vote"
a|2
b|1
```

### 3. O que acontece ao PVC quando se escala para 2

**Deployment:** os dois Pods usam **o mesmo PVC**, e os dois PostgreSQL arrancam sobre os mesmos ficheiros:

```
$ kubectl scale deployment/db -n ch05 --replicas=2
$ kubectl get pods -n ch05 -l app=db -o wide
NAME                 READY   STATUS    RESTARTS   AGE   IP             NODE   NOMINATED NODE   READINESS GATES
db-755b48689-j5ms2   1/1     Running   0          25s   10.244.77.78   lab    <none>           <none>
db-755b48689-w4km8   1/1     Running   0          46s   10.244.77.77   lab    <none>           <none>
$ kubectl get pvc -n ch05
NAME      STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
db-data   Bound    pvc-7dd97d8e-5ee5-4e65-be07-e961b40d693f   1Gi        RWO            local-path     <unset>                 46s
$ kubectl get pod db-755b48689-j5ms2 -n ch05 -o jsonpath='{.spec.volumes[0].persistentVolumeClaim.claimName}'
db-data
$ kubectl logs -n ch05 db-755b48689-j5ms2
... LOG:  database system was not properly shut down; automatic recovery in progress
... LOG:  database system is ready to accept connections
```

O segundo PostgreSQL viu os ficheiros do primeiro (que estava a correr) como uma base "mal desligada" e fez recovery por cima deles. Os dois ficaram `1/1 Running` e a escrever nos mesmos ficheiros, que é a receita para corromper a base de dados. O `ReadWriteOnce` não impediu, porque os dois Pods ficaram no mesmo nó (`lab`), e o RWO limita o volume a um **nó**, não a um Pod. Voltei logo a 1 réplica.

**StatefulSet:** cada Pod recebe **o seu PVC novo**:

```
$ kubectl scale statefulset/db -n ch05 --replicas=2
$ kubectl get pods -n ch05 -l app=db -o wide
NAME   READY   STATUS    RESTARTS   AGE   IP              NODE      NOMINATED NODE   READINESS GATES
db-0   1/1     Running   0          33s   10.244.104.68   lab-m02   <none>           <none>
db-1   1/1     Running   0          7s    10.244.77.85    lab       <none>           <none>
$ kubectl get pvc -n ch05
NAME        STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
data-db-0   Bound    pvc-d67c80b4-0a38-476c-b140-c4a568c129c4   1Gi        RWO            local-path     <unset>                 33s
data-db-1   Bound    pvc-85aadafd-09bc-4218-83b1-67f2fedebabd   1Gi        RWO            local-path     <unset>                 7s
```

Mas o `db-1` **não é uma cópia** do `db-0`: é um PostgreSQL novo, com a base vazia:

```
$ kubectl exec -n ch05 db-0 -- psql -U postgres -d votes -tAc 'select count(*) from votes'
3
$ kubectl exec -n ch05 db-1 -- psql -U postgres -d votes -tAc 'select count(*) from votes'
ERROR:  relation "votes" does not exist
```

E o nome `db` passa a devolver os dois Pods:

```
$ nslookup db.ch05.svc.cluster.local
Name:	db.ch05.svc.cluster.local
Address: 10.244.77.85
Name:	db.ch05.svc.cluster.local
Address: 10.244.104.68
```

O result continuou a mostrar `{"a":2,"b":1,"total":3}` porque já tinha ligações abertas ao `db-0`. Mas qualquer ligação nova do result ou do worker pode cair no `db-1`, que não tem os votos. Ao voltar a 1 réplica, o `db-1` desaparece mas o `data-db-1` fica (ver o ponto 2).

## Explanation

| | Deployment | StatefulSet |
|---|---|---|
| Nome dos Pods | Aleatório (`db-755b48689-w4km8`), muda a cada recriação | Estável e ordenado (`db-0`, `db-1`) |
| DNS | Só o do Service (IP virtual) | Um nome por Pod (`db-0.db`) com o headless Service |
| Volume | Um PVC escrito à parte, **partilhado** por todas as réplicas | Um PVC **por Pod**, criado pelo `volumeClaimTemplates` e sempre ligado ao mesmo Pod |
| Escalar para 2 | Duas bases sobre os mesmos ficheiros: corrompe | Duas bases independentes, cada uma com o seu disco |
| Apagar | O PVC só fica se não for apagado com o mesmo ficheiro | Os PVCs ficam sempre; ao recriar, cada Pod volta a ter o seu |
| Ordem | Pods criados e apagados todos ao mesmo tempo | Um a um, por ordem (`db-0` antes de `db-1`) |

**Quando escolher cada um:**
- **Deployment** para aplicações **sem estado** (vote, result, worker): qualquer réplica serve qualquer pedido, os Pods são intercambiáveis e podem escalar livremente. Para uma base de dados só funciona com **1 réplica** e `Recreate`, como no exercício 05; é simples, mas nada impede alguém de a escalar.
- **StatefulSet** para aplicações **com estado**, em que cada réplica tem uma identidade e os seus dados: bases de dados, filas, clusters como Kafka, etcd ou Elasticsearch. Dá a cada Pod um nome, um DNS e um disco estáveis.

Um StatefulSet **não replica dados**. Escalar o PostgreSQL para 2 não cria uma réplica: cria uma segunda base vazia. Para ter réplicas a sério, é o próprio PostgreSQL que tem de ser configurado (replicação primária/secundária), normalmente com um operator (por exemplo CloudNativePG). O StatefulSet dá a base para isso (nomes e discos estáveis), mas não faz a replicação.

## AI usage

Usei o Claude Code (Claude Opus 5.5) para escrever o `db-statefulset.yaml`, correr a comparação no namespace `ch05` e escrever este README. Os outputs são reais.

O que observei e acrescentei: ao escalar o Deployment para 2, esperava que o segundo Pod ficasse preso por causa do `ReadWriteOnce`. Mas os dois ficaram no mesmo nó e arrancaram ambos sobre os mesmos ficheiros, por isso voltei logo a 1 e expliquei o risco. No StatefulSet com 2 réplicas, verifiquei com `psql` que o `db-1` não tinha a tabela `votes`, para mostrar que um StatefulSet não replica dados.
