# Session 04: Kubernetes I — challenge

## Challenge (optional)

Folder: `exercises/04-k8s-basics/challenge/`

**Goal.** Measure whether a rolling update really has no downtime.

**Tasks.**

1. From a temporary Pod, request `http://vote` in a loop (one request every 0.1 s) and count the failed requests, while you update vote from `1.0` to `2.0`.
2. Repeat with the rolling update strategy set to `maxUnavailable: 0, maxSurge: 1`, and then to `maxUnavailable: 2, maxSurge: 0`.
3. Explain the results. What would a readiness probe (session 05) change?

**Deliverables.** The manifests of each run, the loop you used, and a `README.md` with the counts and the explanation.

---

# Submission

Cluster `lab` (minikube, 2 nós), namespace `ch04`, para não mexer na app do exercício 06 (namespace `voting`). Imagens `vote:1.0` e `vote:2.0` do exercício 04. Não há Redis neste namespace: o vote serve a página (`GET /`) na mesma, que é o que o loop pede.

## Files

| File | What it is |
|------|------------|
| `service.yaml` | Service `vote` (porta 80 → 8080), igual ao do exercício 04. |
| `vote-default.yaml` | Run 1: o Deployment do exercício 04, sem `strategy` (por omissão `maxSurge: 25%`, `maxUnavailable: 25%`). |
| `vote-surge.yaml` | Run 2: `maxUnavailable: 0`, `maxSurge: 1`. |
| `vote-unavailable.yaml` | Run 3: `maxUnavailable: 2`, `maxSurge: 0`. |
| `vote-readiness.yaml` | Run 4 (extra, tarefa 3): o run 2 com uma readiness probe em `/healthz`. |
| `vote-prestop.yaml` | Run 5 (extra, tarefa 3): o run 4 com `preStop` de 5 s. |
| `loop.sh` | O loop que corre dentro do Pod temporário: 400 pedidos a `http://vote`, um a cada 0.1 s, e uma linha por pedido com a hora e o código HTTP (`000` = sem resposta em 1 s). |
| `run.sh` | Uma medição: aplica o manifesto com `vote:1.0`, arranca o Pod do loop, 5 s depois faz `kubectl set image ... vote=vote:2.0`, espera pelo fim do loop e conta os pedidos que não deram `200`. |
| `results-*.txt` | O output do loop na última medição de cada manifesto. |

## Commands

```bash
cd exercises/04-k8s-basics/challenge
./run.sh vote-default.yaml
./run.sh vote-surge.yaml
./run.sh vote-unavailable.yaml
./run.sh vote-readiness.yaml
./run.sh vote-prestop.yaml
kubectl delete namespace ch04
```

O Pod temporário do `run.sh`:

```bash
kubectl run -n ch04 loop-<manifesto> --restart=Never --image=curlimages/curl:8.23.0 \
  --command -- sh -c "$(cat loop.sh)" loop 400
```

## Evidence

Corri cada manifesto 3 vezes (400 pedidos por medição, cerca de 50 s de loop):

| Run | Strategy | Falhas (3 medições) | Rollout |
|-----|----------|---------------------|---------|
| 1 | por omissão (25% / 25%) | 3, 3, 5 | 1–2 s |
| 2 | `maxUnavailable: 0`, `maxSurge: 1` | 7, 5, 3 | 1–2 s |
| 3 | `maxUnavailable: 2`, `maxSurge: 0` | 4, 3, 3 | 1 s |
| 4 | run 2 + readiness probe | 0, 4, 1 | 3–4 s |
| 5 | run 4 + `preStop` 5 s | **0, 0, 0** | 3–4 s |

Exemplo do output do `run.sh` (primeira medição de cada um):

```
===== vote-default.yaml
rollout para 2.0 demorou 1 s
vote-default.yaml: 400 pedidos, 3 falhados
      3 000
===== vote-surge.yaml
rollout para 2.0 demorou 2 s
vote-surge.yaml: 400 pedidos, 7 falhados
      7 000
===== vote-unavailable.yaml
rollout para 2.0 demorou 1 s
vote-unavailable.yaml: 400 pedidos, 4 falhados
      4 000
```

Todas as falhas são `000`: o pedido não teve resposta (ligação recusada ou cortada), nunca um erro HTTP do vote. Acontecem todas nos segundos do rollout. Por exemplo, a 3.ª medição do run 1:

```
20:49:24 000
20:49:28 000
20:49:28 000
20:49:30 000
20:49:30 000
```

## Explanation

**Nenhuma das três estratégias dá zero downtime, e a diferença entre elas é ruído** (3 a 7 falhas em 400 pedidos em todas). A estratégia não é o problema: falta ao Kubernetes saber quando um Pod está mesmo pronto.

- **Sem readiness probe, um Pod conta como pronto assim que o container arranca.** O uvicorn ainda demora um instante a abrir a porta 8080, mas o Pod já entrou no Service. Os pedidos que lhe calham nesse instante dão `connection refused`.
- **O Pod antigo começa a parar ao mesmo tempo que é retirado do Service.** O kube-proxy de cada nó demora uns milissegundos a deixar de lhe enviar pedidos, e os que chegam nesse intervalo encontram o processo a fechar.
- **O run 1 e o run 2 são praticamente iguais.** Com 3 réplicas, os 25% por omissão dão `maxSurge` = 1 (arredonda para cima) e `maxUnavailable` = 0 (arredonda para baixo).
- **O `maxUnavailable: 2, maxSurge: 0` apaga 2 dos 3 Pods antigos antes de criar os novos.** Durante esse tempo fica 1 Pod a atender tudo. Com este tráfego (10 pedidos por segundo) um Pod chega, por isso não se vê mais falhas. Com carga real, era a estratégia com mais risco: menos capacidade durante o update. É a escolha quando não há recursos para Pods extra.

**O que muda a readiness probe (run 4).** O Pod novo só entra no Service quando `/healthz` responde, ou seja, quando o uvicorn já aceita pedidos. Acabam as falhas do lado dos Pods novos. O rollout fica um pouco mais lento (3–4 s em vez de 1–2 s), porque o Kubernetes espera que cada Pod novo esteja pronto antes de apagar um antigo. Mas sobram 0 a 4 falhas, do lado dos Pods antigos a terminar.

**O `preStop` (run 5) resolve o resto.** Quando o Pod antigo recebe ordem para parar, o `preStop: sleep 5` atrasa o `SIGTERM` 5 segundos. Nesse tempo, o Pod já saiu do Service, o kube-proxy deixa de lhe enviar pedidos, e só depois o processo fecha. Com a readiness probe e o `preStop` juntos, as 3 medições deram **0 falhas**.

Conclusão: o rolling update só tem zero downtime com uma readiness probe (o Pod só recebe tráfego quando está pronto) e um encerramento gracioso (o Pod só pára depois de sair do Service). A `strategy` controla a velocidade e a capacidade durante o update, mas não garante zero falhas.

## AI usage

Usei o Claude Code (Claude Opus 5.5) para escrever os manifestos, o `loop.sh` e o `run.sh`, correr as medições e escrever este README. Os números são os outputs reais das medições no cluster `lab`.

O que acrescentei em relação ao enunciado: como as três estratégias deram resultados parecidos e uma medição só é pouco, repeti cada uma 3 vezes. Para responder à tarefa 3 com dados, e não só com teoria, medi também com a readiness probe (run 4) e, como ainda sobravam falhas, com o `preStop` (run 5). Usei `/healthz` e não `/readyz` na probe, porque o `/readyz` testa o Redis, que não existe no namespace `ch04`.
