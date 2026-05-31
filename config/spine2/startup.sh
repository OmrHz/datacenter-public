#!/bin/sh
set -eu

ip addr add 10.0.0.2/32 dev lo
sysctl -w net.ipv4.ip_forward=1
sysctl -w net.ipv4.fib_multipath_hash_policy=1
