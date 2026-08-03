#!/bin/bash
set -euo pipefail

# Creates secrets expected by OpenStackDataPlaneNodeSet ansibleVarsFrom:
#   subscription-manager  -> keys username, password
#     (prefix subscription_manager_ => subscription_manager_username / _password)
#   redhat-registry       -> edpm_container_registry_logins JSON

NAMESPACE="${NAMESPACE:-openstack}"

read -r -p "Red Hat username/email [asonde@redhat.com]: " RH_USER
RH_USER="${RH_USER:-asonde@redhat.com}"

read -r -s -p "Red Hat password: " RH_PASS
echo
if [[ -z "${RH_PASS}" ]]; then
  echo "Password cannot be empty." >&2
  exit 1
fi

read -r -s -p "Confirm password: " RH_PASS2
echo
if [[ "${RH_PASS}" != "${RH_PASS2}" ]]; then
  echo "Passwords do not match." >&2
  exit 1
fi

REGISTRY_LOGINS=$(printf '{"registry.redhat.io": {"%s": "%s"}}' "${RH_USER}" "${RH_PASS}")

oc create secret generic subscription-manager \
  --namespace "${NAMESPACE}" \
  --from-literal="username=${RH_USER}" \
  --from-literal="password=${RH_PASS}" \
  --dry-run=client -o yaml | oc apply -f -

oc create secret generic redhat-registry \
  --namespace "${NAMESPACE}" \
  --from-literal="edpm_container_registry_logins=${REGISTRY_LOGINS}" \
  --dry-run=client -o yaml | oc apply -f -

unset RH_PASS RH_PASS2 REGISTRY_LOGINS

echo "Created/updated secrets subscription-manager and redhat-registry in namespace ${NAMESPACE}."
