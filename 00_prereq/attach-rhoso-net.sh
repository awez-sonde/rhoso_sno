#!/bin/bash
set -euo pipefail
VM="${1:-sno-ctlplane-0}"
NET="${2:-rhoso-net}"
virsh net-info "$NET" >/dev/null
if virsh domiflist "$VM" | grep -qw "$NET"; then
  echo "$VM already has $NET"
else
  virsh attach-interface --domain "$VM" --type network --source "$NET" --model virtio --config --live
  echo "Attached $NET to $VM"
fi
export KUBECONFIG="${KUBECONFIG:-/root/.kcli/clusters/sno/auth/kubeconfig}"
oc get node -o wide
echo "After attach, confirm ens10 exists: oc debug node/sno-ctlplane-0.awezlab.local -- chroot /host ip -br a"
