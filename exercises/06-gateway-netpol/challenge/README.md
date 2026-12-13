# Session 06: Kubernetes III, Helm, Gateway API and NetworkPolicies — challenge

> Enunciado copiado do [README da raiz](../../../README.md#session-06-kubernetes-iii-helm-gateway-api-and-networkpolicies). As secções a partir de **Submission** são para tu preencheres.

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

## Files

<!-- TODO: lista cada ficheiro que entregas. -->

## Commands and outputs

<!-- TODO: comandos e outputs, como texto em blocos de código. -->

```text
```

## Explanation

<!-- TODO: a explicação pedida nas tarefas. -->

## AI usage

<!-- TODO: que ferramenta usaste, para quê, e o que mudaste no que ela te deu. -->
