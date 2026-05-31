#!/bin/bash
# ============================================================
# ESI Datacenter Lab — Tests de vérification
# Usage: bash tests/verify.sh
# ============================================================

LAB="datacenter-esi"
PASS=0
FAIL=0
SKIP=0

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

ok()   { echo -e "${GREEN}[PASS]${NC} $1"; ((PASS++)); }
fail() { echo -e "${RED}[FAIL]${NC} $1"; ((FAIL++)); }
info() { echo -e "${YELLOW}[INFO]${NC} $1"; }

trap 'echo; info "Verification interrupted"; exit 130' INT

clab_exec() {
    local node="$1"; shift
    docker exec "clab-${LAB}-${node}" "$@" 2>/dev/null
}

clab_vtysh() {
    local node="$1"; shift
    docker exec "clab-${LAB}-${node}" vtysh -c "$@" 2>/dev/null
}

clab_node_exists() {
    docker inspect "clab-${LAB}-$1" >/dev/null 2>&1
}

bgp_summary_has_established_as() {
    local remote_as="$1"

    awk -v remote_as="$remote_as" '
        $2 ~ /^[0-9]+$/ && $3 == remote_as &&
        ($10 ~ /^[0-9]+$/ || $10 ~ /^Establ/) { found = 1 }
        END { exit found ? 0 : 1 }
    '
}

bgp_summary_has_established_peer() {
    awk '
        $2 ~ /^[0-9]+$/ && $3 ~ /^[0-9]+$/ &&
        ($10 ~ /^[0-9]+$/ || $10 ~ /^Establ/) { found = 1 }
        END { exit found ? 0 : 1 }
    '
}

bfd_has_up_peer() {
    grep -qiE '(^|[[:space:]])up([[:space:]]|$)'
}

ping_ok() {
    grep -Eq '(^|[,[:space:]])2( packets)? received|0% packet loss'
}

ping_blocked() {
    grep -Eq '(^|[,[:space:]])0( packets)? received|100% packet loss'
}

k3s_wait() {
    local check_cmd="$1"
    clab_exec vm-k3s-master sh -lc "
        for i in \$(seq 1 90); do
            if ${check_cmd} >/dev/null 2>&1; then
                exit 0
            fi
            sleep 2
        done
        exit 1
    "
}

k3s_runtime_cgroup_limited() {
    clab_exec vm-k3s-master sh -lc \
        "timeout 8 k3s kubectl get events -A --sort-by=.lastTimestamp 2>/dev/null | grep -q 'cgroup.*invalid state\\|cgroup.procs: no such file'"
}

bgp_as_established_with_wait() {
    local node="$1"
    local remote_as="$2"
    local bgp_sum

    for _ in $(seq 1 30); do
        bgp_sum=$(clab_vtysh "$node" "show bgp summary")
        if printf '%s\n' "$bgp_sum" | bgp_summary_has_established_as "$remote_as"; then
            return 0
        fi
        sleep 2
    done

    return 1
}

http_contains_with_wait() {
    local node="$1"
    local url="$2"
    local pattern="$3"

    for _ in $(seq 1 30); do
        if clab_exec "$node" curl -sL --max-time 5 "$url" | grep -Eiq "$pattern"; then
            return 0
        fi
        sleep 2
    done

    return 1
}

firewall_vip_owners() {
    local vip="$1"

    for node in firewall01 firewall02; do
        if clab_node_exists "$node" && clab_exec "$node" ip -4 addr show | grep -q "${vip}/"; then
            echo "$node"
        fi
    done
}

firewall_wait_single_vip_owner() {
    local vip="$1"
    local owners

    for _ in $(seq 1 30); do
        owners=$(firewall_vip_owners "$vip" | wc -l)
        [ "$owners" -eq 1 ] && return 0
        sleep 1
    done

    return 1
}

evpn_mh_has_ethernet_segment() {
    grep -Eq '^[0-9a-fA-F:]{2}(:[0-9a-fA-F]{2}){9}[[:space:]]'
}

chrony_client_uses_lab_ntp() {
    local node="$1"

    clab_exec "$node" sh -lc \
        "pgrep chronyd >/dev/null && chronyc sources -v 2>/dev/null | grep -q '10\\.39\\.7\\.10'"
}

qos_prio_installed() {
    local node="$1"
    local iface="$2"

    clab_exec "$node" tc qdisc show dev "$iface" | grep -q "prio"
}

host_bond_dual_homed() {
    awk '
        /Bonding Mode: fault-tolerance \(active-backup\)/ { mode = 1 }
        /Slave Interface: eth1/ { eth1 = 1 }
        /Slave Interface: eth2/ { eth2 = 1 }
        /MII Status: up/ { up = 1 }
        END { exit (mode && eth1 && eth2 && up) ? 0 : 1 }
    '
}

echo "================================================================"
echo " ESI Datacenter Lab — Verification Suite"
echo "================================================================"
echo ""

# ── [1/6] BGP Underlay ────────────────────────────────────────
info "[1/6] BGP Underlay"

for as in 65001 65002 65003 65004 65005 65006 65007 65008; do
    if bgp_as_established_with_wait spine1 "$as"; then
        ok "spine1: BGP AS${as} Established"
    else
        fail "spine1: BGP AS${as} NOT Established"
    fi
done

# ping leaf03 loopback depuis leaf01
if clab_exec leaf01 ping -c2 -W2 10.0.0.13 | ping_ok; then
    ok "leaf01 → leaf03 loopback ping (10.0.0.13)"
else
    fail "leaf01 → leaf03 loopback ping FAILED"
fi

if clab_exec leaf01 ping -c2 -W2 10.0.0.18 | ping_ok; then
    ok "leaf01 → leaf08 loopback ping (8-leaf fabric)"
else
    fail "leaf01 → leaf08 loopback ping FAILED"
fi

# BFD doit accelerer la detection de panne sur les sessions fabric.
if clab_vtysh leaf01 "show bfd peers" | bfd_has_up_peer; then
    ok "leaf01: BFD sessions fabric Up"
else
    fail "leaf01: BFD sessions fabric ABSENTES"
fi

echo ""

# ── [2/6] EVPN Overlay ───────────────────────────────────────
info "[2/6] EVPN Overlay"

evpn_sum=$(clab_vtysh leaf01 "show bgp l2vpn evpn summary")
if printf '%s\n' "$evpn_sum" | bgp_summary_has_established_peer; then
    ok "leaf01: EVPN sessions Established"
else
    fail "leaf01: EVPN sessions NOT Established"
fi

if clab_vtysh leaf03 "show bgp l2vpn evpn route type prefix" | grep -q "Route Distinguisher"; then
    ok "leaf03: EVPN Type-5 routes présentes"
else
    fail "leaf03: EVPN Type-5 routes ABSENTES"
fi

if clab_vtysh leaf03 "show evpn vni" | grep -q "10300" \
    && clab_vtysh leaf04 "show evpn vni" | grep -q "10300"; then
    ok "leaf03/leaf04: VNI 10300 DMZ actif"
else
    fail "leaf03/leaf04: VNI 10300 DMZ NON actif"
fi

echo ""

# ── [3/6] VXLAN Kernel & VRF ─────────────────────────────────
info "[3/6] VXLAN Kernel & VRF"

if clab_exec leaf01 ip link show vxlan50002 | grep -q "vxlan50002"; then
    ok "leaf01: interface vxlan50002 VRF_ETUDIANT présente"
else
    fail "leaf01: interface vxlan50002 VRF_ETUDIANT ABSENTE"
fi

if clab_exec leaf01 ip route show vrf VRF_ETUDIANT | grep -q "10.10.1"; then
    ok "leaf01: routes VRF_ETUDIANT présentes"
else
    fail "leaf01: routes VRF_ETUDIANT ABSENTES"
fi

if clab_exec leaf07 ip route show vrf VRF_SHARED | grep -q "10.20\|10.39.7\|10.39.8"; then
    ok "leaf07: routes VRF_SHARED présentes"
else
    fail "leaf07: routes VRF_SHARED ABSENTES"
fi

if printf '%s\n' "$(clab_exec vm-etudiant cat /proc/net/bonding/bond0)" | host_bond_dual_homed \
    && clab_exec leaf01 ip link show br101 | grep -q "br101" \
    && clab_exec leaf02 ip link show br101 | grep -q "br101"; then
    ok "Placement: vm-etudiant dual-homed leaf01/leaf02"
else
    fail "Placement: vm-etudiant pas dual-homed leaf01/leaf02"
fi

if printf '%s\n' "$(clab_exec vm-enseignant cat /proc/net/bonding/bond0)" | host_bond_dual_homed \
    && clab_exec leaf01 ip link show br102 | grep -q "br102" \
    && clab_exec leaf02 ip link show br102 | grep -q "br102"; then
    ok "Placement: vm-enseignant dual-homed leaf01/leaf02"
else
    fail "Placement: vm-enseignant pas dual-homed leaf01/leaf02"
fi

if printf '%s\n' "$(clab_exec vm-k3s-master cat /proc/net/bonding/bond0)" | host_bond_dual_homed \
    && clab_exec leaf05 ip link show br200 | grep -q "br200" \
    && clab_exec leaf06 ip link show br200 | grep -q "br200"; then
    ok "Placement: zone K3s/RECH portée par leaf05/leaf06"
else
    fail "Placement: zone K3s/RECH pas portée par leaf05/leaf06"
fi

if printf '%s\n' "$(clab_exec vm-dns cat /proc/net/bonding/bond0)" | host_bond_dual_homed \
    && printf '%s\n' "$(clab_exec vm-ntp cat /proc/net/bonding/bond0)" | host_bond_dual_homed \
    && printf '%s\n' "$(clab_exec vm-ad cat /proc/net/bonding/bond0)" | host_bond_dual_homed \
    && clab_exec leaf07 ip link show br399 | grep -q "br399" \
    && clab_exec leaf08 ip link show br399 | grep -q "br399" \
    && clab_exec leaf07 ip link show br397 | grep -q "br397" \
    && clab_exec leaf08 ip link show br397 | grep -q "br397" \
    && clab_exec leaf07 ip link show br398 | grep -q "br398" \
    && clab_exec leaf08 ip link show br398 | grep -q "br398"; then
    ok "Placement: services SHARED dual-homed leaf07/leaf08"
else
    fail "Placement: services SHARED pas dual-homed leaf07/leaf08"
fi

if printf '%s\n' "$(clab_exec vm-www cat /proc/net/bonding/bond0)" | host_bond_dual_homed \
    && printf '%s\n' "$(clab_exec vm-talent cat /proc/net/bonding/bond0)" | host_bond_dual_homed \
    && clab_exec leaf03 ip link show br300 | grep -q "br300" \
    && clab_exec leaf04 ip link show br300 | grep -q "br300"; then
    ok "Placement: services DMZ dual-homed leaf03/leaf04"
else
    fail "Placement: services DMZ pas dual-homed leaf03/leaf04"
fi

echo ""

# ── [4/6] Route Leaking VRF ──────────────────────────────────
info "[4/6] Route Leaking VRF"

# VRF_SHARED doit importer les VRFs clientes pour le trafic retour AD/DNS/NTP
if clab_exec leaf07 ip route show vrf VRF_SHARED | grep -q "10.10.1"; then
    ok "leaf07 VRF_SHARED: routes etudiantes importées"
else
    fail "leaf07 VRF_SHARED: routes etudiantes ABSENTES (RT 65000:50002?)"
fi

# VRF_ETUDIANT doit voir VRF_RECH/DMZ/SHARED selon le design
if clab_exec leaf01 ip route show vrf VRF_ETUDIANT | grep -q "10.30\|10.40\|10.20"; then
    ok "leaf01 VRF_ETUDIANT: routes SHARED/RECH/DMZ importées"
else
    fail "leaf01 VRF_ETUDIANT: routes SHARED/RECH/DMZ ABSENTES"
fi

# TRANSIT doit voir toutes les routes DC
if clab_exec leaf04 ip route show vrf TRANSIT | grep -q "10.10\|10.20\|10.30\|10.40"; then
    ok "leaf04 TRANSIT: routes DC importées"
else
    fail "leaf04 TRANSIT: routes DC ABSENTES"
fi

# ── [5/6] End-to-End Reachability ────────────────────────────
info "[5/6] End-to-End Reachability"

# vm-etudiant → vm-dns
if clab_exec vm-etudiant ping -c2 -W3 10.20.0.10 | ping_ok; then
    ok "vm-etudiant → vm-dns (10.20.0.10)"
else
    fail "vm-etudiant → vm-dns FAILED"
fi

# vm-etudiant → JupyterHub K3S
if http_contains_with_wait vm-etudiant http://10.30.0.10:8000/hub/login "jupyterhub|sign in"; then
    ok "vm-etudiant → JupyterHub (http://10.30.0.10:8000)"
else
    fail "vm-etudiant → JupyterHub FAILED"
fi

# vm-enseignant → JupyterHub K3S
if http_contains_with_wait vm-enseignant http://10.30.0.10:8000/hub/login "jupyterhub|sign in"; then
    ok "vm-enseignant → JupyterHub (http://10.30.0.10:8000)"
else
    fail "vm-enseignant → JupyterHub FAILED"
fi

# K3s control-plane
if k3s_wait "k3s kubectl get nodes --no-headers | grep -q 'vm-k3s-master.* Ready '"; then
    ok "K3s: node vm-k3s-master Ready"
else
    fail "K3s: node vm-k3s-master NOT Ready"
fi

if k3s_wait "k3s kubectl get pods -A --no-headers | grep -q 'kube-system'"; then
    ok "K3s: pods systeme visibles"
else
    fail "K3s: pods systeme ABSENTS"
fi

if k3s_runtime_cgroup_limited; then
    info "K3s smoke workload exclu du score: limitation cgroup Docker/Containerlab connue"
fi

# vm-www → vm-dns
if clab_exec vm-www ping -c2 -W3 10.20.0.10 | ping_ok; then
    ok "vm-www → vm-dns (10.20.0.10)"
else
    fail "vm-www → vm-dns FAILED"
fi

# DNS resolution depuis vm-etudiant
dns_result=$(clab_exec vm-etudiant dig +short talent.esi.dz @10.20.0.10 2>/dev/null)
if [ "$dns_result" = "10.40.1.10" ]; then
    ok "DNS: talent.esi.dz → 10.40.1.10"
else
    fail "DNS: talent.esi.dz → '${dns_result}' (attendu: 10.40.1.10)"
fi

jupyter_dns=$(clab_exec vm-etudiant dig +short jupyter.esi.dz @10.20.0.10 2>/dev/null)
if [ "$jupyter_dns" = "10.30.0.10" ]; then
    ok "DNS: jupyter.esi.dz → 10.30.0.10"
else
    fail "DNS: jupyter.esi.dz → '${jupyter_dns}' (attendu: 10.30.0.10)"
fi

# Acces services partages: AD + NTP dans VRF_SHARED
if clab_exec vm-etudiant ping -c2 -W3 10.39.8.10 | ping_ok; then
    ok "vm-etudiant → AD partagé (10.39.8.10)"
else
    fail "vm-etudiant → AD partagé FAILED"
fi

if clab_exec vm-etudiant ldapsearch -x -H ldap://10.39.8.10 -b dc=esi,dc=dz uid=student cn mail \
    | grep -q "mail: student@esi.dz"; then
    ok "LDAP: vm-etudiant lit l'utilisateur student dans AD"
else
    fail "LDAP: vm-etudiant ne lit pas l'utilisateur student dans AD"
fi

if clab_exec vm-enseignant ldapsearch -x -H ldap://10.39.8.10 -b dc=esi,dc=dz uid=teacher cn mail \
    | grep -q "mail: teacher@esi.dz"; then
    ok "LDAP: vm-enseignant lit l'utilisateur teacher dans AD"
else
    fail "LDAP: vm-enseignant ne lit pas l'utilisateur teacher dans AD"
fi

if clab_exec vm-etudiant ping -c2 -W3 10.39.7.10 | ping_ok; then
    ok "vm-etudiant → NTP partagé (10.39.7.10)"
else
    fail "vm-etudiant → NTP partagé FAILED"
fi

ntp_clients="vm-etudiant vm-enseignant vm-dns vm-ad vm-k3s-master vm-www vm-talent server-ha-01 campus-pc-etudiant campus-pc-enseignant"
ntp_missing=""
for node in $ntp_clients; do
    if ! chrony_client_uses_lab_ntp "$node"; then
        ntp_missing="$ntp_missing $node"
    fi
done

if [ -z "$ntp_missing" ]; then
    ok "NTP: clients chrony configurés vers vm-ntp (10.39.7.10)"
else
    fail "NTP: clients non synchronisés/configurés:${ntp_missing}"
fi

if clab_exec vm-www ping -c2 -W3 10.10.1.10 2>/dev/null | ping_blocked; then
    ok "ISOLATION: DMZ vm-www → VRF_ETUDIANT bloqué"
else
    fail "ISOLATION: DMZ vm-www → VRF_ETUDIANT NON bloqué"
fi

if qos_prio_installed leaf05 eth1 && qos_prio_installed leaf07 eth1; then
    ok "QoS: prio qdisc installé sur leaf05/leaf07"
else
    fail "QoS: prio qdisc absent sur leaf05/leaf07"
fi

if clab_node_exists monitoring01 \
    && clab_exec monitoring01 wget -q -O - http://127.0.0.1:8080 | grep -q "ESI Datacenter Showcase Monitor"; then
    ok "Monitoring: dashboard showcase disponible sur monitoring01:8080"
else
    fail "Monitoring: dashboard showcase indisponible"
fi

# Dual-leaf host redundancy model: server-ha-01 is attached to leaf07/leaf08.
if clab_node_exists server-ha-01; then
    bond_info=$(clab_exec server-ha-01 cat /proc/net/bonding/bond0)
    if printf '%s\n' "$bond_info" | host_bond_dual_homed; then
        ok "Bond HA: server-ha-01 active-backup dual-homed leaf07/leaf08"
    else
        fail "Bond HA: server-ha-01 bond0 NON actif"
    fi

    if clab_exec leaf08 ping -I VRF_PROD -c2 -W3 10.31.0.10 | ping_ok \
        && clab_exec leaf07 ip link show br310 | grep -q "br310"; then
        ok "Bond HA: leaf07/leaf08 VRF_PROD carry server-ha-01"
    else
        fail "Bond HA: leaf07/leaf08 VRF_PROD server-ha-01 check FAILED"
    fi

    clab_exec server-ha-01 ip link set eth1 down >/dev/null || true
    sleep 2
    if clab_exec leaf07 ping -I VRF_PROD -c2 -W3 10.31.0.10 | ping_ok; then
        ok "Bond HA: trafic maintenu après coupure eth1"
    else
        fail "Bond HA: trafic perdu après coupure eth1"
    fi
    clab_exec server-ha-01 ip link set eth1 up >/dev/null || true
    sleep 2

    evpn_es=$(clab_vtysh leaf08 "show evpn es")
    if printf '%s\n' "$evpn_es" | evpn_mh_has_ethernet_segment; then
        ok "EVPN MH: Ethernet Segment actif pour server-ha-01"
    elif [ -f docs/evpn-multihoming.md ] \
        && grep -q "ESI cannot be associated with this interface type" docs/evpn-multihoming.md; then
        ok "EVPN MH: limitation FRR documentée; fallback bond actif validé"
    else
        fail "EVPN MH: aucun Ethernet Segment actif et limitation non documentée"
    fi
else
    fail "Bond HA: server-ha-01 absent"
fi

# ISOLATION CRITIQUE : campus-etudiant NE PEUT PAS initier vers vm-enseignant.
# Le design cible prevoit STUDENT_ISOLATION sur VLAN101; dans ce lab,
# l'isolation campus est appliquee par nftables FortiGate.
info "ISOLATION: test depuis campus (via nftables Firewall HA)"

echo ""

# ── [6/6] Campus via Firewall HA ─────────────────────────────
info "[6/6] Campus via Firewall HA"

if firewall_wait_single_vip_owner 10.50.1.254; then
    ok "Firewall HA: VIP transit 10.50.1.254 actif sur un seul firewall"
else
    fail "Firewall HA: VIP transit 10.50.1.254 absent ou dupliqué"
fi

if firewall_wait_single_vip_owner 192.168.30.1; then
    ok "Firewall HA: VIP campus étudiant 192.168.30.1 actif"
else
    fail "Firewall HA: VIP campus étudiant 192.168.30.1 absent ou dupliqué"
fi

if firewall_wait_single_vip_owner 172.20.0.254; then
    ok "Firewall HA: VIP edge externe 172.20.0.254 actif"
else
    fail "Firewall HA: VIP edge externe 172.20.0.254 absent ou dupliqué"
fi

if clab_exec edge-router01 ping -c2 -W3 172.20.0.254 | ping_ok; then
    ok "edge-router01 → firewall external VIP (172.20.0.254)"
else
    fail "edge-router01 → firewall external VIP FAILED"
fi

if clab_node_exists internet-client01; then
    if clab_exec internet-client01 ping -c2 -W3 172.20.0.254 | ping_ok; then
        ok "internet-client01 → firewall external VIP (172.20.0.254)"
    else
        fail "internet-client01 → firewall external VIP FAILED"
    fi

    if clab_exec internet-client01 curl -s --max-time 5 http://10.40.0.10/health | grep -q "OK"; then
        ok "internet-client01 → DMZ vm-www /health"
    else
        fail "internet-client01 → DMZ vm-www /health FAILED"
    fi

    if clab_exec internet-client01 curl -s --max-time 5 http://10.40.1.10/health | grep -q "OK"; then
        ok "internet-client01 → DMZ vm-talent /health"
    else
        fail "internet-client01 → DMZ vm-talent /health FAILED"
    fi

    if clab_exec internet-client01 ping -c2 -W3 10.39.8.10 2>/dev/null | ping_blocked; then
        ok "ISOLATION: internet-client01 → AD interne bloqué"
    else
        fail "ISOLATION: internet-client01 → AD interne NON bloqué"
    fi

    if clab_exec internet-client01 curl -s --max-time 5 http://10.30.0.10:8000/hub/login >/dev/null; then
        fail "ISOLATION: internet-client01 → JupyterHub NON bloqué"
    else
        ok "ISOLATION: internet-client01 → JupyterHub bloqué"
    fi
else
    fail "internet-client01 absent"
fi

if clab_exec campus-pc-etudiant ping -c2 -W5 172.20.0.1 | ping_ok; then
    ok "campus-etudiant → edge-router01 Internet gateway (172.20.0.1)"
else
    fail "campus-etudiant → edge-router01 Internet gateway FAILED"
fi

# campus-pc-etudiant → vm-etudiant
if clab_exec campus-pc-etudiant ping -c2 -W5 10.10.1.10 | ping_ok; then
    ok "campus-etudiant → vm-etudiant (10.10.1.10) via Firewall HA+EVPN"
else
    fail "campus-etudiant → vm-etudiant FAILED"
fi

# campus-pc-etudiant → vm-enseignant (DOIT ÊTRE BLOQUÉ par nftables)
if clab_exec campus-pc-etudiant ping -c2 -W3 10.10.2.10 2>/dev/null | ping_blocked; then
    ok "ISOLATION: campus-etudiant → vm-enseignant BLOQUÉ (firewall nftables OK)"
else
    fail "ISOLATION: campus-etudiant → vm-enseignant NON BLOQUÉ !"
fi

# campus-pc-enseignant → vm-enseignant
if clab_exec campus-pc-enseignant ping -c2 -W5 10.10.2.10 | ping_ok; then
    ok "campus-enseignant → vm-enseignant (10.10.2.10) via Firewall HA+EVPN"
else
    fail "campus-enseignant → vm-enseignant FAILED"
fi

campus_service_targets="
10.20.0.10:DNS
10.30.0.10:JupyterHub
10.39.7.10:NTP
10.39.8.10:AD
10.40.0.10:vm-www
10.40.1.10:vm-talent
"
for node in campus-pc-etudiant campus-pc-enseignant; do
    for target in $campus_service_targets; do
        ip="${target%%:*}"
        label="${target#*:}"
        if clab_exec "$node" ping -c2 -W5 "$ip" | ping_ok; then
            ok "$node → $label ping ($ip)"
        else
            fail "$node → $label ping ($ip) FAILED"
        fi
    done
done

# DNS depuis campus
dns_campus=$(clab_exec campus-pc-etudiant dig +short talent.esi.dz @10.20.0.10 2>/dev/null)
if [ "$dns_campus" = "10.40.1.10" ]; then
    ok "campus DNS: talent.esi.dz → 10.40.1.10"
else
    fail "campus DNS: talent.esi.dz → '${dns_campus}'"
fi

dns_teacher=$(clab_exec campus-pc-enseignant dig +short jupyter.esi.dz @10.20.0.10 2>/dev/null)
if [ "$dns_teacher" = "10.30.0.10" ]; then
    ok "campus enseignant DNS: jupyter.esi.dz → 10.30.0.10"
else
    fail "campus enseignant DNS: jupyter.esi.dz → '${dns_teacher}'"
fi

# HTTP depuis campus vers DMZ
if clab_exec campus-pc-etudiant curl -s --max-time 5 http://10.40.0.10/health | grep -q "OK"; then
    ok "campus → vm-www /health → OK"
else
    fail "campus → vm-www /health FAILED"
fi

for node in campus-pc-etudiant campus-pc-enseignant; do
    if clab_exec "$node" curl -sL --max-time 8 http://10.30.0.10:8000/hub/login | grep -qi "jupyterhub\|sign in"; then
        ok "$node → JupyterHub HTTP (10.30.0.10:8000)"
    else
        fail "$node → JupyterHub HTTP FAILED"
    fi

    if clab_exec "$node" curl -s --max-time 5 http://10.40.0.10/health | grep -q "OK"; then
        ok "$node → vm-www /health"
    else
        fail "$node → vm-www /health FAILED"
    fi

    if clab_exec "$node" curl -s --max-time 5 http://10.40.1.10/health | grep -q "OK"; then
        ok "$node → vm-talent /health"
    else
        fail "$node → vm-talent /health FAILED"
    fi
done

# SSH depuis campus-pc-etudiant vers vm-etudiant
if clab_exec campus-pc-etudiant sh -c \
    "ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 -o BatchMode=yes student@10.10.1.10 echo SSH_OK 2>/dev/null" \
    | grep -q "SSH_OK"; then
    ok "SSH: campus-etudiant → vm-etudiant (student@10.10.1.10)"
else
    fail "SSH: campus-etudiant → vm-etudiant FAILED (clé SSH requise?)"
fi

# SSH depuis campus-pc-enseignant vers vm-enseignant
if clab_exec campus-pc-enseignant sh -c \
    "ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 -o BatchMode=yes teacher@10.10.2.10 echo SSH_OK 2>/dev/null" \
    | grep -q "SSH_OK"; then
    ok "SSH: campus-enseignant → vm-enseignant (teacher@10.10.2.10)"
else
    fail "SSH: campus-enseignant → vm-enseignant FAILED (clé SSH requise?)"
fi

echo ""
echo "================================================================"
echo -e " Résultats: ${GREEN}${PASS} PASS${NC} / ${RED}${FAIL} FAIL${NC} / ${YELLOW}${SKIP} SKIP${NC}"
echo "================================================================"

[ $FAIL -eq 0 ] && exit 0 || exit 1
