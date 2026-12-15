# Session 08: Terraform I, infrastructure as code — exercise

## Exercise (individual)

Folder: `exercises/08-terraform/exercise/`

**Goal.** Create the cluster the voting app needs with Terraform, and destroy it without leaving anything behind.

**Starting point.** An empty folder:

```bash
mkdir -p exercises/08-terraform/exercise
```

**Tasks.**

1. Write `main.tf` with `required_version` and `required_providers` with fixed versions (an exact version, or a `~>` constraint on the patch level as in the tutorial; the lock file records the exact one), and a `minikube_cluster` named `app` with the docker driver, 2 nodes, the Calico CNI and the addon `storage-provisioner-rancher`. The addon `default-storageclass` must not be enabled (check with `minikube addons list -p app`).
2. Add outputs with the `host` of the cluster, and with the client certificate, client key and CA certificate marked `sensitive`.
3. Write a `.gitignore` that leaves out the state and `.terraform/`. Commit `.terraform.lock.hcl`.
4. In the README:
   - change `cpus`, `memory` or `nodes`, paste the plan, and explain whether the change is made in place or by replacement;
   - paste the output of `minikube profile list` after `terraform destroy`.

**Deliverables.**

- `main.tf`, `.terraform.lock.hcl`, `.gitignore`.
- `README.md` with the commands and the answers to task 4.

**Done when.** `terraform init` and `terraform apply` work on a clean clone, the cluster has 2 nodes, no state is in Git, and `destroy` leaves no cluster. Live check: task 1 (`kubectl get nodes` after `apply`).

---

# Submission

O cluster `app` para a voting app: minikube com o driver docker, 2 nós, Calico e o addon `storage-provisioner-rancher`.

## Files

| File | What it is |
|------|------------|
| `main.tf` | Versões fixas do Terraform (`~> 1.17.0`) e do provider (`~> 0.8.0`), o `minikube_cluster.app` e os outputs `host`, `client_certificate`, `client_key` e `cluster_ca_certificate` (os três últimos `sensitive`). |
| `.terraform.lock.hcl` | A versão exata do provider (`0.8.1`) e os seus hashes. Vai para o Git. |
| `.gitignore` | Deixa de fora o state e a pasta `.terraform/`. |

## Commands

A partir da raiz do repositório. Antes parei o cluster `lab` (`minikube stop -p lab`) para libertar memória.

```bash
cd exercises/08-terraform/exercise
terraform init
terraform fmt -check
terraform validate
terraform plan
terraform apply

# Tarefa 1
kubectl get nodes
minikube addons list -p app
kubectl get storageclass

# Tarefa 2
terraform output

# Tarefa 4: com memory = "3072mb" no main.tf (só plan, sem apply)
terraform plan

# Tarefa 4: depois de repor o main.tf
terraform destroy
minikube profile list
```

## Evidence

### Tarefas 1 e 2: o cluster e os outputs

```
minikube_cluster.app: Creation complete after 19s [id=app]
Apply complete! Resources: 1 added, 0 changed, 0 destroyed.

$ kubectl get nodes
NAME      STATUS   ROLES           AGE   VERSION
app       Ready    control-plane   36s   v1.37.2
app-m02   Ready    <none>          27s   v1.37.2

$ minikube addons list -p app | grep -E "default-storageclass|storage-provisioner"
│ default-storageclass        │ app     │ disabled   │ Kubernetes         │
│ storage-provisioner         │ app     │ disabled   │ minikube           │
│ storage-provisioner-rancher │ app     │ enabled ✅ │ 3rd party (Rancher) │

$ kubectl get storageclass
NAME                   PROVISIONER                RECLAIMPOLICY   VOLUMEBINDINGMODE      ALLOWVOLUMEEXPANSION   AGE
local-path (default)   rancher.io/local-path      Delete          WaitForFirstConsumer   false                  7s
standard               k8s.io/minikube-hostpath   Delete          Immediate              false                  7s

$ terraform output
client_certificate = <sensitive>
client_key = <sensitive>
cluster_ca_certificate = <sensitive>
host = "https://192.168.67.2:8443"

$ terraform state list
minikube_cluster.app
```

Os dois Pods `calico-node`, um por nó, ficaram `Ready`. Com o `default-storageclass` desligado, a `local-path` é a única StorageClass por omissão.

Um segundo `terraform plan`, sem mudar nada no ficheiro, responde `No changes. Your infrastructure matches the configuration.` O Terraform compara o `main.tf` com o que existe e só age se houver diferenças.

### Tarefa 3: o state fica fora do Git

```
$ git check-ignore -v terraform.tfstate terraform.tfstate.backup .terraform
exercises/08-terraform/exercise/.gitignore:2:*.tfstate	terraform.tfstate
exercises/08-terraform/exercise/.gitignore:3:*.tfstate.*	terraform.tfstate.backup
exercises/08-terraform/exercise/.gitignore:5:.terraform/	.terraform
```

Os outputs `sensitive` não aparecem no terminal, mas estão em texto simples no state. É por isso que o state não pode ir para o Git.

### Tarefa 4: mudar a memória do cluster

`memory` de `"2048mb"` para `"3072mb"`:

```
Terraform used the selected providers to generate the following execution
plan. Resource actions are indicated with the following symbols:
-/+ destroy and then create replacement

Terraform will perform the following actions:

  # minikube_cluster.app must be replaced
-/+ resource "minikube_cluster" "app" {
      - apiserver_ips              = [] -> null
      ~ apiserver_names            = [] -> (known after apply)
      ~ apiserver_port             = 8443 -> (known after apply)
      ~ client_certificate         = (sensitive value)
      ~ client_key                 = (sensitive value)
      ~ cluster_ca_certificate     = (sensitive value)
      - dns_servers                = [] -> null
      - extra_config               = [] -> null
      ~ host                       = "https://192.168.67.2:8443" -> (known after apply)
      ~ hyperkit_vsock_ports       = [] -> (known after apply)
      ~ id                         = "app" -> (known after apply)
      ~ insecure_registry          = [] -> (known after apply)
      ~ iso_url                    = [
          - "https://github.com/kubernetes/minikube/releases/download/v1.39.0/minikube-v1.39.0-arm64.iso",
        ] -> (known after apply)
      ~ memory                     = "2048mb" -> "3072mb" # forces replacement
      + network                    = (known after apply)
      ~ nfs_share                  = [] -> (known after apply)
      ~ ports                      = [] -> (known after apply)
      ~ registry_mirror            = [] -> (known after apply)
        # (77 unchanged attributes hidden)
    }

Plan: 1 to add, 0 to change, 1 to destroy.

Changes to Outputs:
  ~ client_certificate     = (sensitive value)
  ~ client_key             = (sensitive value)
  ~ cluster_ca_certificate = (sensitive value)
  ~ host                   = "https://192.168.67.2:8443" -> (known after apply)
```

**A alteração é feita por substituição, não no sítio.** Vê-se em três sítios: o símbolo `-/+`, o `# forces replacement` ao lado de `memory`, e a última linha (`1 to add, 0 to change, 1 to destroy`). O provider não sabe mudar a memória de um cluster que já existe, por isso o Terraform apaga-o e cria outro.

O mesmo acontece ao mudar `cpus` (`"2"` → `"3"`) ou `nodes` (`2` → `3`): os dois planos dizem `# forces replacement`.

Um `apply` deste plano perdia tudo o que estivesse no cluster: a app, os Secrets e também os votos. No exercício 05 os votos sobreviveram porque só o **Pod** do PostgreSQL foi apagado, e o volume ficou. Aqui o volume está no disco de um nó, e os nós são apagados com o **cluster**. O endereço e os certificados também podem mudar. Por isso se lê sempre o plano antes do `apply`.

### Tarefa 4: depois do `terraform destroy`

```
minikube_cluster.app: Destroying... [id=app]
minikube_cluster.app: Destruction complete after 15s
Destroy complete! Resources: 1 destroyed.

$ minikube profile list
┌──────────┬────────┬────────────┬──────────────┬─────────┬─────────┬───────┬────────────────┬────────────────────┐
│ PROFILE  │ DRIVER │  RUNTIME   │      IP      │ VERSION │ STATUS  │ NODES │ ACTIVE PROFILE │ ACTIVE KUBECONTEXT │
├──────────┼────────┼────────────┼──────────────┼─────────┼─────────┼───────┼────────────────┼────────────────────┤
│ lab      │ docker │ containerd │ 192.168.49.2 │ v1.37.0 │ Stopped │ 2     │                │                    │
│ minikube │ docker │ containerd │ 192.168.58.2 │ v1.37.0 │ Stopped │ 1     │ *              │                    │
└──────────┴────────┴────────────┴──────────────┴─────────┴─────────┴───────┴────────────────┴────────────────────┘
```

O `app` desapareceu, e o `terraform state list` já não mostra nada. O `lab` (sessões 04 a 07) e o `minikube` não foram criados por este Terraform: não estão no state, por isso o `destroy` não lhes tocou.

## AI usage

Usei o Claude Code (Claude Opus 5.5), que escreveu o `main.tf`, o `.gitignore` e este README, e me explicou o Terraform passo a passo.

Corri eu, no meu terminal, o `init`, o `validate`, o `plan`, o `apply`, a alteração de `memory` e o `destroy`. Os tempos, os nós, os addons, os outputs e o resultado do `destroy` são dessa execução. O Claude tinha corrido antes o mesmo ciclo. São dessa execução dele o `kubectl get storageclass`, os planos de `cpus` e `nodes`, e o texto completo do plano de `memory`, que no meu terminal deu o mesmo resultado (`1 to add, 0 to change, 1 to destroy`).

O que corrigi ao aprender: pensava que os votos sobreviviam à substituição do cluster, como no exercício 05, mas o volume é apagado com o nó.
