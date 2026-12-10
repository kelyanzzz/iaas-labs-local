#!/usr/bin/env bash
# evidence.sh — collect Docker evidence for the report (Part d-a). Run on dockerhost after apply.
# Usage: bash evidence.sh [project]      (default project label: notes)
set -uo pipefail
P="${1:-notes}"
h() { printf '\n===== %s =====\n' "$*"; }
h "Containers with label project=$P"; docker ps -a --filter "label=project=$P" --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
h "Networks"; for n in $(docker network ls --filter "label=project=$P" --format '{{.Name}}'); do
  docker network inspect "$n" --format '{{.Name}}  internal={{.Internal}}  subnet={{range .IPAM.Config}}{{.Subnet}}{{end}}'; done
h "Volumes"; docker volume ls --filter "label=project=$P"
h "DB without Internet (must FAIL)"
DB="$(docker ps --filter "label=project=$P" --format '{{.Names}}' | grep -E 'db$' | head -n1)"
if [ -n "$DB" ]; then docker exec "$DB" sh -c 'wget -T 3 -qO- http://example.com >/dev/null 2>&1 && echo "REACHED THE INTERNET (bad)" || echo "no Internet (expected)"'; else echo "db container not found"; fi
h "Health through the proxy"; curl -s -m5 localhost:8080/healthz; echo
h "Password occurrences in state"; grep -c POSTGRES_PASSWORD terraform.tfstate 2>/dev/null || echo "no state here"
h "Git must ignore the state"; git check-ignore -v terraform.tfstate 2>/dev/null || echo "(not a git repo or not ignored!)"
