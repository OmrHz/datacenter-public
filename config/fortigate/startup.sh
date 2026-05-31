#!/bin/sh
set -eu

sysctl -w net.ipv4.ip_forward=1
nft -f /etc/nftables.conf
