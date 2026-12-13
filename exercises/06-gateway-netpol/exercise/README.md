# Session 06: Kubernetes III, Helm, Gateway API and NetworkPolicies — exercise

> Enunciado copiado do [README da raiz](../../../README.md#session-06-kubernetes-iii-helm-gateway-api-and-networkpolicies). As secções a partir de **Submission** são para tu preencheres.

> **Nota sobre o Starting point:** esta pasta já existe (tem este README e os ficheiros com os TODO), por isso `cp -r origem destino` criaria uma subpasta a mais. Usa antes:
>
> ```bash
> cp -rn exercises/05-k8s-config/exercise/. exercises/06-gateway-netpol/exercise/
> ```
>
> `-n` não substitui os ficheiros que já cá estão: nos que dizem "cola aqui o teu ... do exercício anterior", junta tu o conteúdo.


## Exercise (individual)

Folder: `exercises/06-gateway-netpol/exercise/`

**Goal.** Expose vote and result through a Gateway, and allow only the connections the voting app needs.

**Starting point.** Envoy Gateway and the GatewayClass `eg` from the tutorial, and your exercise 05. From this exercise on, the voting app runs in its own namespace, `voting`:

```bash
cp -r exercises/05-k8s-config/exercise exercises/06-gateway-netpol/exercise
# or: cp -r solutions/05-k8s-config exercises/06-gateway-netpol/exercise
kubectl create namespace voting
```

Apply the Redis of the session 05 tutorial and your manifests in `voting` (`kubectl apply -n voting -f ...`), after creating the Secrets there too.

**Tasks.**

1. Create a Gateway in `voting` and two HTTPRoutes: `vote.localhost` to the vote Service and `result.localhost` to the result Service.
2. Create a NetworkPolicy that denies all incoming traffic in `voting`.
3. Allow only:
   - worker and result to db on port 5432;
   - vote and worker to redis on port 6379;
   - the namespace `envoy-gateway-system` to vote and result on port 8080.
4. Prove it in the README. Forward the Service that Envoy Gateway creates for your Gateway (replace `<gateway>` with its name):

   ```bash
   svc=$(kubectl get service -n envoy-gateway-system \
     -l gateway.envoyproxy.io/owning-gateway-name=<gateway>,gateway.envoyproxy.io/owning-gateway-namespace=voting -o name)
   kubectl -n envoy-gateway-system port-forward "$svc" 8080:80
   ```

   - `curl -H 'Host: vote.localhost' http://localhost:8080` and the same for result return each page through the Gateway;
   - a vote cast through the Gateway appears on result;
   - a temporary Pod in `voting` cannot connect to db on 5432 (`kubectl run -n voting tmp --rm -it --restart=Never --image=curlimages/curl:8.23.0 -- curl -m 3 telnet://db:5432`).

**Deliverables.**

- The manifests in `k8s/`, including the Gateway, the HTTPRoutes and the NetworkPolicies.
- `README.md` with the commands and outputs of task 4.

**Done when.** vote and result answer through the Gateway, votes still reach result, and the temporary Pod cannot reach the database. Live check: task 4.

The Envoy Pods are in another namespace. After you deny all incoming traffic in `voting`, the Gateway is blocked too until a rule allows `envoy-gateway-system` with a `namespaceSelector`.

---


# Submission

Aplicação: a voting app completa (vote, result, worker, Redis e PostgreSQL) no namespace `voting` do cluster `lab` (minikube, 2 nós, Calico), exposta pelo Envoy Gateway.

## Files

| File | What it is |
|------|------------|
| `k8s/gateway.yaml` | Gateway `voting` (GatewayClass `eg`, listener HTTP na porta 80) e duas HTTPRoutes: `vote.localhost` → Service `vote`:8080 e `result.localhost` → Service `result`:8080. |
| `k8s/netpol.yaml` | Quatro NetworkPolicies: `deny-all-ingress` (nega toda a entrada no namespace), `db-from-worker-and-result` (5432), `redis-from-vote-and-worker` (6379) e `frontends-from-gateway` (vote e result a partir do namespace `envoy-gateway-system`, 8080). |
| `k8s/config.yaml`, `k8s/db.yaml`, `k8s/vote.yaml`, `k8s/result.yaml`, `k8s/worker.yaml` | Os manifestos do exercício 05, sem alterações. São aplicados com `-n voting`. |
| `redis.yaml` | Redis do tutorial da sessão 05. |
| `install-envoy-gateway.sh` | Script do tutorial que instala o Envoy Gateway com o Helm, na versão fixa `v1.9.3`. |
| `gateway.yaml`, `netpol.yaml` (raiz da pasta) | Ficheiros do tutorial da sessão 06 (nginx `web`), usados como modelo. Não são aplicados no exercício. |
| `storage.sh` | Script do tutorial da sessão 05 (StorageClass `local-path`). |
| `vote/`, `result/`, `worker/` | Código e Dockerfiles copiados do exercício 05. |

Os Secrets `redis` e `db` não estão em nenhum ficheiro: são criados com `kubectl create secret -n voting`.

## Commands

Todos a partir da pasta do exercício (`exercises/06-gateway-netpol/exercise`):

```bash
# Envoy Gateway com Helm e GatewayClass "eg" (tutorial)
./install-envoy-gateway.sh
kubectl apply -f - <<'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata:
  name: eg
spec:
  controllerName: gateway.envoyproxy.io/gatewayclass-controller
EOF

# Namespace e Secrets
kubectl create namespace voting
kubectl create secret generic redis -n voting --from-literal=password=<password-do-redis>
kubectl create secret generic db    -n voting --from-literal=PGPASSWORD=<password-do-postgres>

# App, Gateway, HTTPRoutes e NetworkPolicies
kubectl apply -n voting -f redis.yaml
kubectl apply -n voting -f k8s/

# Tarefa 4: port-forward do Service do Envoy (num terminal à parte, fica aberto)
svc=$(kubectl get service -n envoy-gateway-system \
  -l gateway.envoyproxy.io/owning-gateway-name=voting,gateway.envoyproxy.io/owning-gateway-namespace=voting -o name)
kubectl -n envoy-gateway-system port-forward "$svc" 8080:80

# Tarefa 4: provas (noutro terminal)
curl -s -H 'Host: vote.localhost' http://localhost:8080 | grep -i version
curl -s -H 'Host: result.localhost' http://localhost:8080 | grep -o '<title>[^<]*</title>'
curl -s -X POST -H 'Host: vote.localhost' -H 'Content-Type: application/json' -d '{"vote":"a"}' http://localhost:8080/api/votes
curl -s -H 'Host: result.localhost' http://localhost:8080/api/results
kubectl run -n voting tmp --rm -i --restart=Never --quiet --image=curlimages/curl:8.23.0 -- curl -m 3 telnet://db:5432
```

## Evidence

Estado do namespace `voting` durante as provas:

```
$ kubectl get gateway,httproute -n voting
NAME                                       CLASS   ADDRESS   PROGRAMMED   AGE
gateway.gateway.networking.k8s.io/voting   eg                False        10m

NAME                                         HOSTNAMES              AGE
httproute.gateway.networking.k8s.io/result   ["result.localhost"]   10m
httproute.gateway.networking.k8s.io/vote     ["vote.localhost"]     10m

$ kubectl get networkpolicy -n voting
NAME                         POD-SELECTOR           AGE
db-from-worker-and-result    app=db                 4m51s
deny-all-ingress             <none>                 4m51s
frontends-from-gateway       app in (result,vote)   4m51s
redis-from-vote-and-worker   app=redis              4m51s
```

As duas HTTPRoutes estão `Accepted=True` e `ResolvedRefs=True`. O Gateway aparece com `PROGRAMMED False` (`AddressNotAssigned`): o Envoy cria um Service do tipo `LoadBalancer`, e o minikube não tem um balanceador que lhe dê um IP externo (fica `<pending>`). O Envoy está a correr e as rotas funcionam. Por isso se entra pelo `kubectl port-forward` ao Service do Envoy, como pede o enunciado.

### Tarefa 4a: vote e result respondem pelo Gateway

Com o port-forward ativo e as NetworkPolicies já aplicadas:

```
$ curl -s -H 'Host: vote.localhost' http://localhost:8080 | grep -i version
        <div id="hostname">Version 1.0, processed by container ID vote-96b48bf68-jj5vd</div>
$ curl -s -H 'Host: result.localhost' http://localhost:8080 | grep -o '<title>[^<]*</title>'
<title>Cats vs Dogs -- Result</title>
```

O Envoy escolhe a HTTPRoute pelo cabeçalho `Host`. Um host sem rota devolve 404:

```
$ curl -s -o /dev/null -w '%{http_code}\n' -H 'Host: outro.localhost' http://localhost:8080
404
```

### Tarefa 4b: um voto feito pelo Gateway chega ao result

```
$ curl -s -X POST -H 'Host: vote.localhost' -H 'Content-Type: application/json' \
  -d '{"vote":"a"}' http://localhost:8080/api/votes; echo
{"voter_id":"ca280a5c081a9969","vote":"a"}
$ sleep 2
$ curl -s -H 'Host: result.localhost' http://localhost:8080/api/results; echo
{"a":1,"b":0,"total":1}
```

Antes do voto, o result mostrava `{"a":0,"b":0,"total":0}`. O worker registou o voto:

```
$ kubectl logs -n voting deploy/worker --tail=1
{"time":"2026-12-13T20:26:07.79833971Z","level":"INFO","msg":"vote saved","voter_id":"ca280a5c081a9969","vote":"a"}
```

O voto passou por todos os caminhos que as NetworkPolicies permitem: Envoy → vote (8080), vote → redis (6379), worker → redis (6379), worker → db (5432), Envoy → result (8080) e result → db (5432).

### Tarefa 4c: um Pod temporário não chega ao db

```
$ kubectl run -n voting tmp --rm -i --restart=Never --quiet \
  --image=curlimages/curl:8.23.0 -- curl -m 3 telnet://db:5432
curl: (28) Connection timed out after 3001 milliseconds
pod voting/tmp terminated (Error)
```

O Pod `tmp` tem a label `run: tmp`, e não `app: worker` nem `app: result`, por isso a política `db-from-worker-and-result` não o deixa entrar. O Calico descarta os pacotes, e por isso a ligação não é recusada: fica sem resposta até o `curl` desistir ao fim de 3 segundos (código 28). O `Error` é o código de saída do `curl` e é o resultado esperado.

## AI usage

Usei o Claude Code (Claude Opus 5.5) para:

- explicar os conceitos novos em relação ao exercício 05 (namespace, Helm, Gateway API e NetworkPolicies) e dividir o enunciado em passos;
- verificar o estado do cluster em cada passo (release do Helm, GatewayClass, Secrets, Pods, condições do Gateway e das HTTPRoutes);
- perceber porque o `curl` deixou de responder depois de aplicar as NetworkPolicies (o port-forward tinha parado, não era das políticas) e porque o Gateway fica `PROGRAMMED False` no minikube;
- escrever este README.

O que fiz e verifiquei eu: instalei o Envoy Gateway, criei a GatewayClass, o namespace e os Secrets (as passwords não estão em nenhum ficheiro), apliquei os manifestos e corri as provas 4b e 4c no meu terminal. Testei o Gateway antes de aplicar as NetworkPolicies, para saber que, se algo falhasse depois, a causa eram as políticas. Nas HTTPRoutes usei a porta 8080, porque os Services do vote e do result passaram para a 8080 no exercício 05.
