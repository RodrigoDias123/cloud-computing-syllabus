# Session 09: Terraform II, variables and workspaces — challenge

## Challenge (optional)

Folder: `exercises/09-workspaces/challenge/`

**Goal.** Make the configuration refuse an unsafe production environment.

**Tasks.**

1. Add a third workspace, `prod`.
2. Add a `precondition` (in a `lifecycle` block) or a `check` block so that `plan` fails in `prod` when the cluster has fewer than 2 nodes, and passes in `dev` with 1.
3. Explain the difference between a `validation`, a `precondition` and a `check`, and when each one stops a run.

**Deliverables.** The `.tf` files and a `README.md` with the outputs and the explanation.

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
