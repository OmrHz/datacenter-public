#!/bin/sh
set -eu

LAB="${LAB:-datacenter-esi}"
NODE="${NODE:-server-ha-01}"
IFACE="${IFACE:-eth1}"

clab_exec() {
  node="$1"
  shift
  docker exec "clab-${LAB}-${node}" "$@" 2>/dev/null
}

ping_ok() {
  grep -Eq '(^|[,[:space:]])2( packets)? received|0% packet loss'
}

restore_link() {
  docker exec "clab-${LAB}-${NODE}" ip link set "$IFACE" up >/dev/null 2>&1 || true
}

trap restore_link EXIT INT TERM

echo "[INFO] Disabling ${NODE}:${IFACE} to simulate one server bond member failure"
clab_exec "$NODE" ip link set "$IFACE" down
sleep 3

if clab_exec leaf07 ping -I VRF_PROD -c2 -W5 10.31.0.10 | ping_ok; then
  echo "[PASS] server-ha-01 remains reachable through the surviving bond member"
else
  echo "[FAIL] server-ha-01 lost reachability after one bond member failure"
  exit 1
fi

restore_link
trap - EXIT INT TERM
sleep 3

if clab_exec "$NODE" cat /proc/net/bonding/bond0 | grep -q "Slave Interface: eth1"; then
  echo "[PASS] ${NODE}:${IFACE} restored to bond0"
else
  echo "[FAIL] ${NODE}:${IFACE} is not visible in bond0 after restore"
  exit 1
fi

