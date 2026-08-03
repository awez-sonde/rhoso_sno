# RHOSO SNO lab networks

Hypervisor OVS bridge `rhoso-net` trunks VLANs between the SNO control-plane
node and EDPM computes. OpenShift management stays on libvirt `default`
(`192.168.122.0/24`).

## Create / recreate

```bash
kcli create network -P ovs=true -P vlans=[20,21,22,23,24] rhoso-net
# or: virsh net-define networks/rhoso-net.xml && virsh net-start rhoso-net
```

## VLAN / role map (this lab — compact ranges)

| Role        | VLAN / mode | CIDR            | Notes |
|-------------|-------------|-----------------|-------|
| ctlplane    | native      | 192.168.10.0/24 | Untagged on rhoso-net; SNO `.10`, computes `.100`/`.101` |
| internalapi | 20          | 172.17.0.0/24   | Required; SNO `172.17.0.10` |
| tenant      | 21          | 172.19.0.0/24   | Required; SNO `172.19.0.10` |
| storage     | 22          | 172.18.0.0/24   | Required; SNO `172.18.0.10` |
| (optional)  | 23–24       | —               | Present on OVS bridge; unused in this lab |
| external    | n/a         | 10.0.0.0/24     | Documented in NetConfig; dropped from SNO nodeset |

These IDs match `06_data_plane/01_dataplane_netconfig.yaml` and NNCP
(`ens10` / `ens10.20` / `ens10.21` / `ens10.22`). They deliberately differ from
older `/root/rhoso/networks` docs that used `172.16.0.0/24` ctlplane and
swapped storage/tenant VLAN IDs (21/22).

## Portgroups

- `default` — trunk (VM NIC for NNCP / os-net-config VLAN subinterfaces)
- `vlan-20` … `vlan-24` — optional access ports

## NFS

Glance / Cinder / PVs use hypervisor NFS at `192.168.122.1:/home/nfs/rhoso/`
(reachable via the OCP/default network), not a host on the storage VLAN.
