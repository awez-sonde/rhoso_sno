#!/bin/bash
set -euo pipefail
# NFS is already exported from the hypervisor at 192.168.122.1.
# Create lab share directories under /home/nfs/rhoso/.
ROOT="/home/nfs/rhoso"
mkdir -p "$ROOT"/{glance,cinder}
for i in $(seq 1 10); do
  mkdir -p "$ROOT/nfs-pv$i"
done
chmod 777 "$ROOT" "$ROOT"/glance "$ROOT"/cinder
chmod 777 "$ROOT"/nfs-pv*
echo "Created NFS dirs under $ROOT (export host: 192.168.122.1)"
ls -la "$ROOT"
