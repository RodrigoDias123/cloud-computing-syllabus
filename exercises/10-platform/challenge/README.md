# Session 10: Terraform III, the platform — challenge

## Challenge (optional)

Folder: `exercises/10-platform/challenge/`

**Goal.** Install the voting app as a Helm chart, from Terraform, so one `apply` and one `destroy` manage everything.

**Tasks.**

1. Write a Helm chart for the voting app (`helm create` gives the skeleton) with the image tags, the vote options and the replicas of vote in `values.yaml`.
2. Install it from `platform` with a `helm_release` that points to the local chart folder.
3. Change the vote version from `1.0` to `2.0` with a Terraform variable and show the rolling update.
4. Show that `terraform destroy` in `platform` now needs no `kubectl delete` before it.

**Deliverables.** The chart, the updated `infra/platform/`, and a `README.md` with the commands and outputs.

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
