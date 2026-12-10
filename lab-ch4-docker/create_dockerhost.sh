#!/usr/bin/env bash
# create_dockerhost.sh — Lab 2: create the VM "dockerhost" (linked clone of ubuntu-base).
# Usage (on the HOST, ubuntu-base powered OFF):  bash create_dockerhost.sh
# Optional: BASE=ubuntu-base SNAP=lab2-base RAM_MB=3072 CPUS=2
# NIC1 = NAT (Internet: image pulls, providers) | NIC2 = host-only (192.168.56.20)
set -euo pipefail
BASE="${BASE:-ubuntu-base}"; SNAP="${SNAP:-lab2-base}"; VM=dockerhost
RAM_MB="${RAM_MB:-3072}"; CPUS="${CPUS:-2}"
say() { printf '\n==> %s\n' "$*"; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
if ! command -v VBoxManage >/dev/null 2>&1; then
  for d in "/c/Program Files/Oracle/VirtualBox" "/mnt/c/Program Files/Oracle/VirtualBox" "/Applications/VirtualBox.app/Contents/MacOS"; do
    [ -x "$d/VBoxManage" ] || [ -x "$d/VBoxManage.exe" ] && { PATH="$PATH:$d"; break; }
  done
fi
command -v VBoxManage >/dev/null 2>&1 || die "VBoxManage not found."
VBoxManage list vms | grep -q "\"$BASE\"" || die "Base VM '$BASE' not found (Lab 0)."
VBoxManage list vms | grep -q "\"$VM\"" && die "VM '$VM' already exists."
STATE="$(VBoxManage showvminfo "$BASE" --machinereadable | sed -n 's/^VMState="\(.*\)"/\1/p' | tr -d '\r')"
[ "$STATE" = "poweroff" ] || [ "$STATE" = "aborted" ] || die "'$BASE' is '$STATE': shut it down first."
HOSTONLY_IF="$(VBoxManage list hostonlyifs | sed -n 's/^Name: *//p' | head -n1 | tr -d '\r')"
[ -n "$HOSTONLY_IF" ] || die "No host-only network (see Lab 0)."
say "Snapshot $SNAP"
VBoxManage snapshot "$BASE" list 2>/dev/null | grep -q "Name: $SNAP " || VBoxManage snapshot "$BASE" take "$SNAP"
say "Linked clone $VM"
VBoxManage clonevm "$BASE" --snapshot "$SNAP" --options link --name "$VM" --register >/dev/null
VBoxManage modifyvm "$VM" --memory "$RAM_MB" --cpus "$CPUS" --nic1 nat --nic2 hostonly --hostonlyadapter2 "$HOSTONLY_IF"
VBoxManage modifyvm "$VM" --natpf1 delete ssh 2>/dev/null || true
VBoxManage modifyvm "$VM" --natpf1 "ssh,tcp,127.0.0.1,2223,,22"
cat <<MSG

VM '$VM' created (not started). Next:
  1. VBoxManage startvm $VM --type headless      (or start it from VirtualBox)
  2. In the VM console: sudo bash set_identity.sh        (hostname, unique ids, IP 192.168.56.20)
  3. Then: sudo bash install_docker.sh && sudo bash install_terraform.sh
SSH from the host: ssh -p 2223 ubuntu@127.0.0.1   (NAT forward) or ssh ubuntu@192.168.56.20
MSG
