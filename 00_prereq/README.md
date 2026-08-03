# Prerequisites for RHOSO on SNO

## Cluster

This lab assumes an existing Single Node OpenShift cluster named `sno`:

- Node: `sno-ctlplane-0.awezlab.local` (roles: master + worker)
- API: `api.sno.awezlab.local` / `192.168.122.250`
- Kubeconfig:

```bash
export KUBECONFIG=/root/.kcli/clusters/sno/auth/kubeconfig
```

## Attach rhoso-net trunk NIC

The SNO VM needs a second NIC on the OVS trunk libvirt network `rhoso-net`
(VLANs 20–24). After attach, the guest interface is typically `ens10`.

```bash
./00_prereq/attach-rhoso-net.sh sno-ctlplane-0 rhoso-net
# Confirm ens10:
oc debug node/sno-ctlplane-0.awezlab.local -- chroot /host ip -br a
```

## NFS directories on the hypervisor

NFS is served from the hypervisor at `192.168.122.1` (not a storage-net IP).
Export root for this lab: `/home/nfs/rhoso/`.

```bash
./00_prereq/setup-nfs-dirs.sh
```

Creates `/home/nfs/rhoso/{glance,cinder,nfs-pv1..nfs-pv10}` with mode `777`.
Ensure the NFS export for `/home/nfs` (or `/home/nfs/rhoso`) is already
configured on `192.168.122.1` before applying storage / control plane manifests.
