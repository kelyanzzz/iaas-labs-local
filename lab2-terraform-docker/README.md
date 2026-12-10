# Lab 2 — Notes application with Terraform (Docker provider)

The whole "Notes" environment (2 networks, 1 volume, 3 images, 3 containers) is described in this folder
and can be rebuilt on any dockerhost with the commands below.

## Authors
- Kelyan Ihinack, Name2

## Versions
- Terraform: `required_version = ">= 1.6.0"`, tested with **Terraform v1.17.3**
- kreuzwerker/docker `~> 3.0` -> **v3.9.0**, hashicorp/random `~> 3.6` -> **v3.9.1** (locked in `.terraform.lock.hcl`, commit it after the first `terraform init`)
- dockerhost: Ubuntu 24.04, **Docker Engine 29.10.1** from the official repository (`install_docker.sh`)
- Images: `postgres:16-alpine`, `nginx:1.27-alpine`, `notes-app:1.0` built from `../lab-ch4-docker/app` (`python:3.12-slim`)

## Prerequisites
- VM `dockerhost`: 2 vCPU, 3 GiB, NIC1 NAT (Internet), NIC2 host-only `192.168.56.20` (`lab-ch4-docker/create_dockerhost.sh`, then `set_identity.sh`)
- `sudo bash install_docker.sh && sudo bash install_terraform.sh`, then log out/in (docker group)
- This repository cloned on dockerhost, with `lab-ch4-docker/` next to `lab2-terraform-docker/` (build context of the app)

## Variables
| Name | Type | Default | Meaning / validation |
|---|---|---|---|
| `project` | string | `notes` | Prefix of every object + value of the `project` label. 2-20 chars `[a-z0-9-]` |
| `proxy_port` | number | `8080` | Port published by the proxy. Must be 1024-65535 (`-var proxy_port=80` fails) |
| `frontend_subnet` | string | `172.30.1.0/24` | Frontend network. Valid CIDR in 172.16.0.0/12 |
| `backend_subnet` | string | `172.30.2.0/24` | Backend network (internal). Valid CIDR in 172.16.0.0/12 |
| `docker_host` | string | `unix:///var/run/docker.sock` | Docker daemon; `ssh://ubuntu@192.168.56.20` to drive it from the laptop |
| `host_ip` | string | `192.168.56.20` | dockerhost host-only IP (outputs only). Must be IPv4 |
| `postgres_tag` | string | `16-alpine` | Pinned tag, `latest` refused |
| `nginx_tag` | string | `1.27-alpine` | Pinned tag, `latest` refused |
| `db_name` / `db_user` | string | `notes` | PostgreSQL database and user |

The DB password is **not** a variable: `random_password.db` generates it (24 chars).

## Commands
```bash
cd lab2-terraform-docker
cp terraform.tfvars.example terraform.tfvars      # ignored by Git, no secret inside
terraform init
terraform fmt -recursive && terraform validate
terraform plan -var proxy_port=80                 # must FAIL (validation)
terraform plan -out tfplan && terraform apply tfplan
curl -s localhost:8080/healthz                    # on dockerhost -> {"status": "ok", "db": "up"}
curl -s http://192.168.56.20:8080/                # from the laptop
terraform apply                                   # second run -> "No changes"
bash evidence.sh                                  # Docker evidence for the report
terraform destroy
```

## Architecture
```
laptop ──192.168.56.20:8080──> [notes-proxy nginx:1.27-alpine]   network notes-frontend 172.30.1.0/24
                                         │ proxy_pass http://notes-app:5000
                               [notes-app notes-app:1.0]          frontend + backend
                                         │ DB_HOST=db:5432
                               [notes-db postgres:16-alpine]      network notes-backend 172.30.2.0/24 (internal=true)
                                         │
                               volume notes-pgdata -> /var/lib/postgresql/data
```
- Only the proxy publishes a port; app and db have no published port.
- `notes-backend` is `internal = true`: no gateway, the db has no Internet access and is not reachable from the proxy.
- Every object carries `project=notes`, `managed_by=terraform`, `lab=lab2` (+ `tier`): `docker ps --filter label=project=notes`.
- The Nginx config is rendered by `templatefile()` from `proxy/default.conf.tftpl` and injected with `upload {}`.

## State and secrets
- Local state `terraform.tfstate`, never committed (`.gitignore`: `*.tfstate`, `*.tfstate.*`, `*.tfvars`, `tfplan`). The lock file is committed.
- The DB password is in the state **in clear text** (`random_password.db.result` and the `env` of `notes-db` and `notes-app`).
  `sensitive = true` on the output only hides it from the CLI. Protect the state (permissions, encrypted remote backend)
  or keep the secret out of Terraform (Docker secrets / Vault / `POSTGRES_PASSWORD_FILE`).
- Local state = one person applies at a time (no locking between two laptops).

## Known limits
- `terraform destroy` deletes the `notes-pgdata` volume: the notes are lost (no `prevent_destroy`, no backup).
- Docker networks are not cloud VPCs: no NACL, no flow logs, one host = no availability zone.
- Images are pinned by tag, not by digest: a re-pushed tag could change the content.
- Docker Engine 29: we set `{"min-api-version": "1.24", "features": {"containerd-snapshotter": false}}` in `/etc/docker/daemon.json` (then `systemctl restart docker`) for provider compatibility.
- Network gateways are pinned with `cidrhost(subnet, 1)`: without it, Docker fills in the gateway and every plan wanted to replace both networks.
