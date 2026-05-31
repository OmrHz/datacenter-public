#!/bin/sh
set -e

LAB="${LAB:-datacenter-esi}"
NODE="${1:-}"
IFACE="${2:-}"
ACTION="${3:-down}"

if [ -z "$NODE" ] || [ -z "$IFACE" ]; then
  echo "usage: $0 <node> <interface> [down|up]" >&2
  exit 2
fi

case "$ACTION" in
  down|up) ;;
  *) echo "action must be down or up" >&2; exit 2 ;;
esac

docker exec "clab-${LAB}-${NODE}" ip link set "$IFACE" "$ACTION"
