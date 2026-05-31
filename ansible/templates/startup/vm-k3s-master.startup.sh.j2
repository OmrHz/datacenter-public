#!/bin/sh
set -eu

ip link add bond0 type bond mode active-backup miimon 100 primary eth1
sh -c "echo active-backup > /sys/class/net/bond0/bonding/mode 2>/dev/null || true"
sh -c "echo 100 > /sys/class/net/bond0/bonding/miimon 2>/dev/null || true"
sh -c "echo eth1 > /sys/class/net/bond0/bonding/primary 2>/dev/null || true"
ip link set eth1 down
ip link set eth2 down
ip link set eth1 master bond0
ip link set eth2 master bond0
ip link set eth1 up
ip link set eth2 up
ip link set bond0 up
sh -c "echo 1 > /sys/class/net/bond0/bonding/all_slaves_active 2>/dev/null || true"
ip addr add 10.30.0.10/24 dev bond0
ip route add 10.0.0.0/8 via 10.30.0.1
ip route add 192.168.0.0/16 via 10.30.0.1
mkdir -p /etc/chrony /var/lib/chrony /var/log/chrony /run/chrony
printf '%s\n' 'server 10.39.7.10 iburst' 'driftfile /var/lib/chrony/drift' 'makestep 0.1 3' 'logdir /var/log/chrony' > /etc/chrony/chrony.conf
pkill chronyd 2>/dev/null || true
chronyd -f /etc/chrony/chrony.conf 2>/var/log/chrony/startup.log || true
sh -c "echo 'nameserver 1.1.1.1' > /etc/resolv.conf"
sh -c "echo 'nameserver 10.20.0.10' >> /etc/resolv.conf"
sh -c "echo 'search esi.dz' >> /etc/resolv.conf"

mkdir -p /var/lib/rancher/k3s/server/manifests /var/log
cp /srv/k3s-manifests/smoke-workload.yaml /var/lib/rancher/k3s/server/manifests/esi-k3s-smoke.yaml

if ! pgrep -x k3s >/dev/null 2>&1; then
  nohup k3s server \
    --node-name vm-k3s-master \
    --node-ip 10.30.0.10 \
    --advertise-address 10.30.0.10 \
    --bind-address 0.0.0.0 \
    --write-kubeconfig-mode 644 \
    --snapshotter native \
    --kubelet-arg cgroups-per-qos=false \
    --kubelet-arg enforce-node-allocatable= \
    --disable traefik \
    --disable servicelb \
    > /var/log/k3s.log 2>&1 &
fi
