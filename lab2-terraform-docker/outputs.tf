output "url_from_host" {
  description = "Open this URL from the laptop (host-only network)."
  value       = "http://${var.host_ip}:${var.proxy_port}/"
}

output "healthz_on_vm" {
  description = "Health check from dockerhost itself."
  value       = "curl -s localhost:${var.proxy_port}/healthz"
}

output "containers" {
  description = "Names of the three containers."
  value       = [docker_container.proxy.name, docker_container.app.name, docker_container.db.name]
}

output "networks" {
  description = "Docker networks and their subnets."
  value = {
    frontend = "${module.networks.frontend_name} ${var.frontend_subnet}"
    backend  = "${module.networks.backend_name} ${var.backend_subnet} (internal)"
  }
}

output "volume" {
  description = "Volume holding the PostgreSQL data."
  value       = docker_volume.pgdata.name
}

output "db_password" {
  description = "Hidden in the CLI output, but still stored in clear text in terraform.tfstate."
  value       = random_password.db.result
  sensitive   = true
}
