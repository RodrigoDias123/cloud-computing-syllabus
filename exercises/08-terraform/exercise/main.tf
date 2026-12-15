# Exercício 08: o cluster da voting app criado com Terraform.
#   terraform init && terraform apply
#   terraform destroy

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

resource "minikube_cluster" "app" {
  cluster_name = "app"
  driver       = "docker"
  nodes        = 2
  cni          = "calico"
  cpus         = "2"
  memory       = "2048mb"

  # Só este addon. default-storageclass fica de fora, para a "standard" não
  # ser a StorageClass por omissão (ver sessão 05).
  addons = ["storage-provisioner-rancher"]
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
