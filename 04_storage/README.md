# Storage (SNO lab — NFS only)

This SNO lab does **not** deploy ODF or Local Storage Operator (LSO).

Persistent storage for OpenStack control-plane workloads uses NFS on the
hypervisor:

| Item | Value |
|------|--------|
| NFS server | `192.168.122.1` (hypervisor / libvirt default gateway) |
| Share root | `/home/nfs/rhoso/` |
| Glance | `/home/nfs/rhoso/glance` |
| Cinder NFS backend | `/home/nfs/rhoso/cinder` |
| Static PVs | `/home/nfs/rhoso/nfs-pv1` … `nfs-pv10` |

kcli may already install an `nfs` StorageClass (`apps: nfs` in sno params).
If so, skip re-creating the StorageClass in `01_storage.yaml` and only apply
the PersistentVolume objects (or edit the file accordingly).

Prepare directories with `../00_prereq/setup-nfs-dirs.sh` before applying.
