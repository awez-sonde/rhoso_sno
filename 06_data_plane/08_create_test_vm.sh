oc rsh openstackclient <<EOF
 openstack flavor create --ram 512 --disk 1 --vcpu 1 --public tiny \
 curl -O -L https://github.com/cirros-dev/cirros/releases/download/0.6.2/cirros-0.6.2-x86_64-disk.img \
 openstack image create cirros --container-format bare --disk-format qcow2 --public --file cirros-0.6.2-x86_64-disk.img \
 ssh-keygen -m PEM -t rsa -b 2048 -f ~/.ssh/id_rsa_pem \
 openstack keypair create --public-key ~/.ssh/id_rsa_pem.pub default \
 openstack security group create basic \
 openstack security group rule create basic --protocol tcp --dst-port 22:22 --remote-ip 0.0.0.0/0 \
 openstack security group rule create --protocol icmp basic \
 openstack security group rule create --protocol udp --dst-port 53:53 basic \
 openstack network create --external --provider-physical-network datacentre --provider-network-type flat public \
 openstack network create --internal private \
 openstack subnet create public-subnet --subnet-range 10.0.0.0/24 --no-dhcp --gateway 10.0.0.1 --allocation-pool start=10.0.0.100,end=10.0.0.110 --network public \ 
 openstack subnet create private-subnet --subnet-range 172.16.0.0/24 --network private \ 
 openstack router create vrouter \
 openstack router set vrouter --external-gateway public \
 openstack router add subnet vrouter private-subnet \
 openstack server create --flavor tiny --key-name default --network private --security-group basic  --image cirros test-server \
 openstack floating ip create public \
 openstack server add floating ip test-server $(openstack floating ip list -c "Floating IP Address" -f value)
EOF
