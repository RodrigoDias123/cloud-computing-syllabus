# Session 09: Terraform II, variables and workspaces — exercise

> **Nota sobre o Starting point:** esta pasta já existe (tem este README e os ficheiros com os TODO), por isso `cp -r origem destino` criaria uma subpasta a mais. Usa antes:
>
> ```bash
> cp -rn exercises/08-terraform/exercise/. exercises/09-workspaces/exercise/
> ```
>
> `-n` não substitui os ficheiros que já cá estão: nos que dizem "cola aqui o teu ... do exercício anterior", junta tu o conteúdo.


## Exercise (individual)

Folder: `exercises/09-workspaces/exercise/`

**Goal.** Create a `dev` and a `staging` cluster from the same code.

**Starting point.** Your exercise 08, or its reference solution:

```bash
cp -r exercises/08-terraform/exercise exercises/09-workspaces/exercise
# or: cp -r solutions/08-terraform exercises/09-workspaces/exercise
```

**Tasks.**

1. Turn the values that change between environments into variables with `description` and `validation` (for example, the number of nodes must be between 1 and 3).
2. Add a map in `locals` indexed by `terraform.workspace`: `dev` with 1 node, `staging` with 2 nodes. The cluster name includes the workspace (`app-dev`, `app-staging`).
3. Apply and destroy each environment, one at a time. Paste the output of `terraform workspace list` and of `kubectl get nodes` in each.
4. In the README, in a few lines: one case where a workspace per environment is not enough, and what you would do instead.

**Deliverables.**

- `main.tf` (and any other `.tf` files), `.terraform.lock.hcl`, `.gitignore`.
- `README.md` with the outputs of task 3 and the answer to task 4.

**Done when.** Both environments are created from the same code with no block or value repeated per environment, and each has the right number of nodes. Live check: task 3 (`terraform workspace show` and the cluster name in `minikube profile list`).

Two minikube clusters at the same time use a lot of memory. Destroy one environment before creating the other.

---

# Submission

<!-- TODO: se usares outra aplicação em vez da voting app, diz qual aqui, no topo (ver README da raiz, "The voting app"). -->

## Files

<!-- TODO: lista cada ficheiro que entregas e o que faz. -->

| File | What it is |
|------|------------|
| | |

## Commands

<!-- TODO: os comandos exatos, a correr a partir da raiz do repositório, pela ordem. -->

```bash
```

## Evidence

<!-- TODO: cola aqui o output de cada tarefa pedida em "Deliverables", como texto em blocos de código. -->

```text
```

## AI usage

<!-- TODO: que ferramenta usaste, para quê, e o que mudaste no que ela te deu. -->
