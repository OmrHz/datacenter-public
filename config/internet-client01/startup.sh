#!/bin/sh
set -eu

ip addr replace 172.20.0.10/24 dev eth1
ip route replace default via 172.20.0.254 dev eth1
ip link set eth1 up

# External demo client intentionally has no internal DNS resolver.
printf '%s\n' 'nameserver 1.1.1.1' > /etc/resolv.conf

