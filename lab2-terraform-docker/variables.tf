variable "project" {
  description = "Project name: prefix of every object and value of the project label."
  type        = string
  default     = "notes"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,19}$", var.project))
    error_message = "project: 2-20 chars, lowercase letters, digits and '-', starting with a letter."
  }
}

variable "proxy_port" {
  description = "Port published on dockerhost for the Nginx proxy."
  type        = number
  default     = 8080

  validation {
    condition     = var.proxy_port >= 1024 && var.proxy_port <= 65535
    error_message = "proxy_port must be between 1024 and 65535 (no privileged port, no root needed)."
  }
}

variable "frontend_subnet" {
  description = "Subnet of the public-like frontend network."
  type        = string
  default     = "172.30.1.0/24"

  validation {
    condition     = can(cidrnetmask(var.frontend_subnet)) && startswith(var.frontend_subnet, "172.")
    error_message = "frontend_subnet must be a valid private CIDR in 172.16.0.0/12 (e.g. 172.30.1.0/24)."
  }
}

variable "backend_subnet" {
  description = "Subnet of the internal backend network (no Internet)."
  type        = string
  default     = "172.30.2.0/24"

  validation {
    condition     = can(cidrnetmask(var.backend_subnet)) && startswith(var.backend_subnet, "172.")
    error_message = "backend_subnet must be a valid private CIDR in 172.16.0.0/12 (e.g. 172.30.2.0/24)."
  }
}

variable "docker_host" {
  description = "Docker daemon address: unix socket on dockerhost, or ssh://ubuntu@192.168.56.20 from the laptop."
  type        = string
  default     = "unix:///var/run/docker.sock"

  validation {
    condition     = can(regex("^(unix|ssh|tcp)://", var.docker_host))
    error_message = "docker_host must start with unix://, ssh:// or tcp://."
  }
}

variable "host_ip" {
  description = "Host-only IP of dockerhost (used in the outputs)."
  type        = string
  default     = "192.168.56.20"

  validation {
    condition     = can(cidrhost("${var.host_ip}/32", 0))
    error_message = "host_ip must be an IPv4 address."
  }
}

variable "postgres_tag" {
  description = "Pinned PostgreSQL image tag (never 'latest')."
  type        = string
  default     = "16-alpine"

  validation {
    condition     = var.postgres_tag != "latest"
    error_message = "Pin a version: 'latest' is not reproducible."
  }
}

variable "nginx_tag" {
  description = "Pinned Nginx image tag (never 'latest')."
  type        = string
  default     = "1.27-alpine"

  validation {
    condition     = var.nginx_tag != "latest"
    error_message = "Pin a version: 'latest' is not reproducible."
  }
}

variable "db_name" {
  description = "PostgreSQL database name."
  type        = string
  default     = "notes"
}

variable "db_user" {
  description = "PostgreSQL user of the application."
  type        = string
  default     = "notes"
}
