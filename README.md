# iaas-labs-local — Lab 2 (Chapter 3): Terraform + Docker

Give the folder `iaas-labs-local/` to the students (NOT `teacher-corrige/`).

```
lab-ch4-docker/          scripts + application (build context)
  create_dockerhost.sh   HOST: create the VM dockerhost (linked clone, NAT + host-only)
  set_identity.sh        VM console: hostname, unique ids, IP 192.168.56.20
  install_docker.sh      VM: Docker Engine (official repo)
  install_terraform.sh   VM: Terraform (HashiCorp repo) + graphviz
  app/                   Notes app (Dockerfile, app.py): /healthz, /notes
lab2-terraform-docker/   student project (they write the .tf files)
  .gitignore  terraform.tfvars.example  README.md (to fill)  proxy/default.conf.tftpl
  evidence.sh            collects Docker evidence for the report
  localstack-optional/   compose + main.tf (only if validated by the teacher)
```

## What students need
- Free: VirtualBox, Ubuntu ISO, Docker, Terraform, GitHub/GitLab account. Only LocalStack (optional) needs a free account + token.
- ubuntu-base VM from Lab 0 (powered off) and a host-only network.
- Internet through the NAT card (images, providers). Pre-pull `postgres:16-alpine`, `nginx:1.27-alpine`, `python:3.12-slim` if the whole class shares one IP (Docker Hub limits).
- RAM: dockerhost uses 3 GiB. Laptop with 8 GiB: shut down gw/web/db before.

## Order
1. Host: `bash lab-ch4-docker/create_dockerhost.sh`, start the VM.
2. VM console: `sudo bash set_identity.sh`; copy this folder to the VM (`scp -r`, or git clone).
3. `sudo bash install_docker.sh && sudo bash install_terraform.sh`; log out/in; `docker run --rm hello-world`.
4. In `lab2-terraform-docker/`: write versions.tf, variables.tf, main.tf, outputs.tf, modules/networks (see the lab guide).
