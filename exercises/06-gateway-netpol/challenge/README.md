# Session 06: Kubernetes III, Helm, Gateway API and NetworkPolicies — challenge

## Challenge (optional)

Folder: `exercises/06-gateway-netpol/challenge/`

**Goal.** Release a new version of vote to a part of the users only (canary release).

**Tasks.**

1. Run `vote:1.0` and `vote:2.0` in two Deployments, each with its own Service.
2. Change the HTTPRoute of `vote.localhost` to send 90% of the requests to 1.0 and 10% to 2.0, with `weight` on each `backendRef`.
3. Send 200 requests through the Gateway, count the answers of each version, and then move to 50/50 and 0/100.

**Deliverables.** The manifests and a `README.md` with the counts of each step.

---

# Submission

Cluster `lab`, Envoy Gateway e GatewayClass `eg` do exercício 06. Para não mexer no Gateway `voting` do exercício (que é verificado ao vivo), o desafio corre no namespace `ch06`, com um Gateway próprio (`canary`). Imagens `vote:1.0` e `vote:2.0` do exercício 04. Só é pedida a página do vote (`GET /`), que mostra a versão e não precisa do Redis.

## Files

| File | What it is |
|------|------------|
| `vote-v1.yaml` | Deployment `vote-v1` (3 réplicas de `vote:1.0`, labels `app: vote` e `version: "1.0"`) e Service `vote-v1`:8080. |
| `vote-v2.yaml` | Deployment `vote-v2` (1 réplica de `vote:2.0`, `version: "2.0"`) e Service `vote-v2`:8080. |
| `gateway.yaml` | Gateway `canary` (classe `eg`, HTTP na porta 80). |
| `route-90-10.yaml` | HTTPRoute `vote.localhost` com dois `backendRefs`: `vote-v1` com `weight: 90` e `vote-v2` com `weight: 10`. |
| `route-50-50.yaml` | A mesma HTTPRoute com `weight: 50` e `50`. |
| `route-0-100.yaml` | A mesma HTTPRoute com `weight: 0` e `100`. |
| `count.sh` | Envia 200 pedidos a `vote.localhost` pelo Gateway e conta as respostas de cada versão (`Version 1.0` / `Version 2.0`). |

## Commands

Desta pasta:

```bash
kubectl create namespace ch06
kubectl apply -n ch06 -f vote-v1.yaml -f vote-v2.yaml -f gateway.yaml -f route-90-10.yaml

# Port-forward do Service do Envoy do Gateway "canary" (noutro terminal)
svc=$(kubectl get service -n envoy-gateway-system \
  -l gateway.envoyproxy.io/owning-gateway-name=canary,gateway.envoyproxy.io/owning-gateway-namespace=ch06 -o name)
kubectl -n envoy-gateway-system port-forward "$svc" 18081:80

./count.sh 200
kubectl apply -n ch06 -f route-50-50.yaml && ./count.sh 200
kubectl apply -n ch06 -f route-0-100.yaml && ./count.sh 200

kubectl delete namespace ch06
```

Usei a porta 18081 para não chocar com a 8080 do port-forward do exercício 06.

## Evidence

```
$ kubectl get pods -n ch06
NAME                       READY   STATUS    RESTARTS   AGE
vote-v1-7fb4447754-7bhk5   1/1     Running   0          22s
vote-v1-7fb4447754-7pdhh   1/1     Running   0          22s
vote-v1-7fb4447754-j5f5b   1/1     Running   0          22s
vote-v2-5c4d6fcfbb-g7kjf   1/1     Running   0          22s
```

A HTTPRoute ficou `Accepted=True` e `ResolvedRefs=True`. Contagens de 200 pedidos em cada passo:

```
===== route-90-10.yaml
    181 Version 1.0
     19 Version 2.0
===== route-50-50.yaml
    101 Version 1.0
     99 Version 2.0
===== route-0-100.yaml
    200 Version 2.0
```

No último passo:

```
$ kubectl get httproute vote -n ch06 -o jsonpath='{.spec.rules[0].backendRefs}'
[{"group":"","kind":"Service","name":"vote-v1","port":8080,"weight":0},{"group":"","kind":"Service","name":"vote-v2","port":8080,"weight":100}]
```

Nenhum pedido falhou em nenhum passo.

## Explanation

- **O Envoy escolhe o backend de cada pedido ao acaso, com probabilidade proporcional ao `weight`.** Por isso os números ficam perto da percentagem, mas não exatos: 181/19 em vez de 180/20, e 101/99 em vez de 100/100. Com mais pedidos, ficavam mais perto.
- **O peso não depende do número de réplicas.** O vote 1.0 tem 3 Pods e o 2.0 tem 1. Se as duas versões estivessem atrás de um só Service, o tráfego dividia-se por Pods (75/25). Com dois Services e `weight`, a divisão é a que escolho na HTTPRoute (90/10), independentemente de quantos Pods há de cada lado. Para controlar o canary, basta mudar um número, sem mexer nas réplicas.
- **Mudar de passo é só um `kubectl apply`.** A rota é atualizada em segundos e sem downtime, e voltar atrás (rollback) é aplicar outra vez `route-90-10.yaml`, ou pôr `weight: 0` no 2.0.
- **Com `weight: 0`, o Service do 1.0 continua na rota, mas não recebe nada.** Os Pods do 1.0 continuam a correr, prontos para um rollback imediato. Quando o 2.0 estiver confirmado, apagam-se o `vote-v1` e o seu `backendRef`.

Num canary a sério, entre cada passo verifica-se se a versão nova se porta bem (taxa de erros, latência) antes de lhe dar mais tráfego. Ferramentas como Argo Rollouts ou Flagger automatizam estes passos e voltam atrás sozinhas quando as métricas pioram.

## AI usage

Usei o Claude Code (Claude Opus 5.5) para escrever os manifestos e o `count.sh`, correr os três passos e escrever este README. As contagens são as reais.

O que decidi: corri o desafio num namespace e num Gateway próprios (`ch06` e `canary`), para não alterar o Gateway `voting` do exercício 06, que o formador verifica ao vivo. Pus 3 réplicas no 1.0 e 1 no 2.0, de propósito, para mostrar que a divisão do tráfego vem do `weight` e não do número de Pods. Pus `enableServiceLinks: false` nos Deployments, pelo mesmo motivo do exercício 05.
