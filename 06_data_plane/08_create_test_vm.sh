#!/bin/bash
# Create Cirros test VMs (test-server, test-server2) with private net + floating IPs
# on public (datacentre/br-ex). Runs OpenStack CLI inside the openstackclient pod.
set -euo pipefail

NAMESPACE="${NAMESPACE:-openstack}"

oc -n "${NAMESPACE}" exec -i openstackclient -- bash -s <<'EOF'
set -euo pipefail

CIRROS_VER="0.6.2"
CIRROS_IMG="cirros-${CIRROS_VER}-x86_64-disk.img"
CIRROS_URL="https://github.com/cirros-dev/cirros/releases/download/${CIRROS_VER}/${CIRROS_IMG}"
WORKDIR="${HOME}/test-vm"
SERVERS=(test-server test-server2)

mkdir -p "${WORKDIR}"
cd "${WORKDIR}"

ensure_flavor() {
  if ! openstack flavor show tiny &>/dev/null; then
    openstack flavor create --ram 512 --disk 1 --vcpu 1 --public tiny
  fi
}

ensure_image() {
  if ! openstack image show cirros &>/dev/null; then
    if [[ ! -f "${CIRROS_IMG}" ]]; then
      curl -fL --retry 3 -o "${CIRROS_IMG}" "${CIRROS_URL}"
    fi
    openstack image create cirros \
      --container-format bare \
      --disk-format qcow2 \
      --public \
      --file "${CIRROS_IMG}"
  fi
}

ensure_keypair() {
  mkdir -p "${HOME}/.ssh"
  if [[ ! -f "${HOME}/.ssh/id_rsa_pem" ]]; then
    ssh-keygen -m PEM -t rsa -b 2048 -N '' -f "${HOME}/.ssh/id_rsa_pem"
  fi
  if ! openstack keypair show default &>/dev/null; then
    openstack keypair create --public-key "${HOME}/.ssh/id_rsa_pem.pub" default
  fi
}

ensure_secgroup() {
  if ! openstack security group show basic &>/dev/null; then
    openstack security group create basic
  fi
  # Duplicate rules are ignored on re-run.
  openstack security group rule create basic --protocol tcp --dst-port 22:22 --remote-ip 0.0.0.0/0 2>/dev/null || true
  openstack security group rule create basic --protocol icmp 2>/dev/null || true
  openstack security group rule create basic --protocol udp --dst-port 53:53 2>/dev/null || true
}

ensure_networks() {
  if ! openstack network show public &>/dev/null; then
    openstack network create \
      --external \
      --provider-physical-network datacentre \
      --provider-network-type flat \
      public
  fi
  if ! openstack network show private &>/dev/null; then
    openstack network create --internal private
  fi

  if ! openstack subnet show public-subnet &>/dev/null; then
    openstack subnet create public-subnet \
      --subnet-range 10.0.0.0/24 \
      --no-dhcp \
      --gateway 10.0.0.1 \
      --allocation-pool start=10.0.0.100,end=10.0.0.110 \
      --network public
  fi
  if ! openstack subnet show private-subnet &>/dev/null; then
    openstack subnet create private-subnet \
      --subnet-range 172.16.0.0/24 \
      --network private
  fi

  if ! openstack router show vrouter &>/dev/null; then
    openstack router create vrouter
  fi
  openstack router set vrouter --external-gateway public
  openstack router add subnet vrouter private-subnet 2>/dev/null || true
}

server_fixed_ip() {
  local name="$1"
  openstack server show "${name}" -f value -c addresses \
    | grep -oE '172\.16\.[0-9]+\.[0-9]+' | head -1
}

server_floating_ip() {
  local fixed_ip="$1"
  [[ -z "${fixed_ip}" ]] && return 0
  openstack floating ip list -f value -c "Floating IP Address" -c "Fixed IP Address" \
    | awk -v fixed="${fixed_ip}" '$2 == fixed { print $1; exit }'
}

ensure_server() {
  local name="$1"

  if ! openstack server show "${name}" &>/dev/null; then
    openstack server create \
      --flavor tiny \
      --key-name default \
      --network private \
      --security-group basic \
      --image cirros \
      --wait \
      "${name}"
  fi

  # Nova may list the FIP under private= as "private=<fip>, <fixed>" rather than public=.
  local fixed_ip fip
  fixed_ip=$(server_fixed_ip "${name}")
  fip=$(server_floating_ip "${fixed_ip}")
  if [[ -z "${fip}" ]]; then
    fip=$(openstack floating ip create public -f value -c floating_ip_address)
    openstack server add floating ip "${name}" "${fip}"
  fi
}

show_server() {
  local name="$1"
  local fixed_ip fip

  echo
  echo "=== ${name} ==="
  openstack server show "${name}" -c name -c status -c addresses -c flavor -c image
  fixed_ip=$(server_fixed_ip "${name}")
  fip=$(server_floating_ip "${fixed_ip}")
  echo "Floating IP: ${fip:-<none>}  (fixed ${fixed_ip:-<none>})"
  echo "SSH:"
  echo "  oc -n openstack exec -it openstackclient -- bash"
  echo "  ssh -i ~/.ssh/id_rsa_pem cirros@${fip:-<floating-ip>}"
}

ensure_flavor
ensure_image
ensure_keypair
ensure_secgroup
ensure_networks

for srv in "${SERVERS[@]}"; do
  ensure_server "${srv}"
done

for srv in "${SERVERS[@]}"; do
  show_server "${srv}"
done
EOF
