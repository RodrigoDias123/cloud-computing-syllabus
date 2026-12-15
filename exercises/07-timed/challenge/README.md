# Session 07: Kubernetes IV, scheduling, RBAC and securityContext — challenge

> Enunciado copiado do [README da raiz](../../../README.md#session-07-kubernetes-iv-scheduling-rbac-and-securitycontext). As secções a partir de **Submission** são para tu preencheres.

## Challenge (optional)

Folder: `exercises/07-timed/challenge/`

**Goal.** Take a node out of service without taking the voting app down, and see what local storage costs.

**Starting point.** The voting app running in `voting` (exercise 06) on the 2-node `lab` cluster.

**Tasks.**

1. Label `lab-m02` and pin PostgreSQL to it with a `nodeSelector`. Taint `lab-m01` so only vote can run there, and add the toleration to vote.
2. Create a PodDisruptionBudget that keeps at least 2 vote Pods running.
3. Drain `lab-m02`. Record which Pods move, which stay `Pending`, and why. Check whether votes still reach result during the drain.
4. Uncordon the node and record how long the voting app takes to work again.

**Deliverables.** The manifests and a `README.md` with the commands, the outputs and the explanation.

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
