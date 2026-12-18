# Session 10: Terraform III, the platform — exercise

> **Nota sobre o Starting point:** esta pasta já existe (tem este README e os ficheiros com os TODO), por isso `cp -r origem destino` criaria uma subpasta a mais. Usa antes:
>
> ```bash
> cp -r exercises/09-workspaces/exercise exercises/10-platform/exercise/infra/cluster
> cp -rn exercises/06-gateway-netpol/exercise/k8s/. exercises/10-platform/exercise/k8s/
> ```
>
> `-n` não substitui os ficheiros que já cá estão: nos que dizem "cola aqui o teu ... do exercício anterior", junta tu o conteúdo.


## Exercise (individual)

Folder: `exercises/10-platform/exercise/`

**Goal.** Create with Terraform the cluster and the platform the voting app needs, run the app on it, and remove everything cleanly.

**Starting point.** Your exercise 09 as `infra/cluster/`, and your exercise 06 manifests:

```bash
mkdir -p exercises/10-platform/exercise/infra
cp -r exercises/09-workspaces/exercise exercises/10-platform/exercise/infra/cluster
cp -r exercises/06-gateway-netpol/exercise/k8s exercises/10-platform/exercise/k8s
# or the same from solutions/09-workspaces and solutions/06-gateway-netpol
```

**Tasks.**

1. Write `infra/platform/`, which reads the cluster with `terraform_remote_state` and `workspace = terraform.workspace`, and configures the kubernetes and helm providers from it.
2. In `platform`, create:
   - the application namespace, with its name in a variable;
   - a ServiceAccount with a Role and a RoleBinding that allow only reading Pods in that namespace. Paste the output of `kubectl auth can-i` for an allowed and a denied action;
   - a `helm_release` of Envoy Gateway with a fixed chart version, in the namespace `envoy-gateway-system`.
3. Run the voting app in the namespace created by Terraform: load the images (`./scripts/load-images.sh app-dev vote:1.0 result:1.0 worker:1.0`), and apply your manifests with `kubectl apply -n <namespace>`. The new cluster has no GatewayClass: include it in your manifests. Check that `local-path` is its only default StorageClass (`kubectl get storageclass`); if not, run `./sessions/05-k8s-config/storage.sh app-dev`, or the PostgreSQL PVC stays `Pending`. Give vote, result and worker a securityContext with `runAsNonRoot: true` and `allowPrivilegeEscalation: false`. Show that vote and result answer through the Gateway.
4. Clean up `dev` without errors: `kubectl delete` of the application manifests, `destroy` in `platform`, then `destroy` in `cluster`. Write the commands, in order, in the README.

**Deliverables.**

- `infra/cluster/`, `infra/platform/` (with their lock files and `.gitignore`), `k8s/`.
- `README.md` with the commands in order, the output of `kubectl auth can-i`, the requests through the Gateway, and the clean-up.

**Done when.** `platform` takes every cluster value from `terraform_remote_state` (none copied by hand), the voting app answers through the Gateway in the namespace created by Terraform, and the clean-up runs without errors. Live check: task 3 (requests through the Gateway).

The exercise asks for `dev` only. A `staging` platform needs a second 2-node cluster, which does not fit in the session.

Likely mistakes: manifests that still create their own namespace, Envoy Gateway installed in another namespace (the NetworkPolicy of exercise 06 then blocks the Gateway), and images not loaded into the new cluster (`ErrImageNeverPull` or `ImagePullBackOff`).

---

# Submission

Aplicação: a voting app (vote, result, worker, Redis e PostgreSQL), no namespace `voting` criado pelo Terraform, no cluster `app-dev` (minikube, 1 nó, Calico), exposta pelo Envoy Gateway.

## Files

| File | What it is |
|------|------------|
| `infra/cluster/main.tf` | O cluster do exercício 09: um `minikube_cluster` com o nome `app-<workspace>` e 1 nó em `dev`. Os outputs `host`, `client_certificate`, `client_key` e `cluster_ca_certificate` são o que o `platform` lê. |
| `infra/cluster/.terraform.lock.hcl`, `infra/cluster/.gitignore` | Versão fixa do provider minikube; o state (`*.tfstate`, `terraform.tfstate.d/`) e `.terraform/` ficam fora do Git. |
| `infra/platform/main.tf` | Lê o cluster com `terraform_remote_state` (backend local, `workspace = terraform.workspace`) e configura os providers kubernetes e helm só com esses valores. Cria o namespace `voting` (variável `namespace`), a ServiceAccount `pod-reader` com uma Role e uma RoleBinding que só deixam ler Pods (`get`, `list`, `watch`), o namespace `envoy-gateway-system` e um `helm_release` do Envoy Gateway na versão fixa `v1.9.3`. |
| `infra/platform/.terraform.lock.hcl`, `infra/platform/.gitignore` | Versões fixas dos providers kubernetes e helm; o state fica fora do Git. |
| `k8s/gateway.yaml` | GatewayClass `eg` (o cluster novo não tem nenhuma), Gateway `voting` e as HTTPRoutes `vote.localhost` e `result.localhost`. |
| `k8s/vote.yaml`, `k8s/result.yaml`, `k8s/worker.yaml` | Os manifests do exercício 06, agora com `securityContext` (`runAsNonRoot: true`, `allowPrivilegeEscalation: false`). |
| `k8s/config.yaml`, `k8s/db.yaml`, `k8s/redis.yaml`, `k8s/netpol.yaml` | ConfigMap, PostgreSQL com PVC, Redis e as NetworkPolicies do exercício 06, sem alterações. Nenhum manifest cria o seu próprio namespace: são todos aplicados com `-n voting`. |

Os Secrets `redis` e `db` não estão em nenhum ficheiro: são criados com `kubectl create secret`, com passwords aleatórias.

## Commands

A partir da raiz do repositório:

```bash
# 0. Imagens da app (Dockerfiles do exercício 06)
for d in vote result worker; do docker build -t $d:1.0 exercises/06-gateway-netpol/exercise/$d; done

# 1. Cluster
cd exercises/10-platform/exercise/infra/cluster
terraform init
terraform workspace select -or-create dev
terraform apply

# 2. Plataforma (namespace, RBAC, Envoy Gateway)
cd ../platform
terraform init
terraform workspace select -or-create dev
terraform apply
cd ../../../../..

# 3. RBAC
kubectl auth can-i list pods   -n voting  --as=system:serviceaccount:voting:pod-reader
kubectl auth can-i delete pods -n voting  --as=system:serviceaccount:voting:pod-reader
kubectl auth can-i get secrets -n voting  --as=system:serviceaccount:voting:pod-reader
kubectl auth can-i list pods   -n default --as=system:serviceaccount:voting:pod-reader

# 4. Imagens no cluster novo e StorageClass
./scripts/load-images.sh app-dev vote:1.0 result:1.0 worker:1.0
kubectl get storageclass     # local-path é a única (default); se não for: ./sessions/05-k8s-config/storage.sh app-dev

# 5. Voting app no namespace criado pelo Terraform
kubectl create secret generic redis -n voting --from-literal=password="$(openssl rand -hex 16)"
kubectl create secret generic db    -n voting --from-literal=PGPASSWORD="$(openssl rand -hex 16)"
kubectl apply -n voting -f exercises/10-platform/exercise/k8s/
kubectl get pods -n voting

# 6. Pedidos pelo Gateway (port-forward num terminal à parte)
svc=$(kubectl get service -n envoy-gateway-system \
  -l gateway.envoyproxy.io/owning-gateway-name=voting,gateway.envoyproxy.io/owning-gateway-namespace=voting -o name)
kubectl -n envoy-gateway-system port-forward "$svc" 8080:80

curl -s -H 'Host: vote.localhost'   http://localhost:8080/ | grep -o '<title>[^<]*</title>'
curl -s -H 'Host: result.localhost' http://localhost:8080/ | grep -o '<title>[^<]*</title>'
curl -s -X POST -H 'Host: vote.localhost' -H 'Content-Type: application/json' -d '{"vote":"a"}' http://localhost:8080/api/votes
curl -s -H 'Host: result.localhost' http://localhost:8080/api/results
```

### Clean-up (tarefa 4), por esta ordem

```bash
# 1. O que foi aplicado à mão com kubectl (o Terraform não sabe que existe)
kubectl delete -n voting -f exercises/10-platform/exercise/k8s/
kubectl delete secret -n voting redis db

# 2. A plataforma
cd exercises/10-platform/exercise/infra/platform
terraform workspace select dev
terraform destroy

# 3. O cluster
cd ../cluster
terraform workspace select dev
terraform destroy
minikube profile list
```

A ordem é a inversa da criação. Se o `terraform destroy` do `platform` corresse antes do `kubectl delete`, o namespace `voting` podia ficar em `Terminating`. Se o do `cluster` corresse antes do `platform`, o `platform` ficava sem cluster ao qual ligar.

## Evidence

### Terraform

```text
$ terraform apply          # infra/cluster, workspace dev
Outputs:
cluster_name = "app-dev"
host = "https://192.168.58.2:8443"
nodes = 1
workspace = "dev"

$ terraform apply          # infra/platform, workspace dev
helm_release.envoy_gateway: Creation complete after 53s [id=eg]
Apply complete! Resources: 6 added, 0 changed, 0 destroyed.
Outputs:
envoy_gateway = "eg v1.9.3 em envoy-gateway-system"
namespace = "voting"
service_account = "system:serviceaccount:voting:pod-reader"

$ kubectl get ns voting --show-labels
NAME     STATUS   AGE   LABELS
voting   Active   62s   environment=dev,kubernetes.io/metadata.name=voting
```

### kubectl auth can-i

```text
$ kubectl auth can-i get pods -n voting --as=system:serviceaccount:voting:pod-reader
yes
$ kubectl auth can-i list pods -n voting --as=system:serviceaccount:voting:pod-reader
yes
$ kubectl auth can-i watch pods -n voting --as=system:serviceaccount:voting:pod-reader
yes
$ kubectl auth can-i delete pods -n voting --as=system:serviceaccount:voting:pod-reader
no
$ kubectl auth can-i create deployments -n voting --as=system:serviceaccount:voting:pod-reader
no
$ kubectl auth can-i get secrets -n voting --as=system:serviceaccount:voting:pod-reader
no
$ kubectl auth can-i list pods -n default --as=system:serviceaccount:voting:pod-reader
no
```

### StorageClass

```text
$ kubectl get storageclass
NAME                   PROVISIONER                RECLAIMPOLICY   VOLUMEBINDINGMODE      ALLOWVOLUMEEXPANSION   AGE
local-path (default)   rancher.io/local-path      Delete          WaitForFirstConsumer   false                  89s
standard               k8s.io/minikube-hostpath   Delete          Immediate              false                  90s
```

`local-path` é a única por omissão (o cluster só tem o addon `storage-provisioner-rancher`), por isso não foi preciso o `storage.sh`. O PVC do PostgreSQL ficou `Bound`:

```text
$ kubectl get pvc -n voting -o wide
NAME      STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE   VOLUMEMODE
db-data   Bound    pvc-b6cc0a0b-b0bf-481f-b418-ddf17545e09f   1Gi        RWO            local-path     <unset>                 5m    Filesystem
```

### A app no namespace do Terraform

```text
$ kubectl get pods -n voting
NAME                      READY   STATUS    RESTARTS   AGE
db-755b48689-wjhzj        1/1     Running   0          6m19s
redis-6b9d5979d8-vbqpz    1/1     Running   0          6m19s
result-67d7c87f5d-bhwds   1/1     Running   0          6m19s
vote-856947b846-8r2rl     1/1     Running   0          6m19s
vote-856947b846-dscbh     1/1     Running   0          6m19s
vote-856947b846-prvqd     1/1     Running   0          6m19s
worker-5f944c9896-dpjx9   1/1     Running   0          6m19s

$ kubectl get deploy -n voting vote result worker -o custom-columns='NAME:.metadata.name,RUN_AS_NON_ROOT:.spec.template.spec.containers[0].securityContext.runAsNonRoot,ALLOW_PRIV_ESC:.spec.template.spec.containers[0].securityContext.allowPrivilegeEscalation'
NAME     RUN_AS_NON_ROOT   ALLOW_PRIV_ESC
vote     true              false
result   true              false
worker   true              false

$ kubectl get gatewayclass,gateway,httproute -n voting
NAME                                        CONTROLLER                                      ACCEPTED   AGE
gatewayclass.gateway.networking.k8s.io/eg   gateway.envoyproxy.io/gatewayclass-controller   True       6m23s

NAME                                       CLASS   ADDRESS   PROGRAMMED   AGE
gateway.gateway.networking.k8s.io/voting   eg                False        6m23s

NAME                                         HOSTNAMES              AGE
httproute.gateway.networking.k8s.io/result   ["result.localhost"]   6m23s
httproute.gateway.networking.k8s.io/vote     ["vote.localhost"]     6m23s
```

O Gateway fica `PROGRAMMED False` porque o Service do Envoy é do tipo `LoadBalancer` e o minikube não lhe dá um IP externo. O Envoy funciona: entra-se pelo `port-forward`, como no exercício 06.

### Pedidos pelo Gateway (tarefa 3)

```text
$ curl -s -o /dev/null -w "%{http_code}\n" -H "Host: vote.localhost" http://localhost:8080/
200
$ curl -s -H "Host: vote.localhost" http://localhost:8080/ | grep -i -o "<title>[^<]*</title>\|version[^<]*"
<title>Cats vs Dogs!</title>
Version dev, processed by container ID vote-856947b846-prvqd
$ curl -s -o /dev/null -w "%{http_code}\n" -H "Host: result.localhost" http://localhost:8080/
200
$ curl -s -H "Host: result.localhost" http://localhost:8080/ | grep -o "<title>[^<]*</title>"
<title>Cats vs Dogs -- Result</title>
$ curl -s -X POST -H "Host: vote.localhost" -H "Content-Type: application/json" -d '{"vote":"a"}' http://localhost:8080/api/votes
{"voter_id":"896e9dcf802a3e39","vote":"a"}
$ curl -s -H "Host: result.localhost" http://localhost:8080/api/results
{"a":1,"b":0,"total":1}
```

O voto entra pelo vote, passa pelo Redis e pelo worker até ao PostgreSQL, e aparece no result.

### Clean-up (tarefa 4)

```text
$ kubectl delete -n voting -f exercises/10-platform/exercise/k8s/
configmap "voting" deleted from voting namespace
persistentvolumeclaim "db-data" deleted from voting namespace
deployment.apps "db" deleted from voting namespace
service "db" deleted from voting namespace
Warning: deleting cluster-scoped resources, not scoped to the provided namespace
gatewayclass.gateway.networking.k8s.io "eg" deleted
gateway.gateway.networking.k8s.io "voting" deleted from voting namespace
httproute.gateway.networking.k8s.io "vote" deleted from voting namespace
httproute.gateway.networking.k8s.io "result" deleted from voting namespace
networkpolicy.networking.k8s.io "deny-all-ingress" deleted from voting namespace
networkpolicy.networking.k8s.io "db-from-worker-and-result" deleted from voting namespace
networkpolicy.networking.k8s.io "redis-from-vote-and-worker" deleted from voting namespace
networkpolicy.networking.k8s.io "frontends-from-gateway" deleted from voting namespace
configmap "redis" deleted from voting namespace
deployment.apps "redis" deleted from voting namespace
service "redis" deleted from voting namespace
deployment.apps "result" deleted from voting namespace
service "result" deleted from voting namespace
deployment.apps "vote" deleted from voting namespace
service "vote" deleted from voting namespace
deployment.apps "worker" deleted from voting namespace

$ kubectl delete secret -n voting redis db
secret "redis" deleted from voting namespace
secret "db" deleted from voting namespace

$ terraform destroy        # infra/platform
kubernetes_namespace_v1.app: Destruction complete after 6s
helm_release.envoy_gateway: Destruction complete after 0s
kubernetes_namespace_v1.envoy_gateway: Destruction complete after 1m53s
Destroy complete! Resources: 6 destroyed.

$ terraform destroy        # infra/cluster
minikube_cluster.app: Destruction complete after 16s
Destroy complete! Resources: 1 destroyed.

$ minikube profile list
* Exiting due to MK_USAGE_NO_PROFILE: No minikube profile was found.
* Suggestion: 

    You can create one using 'minikube start'.
```

### Problema encontrado: CoreDNS sem rede

Da primeira vez, o vote, o result e o worker não chegavam ao Redis nem ao PostgreSQL (`Connection terminated due to connection timeout`), e o DNS falhava mesmo no namespace `default`, sem NetworkPolicies. A causa era o CoreDNS ter arrancado antes do Calico e ter ficado com um IP da rede por omissão do minikube (`10.244.0.2`). Os Pods da app tinham IPs do Calico (`10.244.142.x`) e as respostas não voltavam. Reiniciar o CoreDNS (e o Pod do Envoy, que tinha arrancado ao mesmo tempo) resolveu:

```bash
kubectl rollout restart -n kube-system deploy/coredns deploy/calico-kube-controllers
kubectl delete pod -n envoy-gateway-system -l gateway.envoyproxy.io/owning-gateway-name=voting
```

## AI usage

Usei o Claude Code para adaptar os manifests (GatewayClass e securityContext), correr o exercício de ponta a ponta e preencher este README com os outputs. Também ajudou a encontrar a causa do problema do CoreDNS. Revi o código e confirmei os outputs.
