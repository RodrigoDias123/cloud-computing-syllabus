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
