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

## Files

| File | What it is |
|------|------------|
| `main.tf` | Um único `minikube_cluster`. As variáveis (`name_prefix`, `nodes`, `cpus`, `memory_mb`, `kubernetes_version`) têm `description` e `validation`; o mapa `local.settings`, indexado por `terraform.workspace`, dá 1 nó a `dev` e 2 a `staging`. O nome do cluster é `app-<workspace>`. |
| `.terraform.lock.hcl` | Versões e hashes exatos do provider minikube, para todos usarem o mesmo. |
| `.gitignore` | Deixa de fora o state (`*.tfstate`, `terraform.tfstate.d/`), que tem os certificados do cluster, e a pasta `.terraform/`. |
| `README.md` | Este ficheiro: comandos, outputs e resposta à tarefa 4. |

## Commands

```bash
cd exercises/09-workspaces/exercise
terraform init

# dev (1 nó)
terraform workspace new dev
terraform apply
terraform workspace list
terraform workspace show
kubectl get nodes
minikube profile list
terraform destroy

# staging (2 nós)
terraform workspace new staging
terraform apply
terraform workspace list
terraform workspace show
kubectl get nodes
minikube profile list
terraform destroy
```

## Evidence

Cada ambiente foi criado e destruído à vez, nunca os dois ao mesmo tempo.

### dev (1 nó)

```text
$ terraform workspace list
  default
* dev
  staging

$ terraform workspace show
dev

$ kubectl get nodes
NAME      STATUS   ROLES           AGE   VERSION
app-dev   Ready    control-plane   10s   v1.37.2

$ minikube profile list
┌─────────┬────────┬─────────┬──────────────┬─────────┬─────────┬───────┬────────────────┬────────────────────┐
│ PROFILE │ DRIVER │ RUNTIME │      IP      │ VERSION │ STATUS  │ NODES │ ACTIVE PROFILE │ ACTIVE KUBECONTEXT │
├─────────┼────────┼─────────┼──────────────┼─────────┼─────────┼───────┼────────────────┼────────────────────┤
│ app-dev │ docker │ docker  │ 192.168.58.2 │ v1.37.2 │ Running │ 1     │                │ *                  │
└─────────┴────────┴─────────┴──────────────┴─────────┴─────────┴───────┴────────────────┴────────────────────┘

$ terraform output
cluster_name = "app-dev"
nodes = 1
workspace = "dev"

$ terraform destroy
Destroy complete! Resources: 1 destroyed.
```

### staging (2 nós)

```text
$ terraform workspace list
  default
  dev
* staging

$ terraform workspace show
staging

$ kubectl get nodes
NAME              STATUS   ROLES           AGE   VERSION
app-staging       Ready    control-plane   44s   v1.37.2
app-staging-m02   Ready    <none>          10s   v1.37.2

$ minikube profile list
┌─────────────┬────────┬─────────┬──────────────┬─────────┬─────────┬───────┬────────────────┬────────────────────┐
│   PROFILE   │ DRIVER │ RUNTIME │      IP      │ VERSION │ STATUS  │ NODES │ ACTIVE PROFILE │ ACTIVE KUBECONTEXT │
├─────────────┼────────┼─────────┼──────────────┼─────────┼─────────┼───────┼────────────────┼────────────────────┤
│ app-staging │ docker │ docker  │ 192.168.49.2 │ v1.37.2 │ Running │ 2     │                │ *                  │
└─────────────┴────────┴─────────┴──────────────┴─────────┴─────────┴───────┴────────────────┴────────────────────┘

$ terraform output
cluster_name = "app-staging"
nodes = 2
workspace = "staging"

$ terraform destroy
Destroy complete! Resources: 1 destroyed.
```

### Validation

A validação da variável `nodes` recusa valores fora de 1 a 3:

```text
$ terraform plan -var nodes=5
Planning failed. Terraform encountered an error while generating this plan.

Error: Invalid value for variable

  on main.tf line 27:
  27: variable "nodes" {
    ├────────────────
    │ var.nodes is 5

nodes tem de estar entre 1 e 3.

This was checked by the validation rule at main.tf:32,3-13.
```

O workspace `default` não tem entrada em `local.settings`, por isso não cria nada por engano:

```text
$ terraform workspace select default && terraform plan
Error: Invalid index

  on main.tf line 82, in locals:
  82:   env          = local.settings[terraform.workspace]
    ├────────────────
    │ local.settings is object with 2 attributes
    │ terraform.workspace is "default"

The given key does not identify an element in this collection value.
```

## Quando um workspace por ambiente não chega (tarefa 4)

Os workspaces partilham o mesmo código, o mesmo backend e as mesmas credenciais, e só mudam os valores. Isso não chega quando produção tem de estar isolada: com outra conta ou outras credenciais, com um state a que só algumas pessoas acedem, ou com recursos que dev não tem. Basta um `terraform destroy` com o workspace errado selecionado para apagar produção. Nesse caso faria uma pasta por ambiente (`envs/dev`, `envs/prod`), cada uma com o seu backend e as suas credenciais, todas a chamar o mesmo módulo partilhado.

## AI usage

Usei o Claude Code  para correr os testes (apply/destroy de cada workspace e a validação) e para preencher este README com os outputs. Revi o código e confirmei os outputs: `app-dev` com 1 nó e `app-staging` com 2.
