variable "project" {
  description = "Prefix of the network names."
  type        = string
}

variable "frontend_subnet" {
  description = "Subnet of the frontend network."
  type        = string
}

variable "backend_subnet" {
  description = "Subnet of the backend network."
  type        = string
}

variable "labels" {
  description = "Labels added to both networks."
  type        = map(string)
  default     = {}
}

# Public-like network: the proxy publishes its port here, containers can reach the Internet
resource "docker_network" "frontend" {
  name   = "${var.project}-frontend"
  driver = "bridge"

  # gateway set explicitly: Docker always fills it in, so leaving it empty
  # made Terraform replace the network on every apply (perpetual diff)
  ipam_config {
    subnet  = var.frontend_subnet
    gateway = cidrhost(var.frontend_subnet, 1)
  }

  dynamic "labels" {
    for_each = merge(var.labels, { tier = "frontend" })
    content {
      label = labels.key
      value = labels.value
    }
  }
}

# Private network: internal = true -> no gateway to the outside, no Internet
resource "docker_network" "backend" {
  name     = "${var.project}-backend"
  driver   = "bridge"
  internal = true

  ipam_config {
    subnet  = var.backend_subnet
    gateway = cidrhost(var.backend_subnet, 1)
  }

  dynamic "labels" {
    for_each = merge(var.labels, { tier = "backend" })
    content {
      label = labels.key
      value = labels.value
    }
  }
}

output "frontend_name" {
  description = "Name of the frontend network."
  value       = docker_network.frontend.name
}

output "backend_name" {
  description = "Name of the backend network."
  value       = docker_network.backend.name
}

output "frontend_id" {
  description = "ID of the frontend network."
  value       = docker_network.frontend.id
}

output "backend_id" {
  description = "ID of the backend network."
  value       = docker_network.backend.id
}
