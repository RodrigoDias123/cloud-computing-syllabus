# Session 08: Terraform I, infrastructure as code — challenge

## Challenge (optional)

Folder: `exercises/08-terraform/challenge/`

**Goal.** Change Terraform code without destroying what it manages.

**Tasks.**

1. Add `lifecycle { prevent_destroy = true }` to the cluster and show what `terraform destroy` does.
2. Rename the resource (`minikube_cluster.app` to `minikube_cluster.main`). Show the plan without anything else (the cluster would be replaced), then add a `moved` block and show that the plan has no changes.
3. Save a plan to a file (`terraform plan -out`), show it with `terraform show -json`, and use `jq` to list the addresses of the resources it would change.

**Deliverables.** `main.tf` and a `README.md` with the commands and outputs.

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
