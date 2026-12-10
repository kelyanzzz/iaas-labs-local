locals {
  # Labels put on every object: audit and cleanup with --filter label=project=notes
  labels = {
    project    = var.project
    managed_by = "terraform"
    lab        = "lab2"
  }
  app_context = abspath("${path.module}/../lab-ch4-docker/app")
  app_port    = 5000
}

# ---------- Networks (module) ----------
module "networks" {
  source          = "./modules/networks"
  project         = var.project
  frontend_subnet = var.frontend_subnet
  backend_subnet  = var.backend_subnet
  labels          = local.labels
}

# ---------- Secret: generated, never typed, never in Git ----------
resource "random_password" "db" {
  length  = 24
  special = false
}

# ---------- Persistent volume ----------
resource "docker_volume" "pgdata" {
  name = "${var.project}-pgdata"

  dynamic "labels" {
    for_each = local.labels
    content {
      label = labels.key
      value = labels.value
    }
  }
}

# ---------- Images (pinned tags + local build) ----------
resource "docker_image" "postgres" {
  name         = "postgres:${var.postgres_tag}"
  keep_locally = true
}

resource "docker_image" "nginx" {
  name         = "nginx:${var.nginx_tag}"
  keep_locally = true
}

resource "docker_image" "app" {
  name = "${var.project}-app:1.0"

  build {
    context = local.app_context
    label   = local.labels
  }

  # Rebuild only when a file of the build context changes
  triggers = {
    src = sha1(join("", [for f in fileset(local.app_context, "*") : filesha1("${local.app_context}/${f}")]))
  }
}

# ---------- Containers ----------
resource "docker_container" "db" {
  name    = "${var.project}-db"
  image   = docker_image.postgres.image_id
  restart = "unless-stopped"

  env = [
    "POSTGRES_DB=${var.db_name}",
    "POSTGRES_USER=${var.db_user}",
    "POSTGRES_PASSWORD=${random_password.db.result}",
  ]

  # backend only: internal network, no Internet, not reachable from the proxy
  networks_advanced {
    name    = module.networks.backend_name
    aliases = ["db"]
  }

  volumes {
    volume_name    = docker_volume.pgdata.name
    container_path = "/var/lib/postgresql/data"
  }

  healthcheck {
    test     = ["CMD-SHELL", "pg_isready -U ${var.db_user} -d ${var.db_name}"]
    interval = "5s"
    timeout  = "3s"
    retries  = 10
  }

  dynamic "labels" {
    for_each = merge(local.labels, { tier = "db" })
    content {
      label = labels.key
      value = labels.value
    }
  }
}

resource "docker_container" "app" {
  name    = "${var.project}-app"
  image   = docker_image.app.image_id
  restart = "unless-stopped"

  env = [
    "DB_HOST=db",
    "DB_NAME=${var.db_name}",
    "DB_USER=${var.db_user}",
    "DB_PASSWORD=${random_password.db.result}",
    "PORT=${local.app_port}",
  ]

  # frontend: reached by the proxy | backend: reaches the db
  networks_advanced {
    name = module.networks.frontend_name
  }
  networks_advanced {
    name = module.networks.backend_name
  }

  dynamic "labels" {
    for_each = merge(local.labels, { tier = "app" })
    content {
      label = labels.key
      value = labels.value
    }
  }

  depends_on = [docker_container.db]
}

resource "docker_container" "proxy" {
  name    = "${var.project}-proxy"
  image   = docker_image.nginx.image_id
  restart = "unless-stopped"

  # The only published port: the "Security Group rule" of this lab
  ports {
    internal = 80
    external = var.proxy_port
    ip       = "0.0.0.0"
  }

  networks_advanced {
    name = module.networks.frontend_name
  }

  # Nginx configuration rendered by Terraform and copied into the container
  upload {
    file = "/etc/nginx/conf.d/default.conf"
    content = templatefile("${path.module}/proxy/default.conf.tftpl", {
      app_name = docker_container.app.name
      app_port = local.app_port
    })
  }

  dynamic "labels" {
    for_each = merge(local.labels, { tier = "proxy" })
    content {
      label = labels.key
      value = labels.value
    }
  }
}
