# RHOSO on Single Node OpenShift (SNO)

Lab manifests to run the Red Hat OpenStack Services on OpenShift (RHOSO)
control plane on a Single Node OpenShift cluster, adapted from `rhoso_compact`.

## Architecture

| Layer | Detail |
|-------|--------|
| Hypervisor | RHEL KVM / libvirt |
| OpenShift | SNO cluster `sno` — VM `sno-ctlplane-0` (master **and** worker) |
| OCP API | `api.sno.awezlab.local` / `192.168.122.250` |
| Kubeconfig | `/root/.kcli/clusters/sno/auth/kubeconfig` |
| OSP trunk | Second NIC `ens10` on OVS network `rhoso-net` (VLANs 20–24) |
| Storage | NFS only on hypervisor `192.168.122.1:/home/nfs/rhoso/` (no ODF/LSO) |
| Computes | `rhoso-compute-0/1`: eth0=`rhoso-net` trunk, eth1=`external` (10.0.0.0/24) |

SNO node fixed IPs on OSP nets: **`.10`** on each
(`192.168.10.10`, `172.17.0.10`, `172.18.0.10`, `172.19.0.10`).

Compute ctlplane IPs: `192.168.10.100` / `.101` on **eth0** (rhoso-net). External/provider on **eth1**.

## Network table

| Network | VLAN | CIDR | SNO NNCP IP | MetalLB pool | NAD IPAM |
|---------|------|------|-------------|--------------|----------|
| ctlplane | native | 192.168.10.0/24 | 192.168.10.10 (ens10) | .80–.90 | .30–.70 |
| internalapi | 20 | 172.17.0.0/24 | 172.17.0.10 (ens10.20) | .80–.90 | .30–.70 |
| tenant | 21 | 172.19.0.0/24 | 172.19.0.10 (ens10.21) | .80–.90 | .30–.70 |
| storage | 22 | 172.18.0.0/24 | 172.18.0.10 (ens10.22) | .80–.90 | .30–.70 |
| external | flat | 10.0.0.0/24 | NAD (lab) | — | .60–.110 |

### NIC layout (correct model)

| Role | NIC 1 | NIC 2 |
|------|-------|-------|
| **OCP SNO** | `default` / OCP machine network | `rhoso-net` trunk (ctlplane + VLANs) |
| **EDPM compute** | `rhoso-net` trunk (ctlplane + internalapi + storage + tenant) | `external` → `br-ex` (provider / FIPs) |

There is no separate “public” VLAN in this lab — **tenant** is the overlay/tenant net; **external** is the provider/public path.

## Deploy order

```bash
export KUBECONFIG=/root/.kcli/clusters/sno/auth/kubeconfig

# 00 — attach trunk + NFS dirs
./00_prereq/attach-rhoso-net.sh
./00_prereq/setup-nfs-dirs.sh

# 01 — operators
oc apply -f 01_operators/
./01_operators/operator_status_check.sh

# 02 — networking
oc apply -f 02_networking/01_nncp/
oc apply -f 02_networking/02_nad_ipam.yaml
oc apply -f 02_networking/03_metallb_ip_address_pool.yaml
oc apply -f 02_networking/04_metallb_l2_advertisement.yaml
# ./02_networking/05_patch_ovn.sh   # if required for your OCP build

# 03 — secrets
oc apply -f 03_secret/

# 04 — NFS PVs (skip StorageClass if kcli already created nfs)
oc apply -f 04_storage/01_storage.yaml

# 05 — OpenStack control plane
oc apply -f 05_osp_ctlplane/

# 06 — data plane
# Create computes: kcli create plan -f 06_data_plane/osp-compute-plan.yaml
# Copy rhc_auth.example → rhc_auth (local only; gitignored) for subscription scripts
oc apply -f 06_data_plane/01_dataplane_netconfig.yaml
# run dataplane secret scripts, then:
oc apply -f 06_data_plane/05_openstack_dataplane_nodeset.yaml
oc apply -f 06_data_plane/06_openstack_dataplane_deployment.yaml
```

## SNO scheduling (replicas)

RHOSO defaults use hard pod anti-affinity / topology spread across workers. On SNO that blocks scheduling. This lab uses **replicas: 1** for HA services (Galera, RabbitMQ, Memcached, OVN DB, Keystone, Placement, Neutron, Nova APIs, etc.) in `05_osp_ctlplane/02_osp_ctlplane.yaml` instead of a `ScheduleAnyway` Topology CR.

## Differences from `rhoso_compact`

- **Topology**: one SNO node (`sno-ctlplane-0`) instead of three compact ctlplane nodes.
- **Replicas**: control-plane HA services forced to `1` for SNO (see above).
- **NIC**: OSP trunk is `ens10` (same as compact worker NIC naming on this lab).
- **NNCP**: single `sno-nncp` policy; compact `00/01/02_ctlplane*_nncp` removed.
- **Storage**: NFS-only; LSO/ODF manifests removed. NFS server is `192.168.122.1`
  with paths under `/home/nfs/rhoso/` (not `172.18.0.5:/nfs/...`).
- **NetConfig excludeAddresses**: only `.10` reserved on VLAN nets (no `.12`).
- **Nodeset**: one compute; `external` network removed from node networks;
  `eth1` is br-osp member; `storage_vlan_id: 22`, `tenant_vlan_id: 21`
  (compact had these swapped); bridge mapping `datacentre:br-osp`;
  DNS nameservers `[192.168.10.89, 192.168.122.1]`; explicit `services` list.
- **MetalLB**: pools unchanged; L2 advertisements use `ens10*`; nodeSelector
  `worker` remains valid (SNO has worker role).
- **Credentials**: real `rhc_auth` not shipped — use `rhc_auth.example`.

## Related paths

- Network XML / NetConfig examples: `networks/`
- SNO recreate params: `kcli-plans/sno_params.yml`, `kcli-plans/rhoso-sno-openshift.yaml`
