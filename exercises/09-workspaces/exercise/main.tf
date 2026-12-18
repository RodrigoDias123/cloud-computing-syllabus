# Session 09 tutorial: variables, validation, locals and workspaces, with a
# local file instead of a cluster so it runs in seconds.
#   terraform init
#   terraform workspace new dev
#   terraform apply
#   terraform workspace new staging
#   terraform apply

terraform {
  required_version = "~> 1.17.0"

  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

variable "team" {
  description = "Team that owns the environment."
  type        = string
  default     = "platform"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,19}$", var.team))
    error_message = "team must be 2 to 20 lowercase letters, digits or hyphens, starting with a letter."
  }
}

locals {
  # One entry per workspace. Adding an environment means adding one line here.
  settings = {
    dev     = { replicas = 1, log_level = "debug" }
    staging = { replicas = 2, log_level = "info" }
  }

  env = local.settings[terraform.workspace]
}

resource "local_file" "env" {
  filename = "${path.module}/out/${terraform.workspace}.txt"
  content  = <<-EOT
    environment: ${terraform.workspace}
    team: ${var.team}
    replicas: ${local.env.replicas}
    log_level: ${local.env.log_level}
  EOT
}

output "file" {
  value = local_file.env.filename
}
