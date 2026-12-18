# Session 10 tutorial, step 1: the cluster, in its own configuration and state.

terraform {
  required_version = "~> 1.17.0"

  required_providers {
    minikube = {
      source  = "scott-the-programmer/minikube"
      version = "~> 0.8.0"
    }
  }
}

provider "minikube" {
  kubernetes_version = "v1.37.2"
}

resource "minikube_cluster" "this" {
  cluster_name = "tutorial10-${terraform.workspace}"
  driver       = "docker"
  nodes        = 1
  cpus         = "2"
  memory       = "2048mb"
}

output "host" {
  value = minikube_cluster.this.host
}

output "client_certificate" {
  value     = minikube_cluster.this.client_certificate
  sensitive = true
}

output "client_key" {
  value     = minikube_cluster.this.client_key
  sensitive = true
}

output "cluster_ca_certificate" {
  value     = minikube_cluster.this.cluster_ca_certificate
  sensitive = true
}
