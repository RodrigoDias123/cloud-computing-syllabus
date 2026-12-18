# Session 10 tutorial, step 2: what goes inside the cluster, in a second
# configuration that reads the cluster's outputs from its state.

terraform {
  required_version = "~> 1.17.0"

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 3.5"
    }
  }
}

data "terraform_remote_state" "cluster" {
  backend = "local"
  config = {
    # With a local backend, the default workspace keeps its state in "path"
    # and every other workspace in "workspace_dir/<workspace>/". Both are
    # relative to this folder, so both have to point at ../cluster.
    path          = "${path.module}/../cluster/terraform.tfstate"
    workspace_dir = "${path.module}/../cluster/terraform.tfstate.d"
  }
  # Read the state of the same workspace as this configuration.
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

variable "namespace" {
  description = "Namespace for the application."
  type        = string
  default     = "tutorial"
}

resource "kubernetes_namespace_v1" "app" {
  metadata {
    name = var.namespace
    labels = {
      environment = terraform.workspace
    }
  }
}

output "namespace" {
  value = kubernetes_namespace_v1.app.metadata[0].name
}
