#!/usr/bin/env bash
# set_identity.sh — run ONCE in the dockerhost VM CONSOLE: sudo bash set_identity.sh
# hostname=dockerhost, new machine-id + SSH host keys, static host-only IP 192.168.56.20.
# NIC1 (NAT) keeps DHCP = default route + Internet. Check the NIC names first: ip -br link
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "ERROR: use sudo." >&2; exit 1; }
NAT_IF="${NAT_IF:-enp0s3}"; HO_IF="${HO_IF:-enp0s8}"; IP="${IP:-192.168.56.20/24}"
for n in "$NAT_IF" "$HO_IF"; do ip link show "$n" >/dev/null 2>&1 || { echo "ERROR: $n not found. Run: NAT_IF=.. HO_IF=.. sudo -E bash $0" >&2; exit 1; }; done
hostnamectl set-hostname dockerhost
if grep -q '^127\.0\.1\.1' /etc/hosts; then sed -i 's/^127\.0\.1\.1.*/127.0.1.1 dockerhost/' /etc/hosts; else echo "127.0.1.1 dockerhost" >> /etc/hosts; fi
if [ ! -f /var/lib/lab2-identity-reset ]; then
  rm -f /etc/machine-id /var/lib/dbus/machine-id; systemd-machine-id-setup
  rm -f /etc/ssh/ssh_host_*; ssh-keygen -A; systemctl restart ssh
  touch /var/lib/lab2-identity-reset
fi
mkdir -p /etc/cloud/cloud.cfg.d
echo 'network: {config: disabled}' > /etc/cloud/cloud.cfg.d/99-disable-network-config.cfg
mkdir -p /root/netplan-backup; mv /etc/netplan/*.yaml /root/netplan-backup/ 2>/dev/null || true
cat > /etc/netplan/50-lab.yaml <<YAML
network:
  version: 2
  ethernets:
    $NAT_IF:
      dhcp4: true
    $HO_IF:
      addresses: [$IP]
YAML
chmod 600 /etc/netplan/50-lab.yaml
netplan generate && netplan apply
sleep 3; ip -br addr; ping -c1 -W3 1.1.1.1 >/dev/null && echo "Internet OK" || echo "WARNING: no Internet (check NIC1 = NAT)"
