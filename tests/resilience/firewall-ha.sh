#!/bin/sh
set -eu

LAB="datacenter-esi"

clab_exec() {
  node="$1"
  shift
  docker exec "clab-${LAB}-${node}" "$@" 2>/dev/null
}

ping_ok() {
  grep -Eq '(^|[,[:space:]])2( packets)? received|0% packet loss'
}

ping_blocked() {
  grep -Eq '(^|[,[:space:]])0( packets)? received|100% packet loss'
}

vip_owner() {
  vip="$1"
  for node in firewall01 firewall02; do
    if clab_exec "$node" ip -4 addr show | grep -q "${vip}/"; then
      echo "$node"
      return 0
    fi
  done
  return 1
}

wait_vip_owner() {
  vip="$1"
  expected="$2"
  for _ in $(seq 1 30); do
    if [ "$(vip_owner "$vip" 2>/dev/null || true)" = "$expected" ]; then
      return 0
    fi
    sleep 1
  done
  return 1
}

restore_active() {
  if [ -n "${active:-}" ]; then
    docker unpause "clab-${LAB}-${active}" >/dev/null 2>&1 || true
  fi
}

active="$(vip_owner 192.168.30.1)"
backup="firewall01"
[ "$active" = "firewall01" ] && backup="firewall02"

trap restore_active EXIT INT TERM

echo "[INFO] Active firewall before failover: $active"
docker pause "clab-${LAB}-${active}" >/dev/null

echo "[INFO] Waiting for VIP failover to $backup"
wait_vip_owner 192.168.30.1 "$backup"
wait_vip_owner 192.168.40.1 "$backup"
wait_vip_owner 172.20.0.254 "$backup"

if clab_exec campus-pc-etudiant ping -c2 -W5 10.10.1.10 | ping_ok; then
  echo "[PASS] campus-etudiant reaches vm-etudiant after firewall failover"
else
  echo "[FAIL] campus-etudiant cannot reach vm-etudiant after firewall failover"
  exit 1
fi

if clab_exec campus-pc-etudiant ping -c2 -W3 10.10.2.10 | ping_blocked; then
  echo "[PASS] student-to-teacher isolation remains blocked after failover"
else
  echo "[FAIL] student-to-teacher isolation failed after failover"
  exit 1
fi

restore_active
trap - EXIT INT TERM
sleep 5

echo "[PASS] Firewall HA failover test completed and active firewall restored"
