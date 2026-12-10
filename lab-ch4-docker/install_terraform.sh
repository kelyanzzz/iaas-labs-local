#!/usr/bin/env bash
# install_terraform.sh — install Terraform from the HashiCorp apt repository (Ubuntu 24.04).
# Usage: sudo bash install_terraform.sh
# OpenTofu alternative: see README (the lab is written for Terraform).
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "ERROR: use sudo." >&2; exit 1; }
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y gnupg curl lsb-release unzip graphviz
curl -fsSL https://apt.releases.hashicorp.com/gpg | gpg --dearmor --yes -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" > /etc/apt/sources.list.d/hashicorp.list
apt-get update -y
apt-get install -y terraform
terraform version
echo "OK (graphviz installed too: terraform graph | dot -Tpng > graph.png)"
