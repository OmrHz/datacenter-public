#!/bin/sh
set -eu

sh -c "mkdir -p /root/.ssh && install -m 600 /tmp/esi-ca.key /root/.ssh/id_rsa"
ip addr add 192.168.30.10/24 dev eth1
ip route replace default via 192.168.30.1 dev eth1
sh -c "echo 'nameserver 10.20.0.10' > /etc/resolv.conf"
sh -c "echo 'search esi.dz' >> /etc/resolv.conf"
mkdir -p /etc/chrony /var/lib/chrony /var/log/chrony /run/chrony
printf '%s\n' 'server 10.39.7.10 iburst' 'driftfile /var/lib/chrony/drift' 'makestep 0.1 3' 'logdir /var/log/chrony' > /etc/chrony/chrony.conf
pkill chronyd 2>/dev/null || true
chronyd -f /etc/chrony/chrony.conf 2>/var/log/chrony/startup.log || true
