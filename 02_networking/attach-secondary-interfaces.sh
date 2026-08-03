#!/bin/bash
set -euo pipefail

# Non-interactive: default NET=rhoso-net; optional first arg overrides.
NET="${1:-rhoso-net}"

virsh net-list --all
virsh net-list --all | grep -qw "$NET" || { echo "Network '$NET' not found."; exit 1; }

# Match SNO or compact ctlplane VMs
VMS=$(virsh list --name | grep -E 'sno-ctlplane|ctlplane' || true)

[ -z "$VMS" ] && { echo "No running sno-ctlplane/ctlplane VMs found."; exit 0; }

for VM in $VMS; do
  echo "Processing $VM"
  if virsh domiflist "$VM" | grep -qw "$NET"; then
    echo "$VM already has $NET"
  else
    virsh attach-interface --domain "$VM" --type network --source "$NET" --model virtio --config --live
    echo "Attached $NET to $VM"
  fi

  IP=$(virsh domifaddr "$VM" | awk '/ipv4/ {print $4}' | cut -d/ -f1 | head -n1)

  if [ -n "$IP" ]; then
    echo "SSH to $VM ($IP):"
    ssh -o StrictHostKeyChecking=no core@$IP "ip -o link show" || true
  else
    echo "No IP found for $VM via domifaddr (may still have static NNCP IPs)"
  fi
done
