#!/bin/sh
set -e

FW_NAME="${FW_NAME:-firewall}"
FW_TRANSIT_IP="${FW_TRANSIT_IP:-10.50.1.2}"
FW_INSIDE_DEV="${FW_INSIDE_DEV:-eth1}"
FW_STUDENT_IP="${FW_STUDENT_IP:-192.168.30.2}"
FW_STUDENT_DEV="${FW_STUDENT_DEV:-eth2}"
FW_TEACHER_IP="${FW_TEACHER_IP:-192.168.40.2}"
FW_TEACHER_DEV="${FW_TEACHER_DEV:-eth3}"
FW_EXTERNAL_IP="${FW_EXTERNAL_IP:-172.20.0.2}"
FW_EXTERNAL_DEV="${FW_EXTERNAL_DEV:-eth4}"

sysctl -w net.ipv4.ip_forward=1

ip addr replace "${FW_TRANSIT_IP}/24" dev "$FW_INSIDE_DEV"
ip addr replace "${FW_STUDENT_IP}/24" dev "$FW_STUDENT_DEV"
ip addr replace "${FW_TEACHER_IP}/24" dev "$FW_TEACHER_DEV"
ip addr replace "${FW_EXTERNAL_IP}/24" dev "$FW_EXTERNAL_DEV"
ip link set "$FW_INSIDE_DEV" up
ip link set "$FW_STUDENT_DEV" up
ip link set "$FW_TEACHER_DEV" up
ip link set "$FW_EXTERNAL_DEV" up
ip link set eth5 up 2>/dev/null || true

if [ -f /etc/nftables.conf ]; then
  nft -f /etc/nftables.conf
fi

mkdir -p /usr/local/bin
cat > /usr/local/bin/check_firewall_health.sh <<'HEALTH'
#!/bin/sh
ip link show eth1 >/dev/null 2>&1 || exit 1
ip link show eth2 >/dev/null 2>&1 || exit 1
ip link show eth3 >/dev/null 2>&1 || exit 1
ip link show eth4 >/dev/null 2>&1 || exit 1
nft list ruleset >/dev/null 2>&1 || exit 1
exit 0
HEALTH
chmod +x /usr/local/bin/check_firewall_health.sh

if [ -f /etc/keepalived/keepalived.conf ]; then
  pkill keepalived 2>/dev/null || true
  keepalived -f /etc/keepalived/keepalived.conf --vrrp --dont-fork &
fi

echo "$FW_NAME ready"
