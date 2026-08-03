#!/bin/bash
#
watch -n3 "oc get csv -n openshift-nmstate && oc get csv -n metallb-system && oc get csv -n openstack-operators && oc get csv -n cert-manager-operator"

#for project in metallb-system openshift-nmstate openstack-operators cert-manager-operator ; do oc get csv -n  $project ; done
