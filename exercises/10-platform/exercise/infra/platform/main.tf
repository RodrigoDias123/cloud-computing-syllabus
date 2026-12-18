# Exercício 10: a plataforma dentro do cluster, numa configuração (e state)
# separada do cluster. Todos os valores do cluster vêm do state de ../cluster,
# lido com terraform_remote_state no mesmo workspace.
#   terraform init
#   terraform workspace select -or-create dev
#   terraform apply

terraform {
  required_version = "~> 1.17.0"

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 3.5"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.1"
    }
  }
}

# ---------------------------------------------------------------------------
# O cluster: lido do state de ../cluster, no mesmo workspace.
# ---------------------------------------------------------------------------

data "terraform_remote_state" "cluster" {
  backend = "local"
  config = {
    # Com o backend local, o workspace default guarda o state em "path" e os
    # outros em "workspace_dir/<workspace>/". Os dois apontam para ../cluster.
    path          = "${path.module}/../cluster/terraform.tfstate"
    workspace_dir = "${path.module}/../cluster/terraform.tfstate.d"
  }
  workspace = terraform.workspace
}

locals {
  cluster = data.terraform_remote_state.cluster.outputs
}

provider "kubernetes" {
  host                   = local.cluster.host
  client_certificate     = local.cluster.client_certificate
  client_key             = local.cluster.client_key
  cluster_ca_certificate = local.cluster.cluster_ca_certificate
}

provider "helm" {
  kubernetes = {
    host                   = local.cluster.host
    client_certificate     = local.cluster.client_certificate
    client_key             = local.cluster.client_key
    cluster_ca_certificate = local.cluster.cluster_ca_certificate
  }
}

# ---------------------------------------------------------------------------
# Variáveis
# ---------------------------------------------------------------------------

variable "namespace" {
  description = "Namespace da aplicação (voting app)."
  type        = string
  default     = "voting"

  validation {
    condition     = can(regex("^[a-z0-9]([-a-z0-9]{0,61}[a-z0-9])?$", var.namespace))
    error_message = "namespace tem de ser um nome DNS válido: letras minúsculas, dígitos e hífens, até 63 caracteres."
  }
}

variable "envoy_gateway_version" {
  description = "Versão fixa do chart do Envoy Gateway."
  type        = string
  default     = "v1.9.3"

  validation {
    condition     = can(regex("^v[0-9]+\\.[0-9]+\\.[0-9]+$", var.envoy_gateway_version))
    error_message = "envoy_gateway_version tem de ser uma versão fixa no formato vX.Y.Z."
  }
}

# ---------------------------------------------------------------------------
# Namespace da aplicação
# ---------------------------------------------------------------------------

resource "kubernetes_namespace_v1" "app" {
  metadata {
    name = var.namespace
    labels = {
      environment = terraform.workspace
    }
  }
}

# ---------------------------------------------------------------------------
# RBAC: uma ServiceAccount que só pode ler Pods no namespace da aplicação.
# ---------------------------------------------------------------------------

resource "kubernetes_service_account_v1" "pod_reader" {
  metadata {
    name      = "pod-reader"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }
}

resource "kubernetes_role_v1" "pod_reader" {
  metadata {
    name      = "pod-reader"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  rule {
    api_groups = [""]
    resources  = ["pods"]
    verbs      = ["get", "list", "watch"]
  }
}

resource "kubernetes_role_binding_v1" "pod_reader" {
  metadata {
    name      = "pod-reader"
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "Role"
    name      = kubernetes_role_v1.pod_reader.metadata[0].name
  }

  subject {
    kind      = "ServiceAccount"
    name      = kubernetes_service_account_v1.pod_reader.metadata[0].name
    namespace = kubernetes_namespace_v1.app.metadata[0].name
  }
}

# ---------------------------------------------------------------------------
# Envoy Gateway, com o Helm, no namespace envoy-gateway-system. A NetworkPolicy
# frontends-from-gateway (k8s/netpol.yaml) só deixa entrar tráfego deste
# namespace. O namespace é um recurso do Terraform para o destroy o apagar.
# ---------------------------------------------------------------------------

resource "kubernetes_namespace_v1" "envoy_gateway" {
  metadata {
    name = "envoy-gateway-system"
  }
}

resource "helm_release" "envoy_gateway" {
  name       = "eg"
  repository = "oci://docker.io/envoyproxy"
  chart      = "gateway-helm"
  version    = var.envoy_gateway_version
  namespace  = kubernetes_namespace_v1.envoy_gateway.metadata[0].name

  wait    = true
  timeout = 600
}

# ---------------------------------------------------------------------------
# Outputs
# ---------------------------------------------------------------------------

output "namespace" {
  description = "Namespace da aplicação."
  value       = kubernetes_namespace_v1.app.metadata[0].name
}

output "service_account" {
  description = "ServiceAccount que só lê Pods."
  value       = "system:serviceaccount:${kubernetes_namespace_v1.app.metadata[0].name}:${kubernetes_service_account_v1.pod_reader.metadata[0].name}"
}

output "envoy_gateway" {
  description = "Release e versão do chart do Envoy Gateway."
  value       = "${helm_release.envoy_gateway.name} ${helm_release.envoy_gateway.version} em ${helm_release.envoy_gateway.namespace}"
}
