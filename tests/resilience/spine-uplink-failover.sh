#!/bin/sh
set -eu

LAB="${LAB:-datacenter-esi}"
NODE="${NODE:-leaf01}"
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

echo "[INFO] Disabling ${NODE}:${IFACE} to simulate one spine uplink failure"
clab_exec "$NODE" ip link set "$IFACE" down
sleep 6

if clab_exec leaf01 ping -c2 -W3 10.0.0.18 | ping_ok; then
  echo "[PASS] leaf01 still reaches leaf08 loopback through remaining spine path"
else
  echo "[FAIL] leaf01 lost fabric reachability after one spine uplink failure"
  exit 1
fi

if clab_exec vm-etudiant ping -c2 -W5 10.20.0.10 | ping_ok; then
  echo "[PASS] vm-etudiant still reaches shared DNS after one spine uplink failure"
else
  echo "[FAIL] service reachability failed after one spine uplink failure"
  exit 1
fi

restore_link
trap - EXIT INT TERM
sleep 6

if clab_exec "$NODE" ip link show "$IFACE" | grep -q "state UP"; then
  echo "[PASS] ${NODE}:${IFACE} restored"
else
  echo "[FAIL] ${NODE}:${IFACE} did not restore"
  exit 1
fi

