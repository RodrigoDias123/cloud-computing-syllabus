# Cluster do exercício 10 (o do exercício 09): dev com 1 nó, staging com 2, a partir do mesmo código.

terraform {
  required_version = "~> 1.17.0"

  required_providers {
    minikube = {
      source  = "scott-the-programmer/minikube"
      version = "~> 0.8.0"
    }
  }
}

# ---------------------------------------------------------------------------
# Variáveis: o que pode mudar sem tocar no código.
# ---------------------------------------------------------------------------

variable "name_prefix" {
  description = "Prefixo do nome do cluster. O nome final é <prefixo>-<workspace>."
  type        = string
  default     = "app"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,15}$", var.name_prefix))
    error_message = "name_prefix tem de ter 2 a 16 letras minúsculas, dígitos ou hífens, e começar por uma letra."
  }
}

variable "nodes" {
  description = "Número de nós. Se ficar a null, usa o valor do workspace em local.settings."
  type        = number
  default     = null

  validation {
    condition     = var.nodes == null || (var.nodes >= 1 && var.nodes <= 3)
    error_message = "nodes tem de estar entre 1 e 3."
  }
}

variable "cpus" {
  description = "CPUs de cada nó."
  type        = number
  default     = 2

  validation {
    condition     = var.cpus >= 1 && var.cpus <= 4
    error_message = "cpus tem de estar entre 1 e 4."
  }
}

variable "memory_mb" {
  description = "Memória de cada nó, em MB."
  type        = number
  default     = 2048

  validation {
    condition     = var.memory_mb >= 1800 && var.memory_mb <= 8192
    error_message = "memory_mb tem de estar entre 1800 e 8192 (o minikube precisa de pelo menos 1800 MB)."
  }
}

variable "kubernetes_version" {
  description = "Versão do Kubernetes do cluster."
  type        = string
  default     = "v1.37.2"

  validation {
    condition     = can(regex("^v[0-9]+\\.[0-9]+\\.[0-9]+$", var.kubernetes_version))
    error_message = "kubernetes_version tem de ter o formato vX.Y.Z, por exemplo v1.37.2."
  }
}

# ---------------------------------------------------------------------------
# Valores por ambiente: uma linha por workspace.
# No workspace "default" não há entrada, por isso o plan falha de propósito.
# ---------------------------------------------------------------------------

locals {
  settings = {
    dev     = { nodes = 1 }
    staging = { nodes = 2 }
  }

  env          = local.settings[terraform.workspace]
  nodes        = coalesce(var.nodes, local.env.nodes)
  cluster_name = "${var.name_prefix}-${terraform.workspace}"
}

provider "minikube" {
  kubernetes_version = var.kubernetes_version
}

resource "minikube_cluster" "app" {
  cluster_name = local.cluster_name
  driver       = "docker"
  nodes        = local.nodes
  cni          = "calico"
  cpus         = tostring(var.cpus)
  memory       = "${var.memory_mb}mb"

  # Só este addon. default-storageclass fica de fora, para a "standard" não
  # ser a StorageClass por omissão (ver sessão 05).
  addons = ["storage-provisioner-rancher"]
}

# ---------------------------------------------------------------------------
# Outputs
# ---------------------------------------------------------------------------

output "workspace" {
  description = "Workspace (ambiente) aplicado."
  value       = terraform.workspace
}

output "cluster_name" {
  description = "Nome do cluster (perfil do minikube)."
  value       = minikube_cluster.app.cluster_name
}

output "nodes" {
  description = "Número de nós do cluster."
  value       = local.nodes
}

output "host" {
  description = "Endereço do API server do cluster."
  value       = minikube_cluster.app.host
}

output "client_certificate" {
  description = "Certificado do cliente."
  value       = minikube_cluster.app.client_certificate
  sensitive   = true
}

output "client_key" {
  description = "Chave privada do cliente."
  value       = minikube_cluster.app.client_key
  sensitive   = true
}

output "cluster_ca_certificate" {
  description = "Certificado da CA do cluster."
  value       = minikube_cluster.app.cluster_ca_certificate
  sensitive   = true
}
