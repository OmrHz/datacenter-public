# Technical Explanation And Command Outputs

This file supports the live demo. It explains the concepts, what each command proves, live output captured from the deployed lab, and useful Edgeshark/Wireshark filters.

## 1. Spine-Leaf Underlay

Use this as a short reminder only. The underlay/overlay was already presented in the previous demo.

Concept:

- The underlay is pure IP routing between spines and leafs.
- eBGP is used between each spine and each leaf.
- Each leaf has a different AS.
- Loopbacks are advertised through BGP and used as VTEP addresses.

Command:

```bash
docker exec clab-datacenter-esi-spine1 vtysh -c "show bgp summary"
```

Live output captured from the deployed lab:

```text
IPv4 Unicast Summary (VRF default):
BGP router identifier 10.0.0.1, local AS number 65000
Peers 8
leaf01(10.1.0.1) 4 65001 ... State/PfxRcd 4
leaf02(10.1.1.1) 4 65002 ... State/PfxRcd 4
leaf03(10.1.2.1) 4 65003 ... State/PfxRcd 4
leaf04(10.1.3.1) 4 65004 ... State/PfxRcd 4
leaf05(10.1.4.1) 4 65005 ... State/PfxRcd 4
leaf06(10.1.5.1) 4 65006 ... State/PfxRcd 4
leaf07(10.1.6.1) 4 65007 ... State/PfxRcd 4
leaf08(10.1.7.1) 4 65008 ... State/PfxRcd 4
Total number of neighbors 8
```

What to explain:

- If the last column is a number, the BGP session is Established.
- If it says `Active`, `Idle`, or `Connect`, the session is not established.

Edgeshark capture:

- Interface: `leaf01:eth1`.
- Physical link in the topology: `spine1:eth1 <-> leaf01:eth1`.
- Reason: this link carries eBGP and BFD between `leaf01` and `spine1`.

Filter:

```text
tcp.port == 179
```

## 2. BFD Fast Failure Detection

Concept:

- BFD detects link or peer failure faster than normal BGP timers.
- BGP uses BFD to withdraw routes quickly.

Command:

```bash
docker exec clab-datacenter-esi-leaf01 vtysh -c "show bfd peers"
```

Live output captured from `leaf01`:

```text
peer 10.1.0.0 local-address 10.1.0.1 vrf default interface eth1
Status: up
Receive interval: 300ms
Transmission interval: 300ms

peer 10.1.0.2 local-address 10.1.0.3 vrf default interface eth2
Status: up
Receive interval: 300ms
Transmission interval: 300ms
```

What to explain:

- `up` means BFD is actively monitoring the fabric peer.
- During a link shutdown, BFD should move to down quickly.

Edgeshark capture:

- Interface: `leaf01:eth1`.
- Physical link in the topology: `spine1:eth1 <-> leaf01:eth1`.

Filter:

```text
udp.port == 3784 || udp.port == 3785
```

Controlled failure demo:

```bash
docker exec clab-datacenter-esi-leaf01 ip link set eth1 down
docker exec clab-datacenter-esi-leaf01 vtysh -c "show bfd peers"
docker exec clab-datacenter-esi-leaf01 ip link set eth1 up
```

Restore the link immediately after showing the BFD state change.

## 3. EVPN/VXLAN Overlay

Concept:

- EVPN is the BGP control plane for overlay routes.
- VXLAN is the tunneling data plane.
- VNI values identify L2/L3 segments.
- VRFs provide macro-segmentation.

Commands:

```bash
docker exec clab-datacenter-esi-leaf01 vtysh -c "show bgp l2vpn evpn summary"
docker exec clab-datacenter-esi-leaf03 vtysh -c "show evpn vni"
docker exec clab-datacenter-esi-leaf07 vtysh -c "show evpn vni"
```

Live EVPN summary from `leaf01`:

```text
BGP router identifier 10.0.0.11, local AS number 65001
Peers 2
spine1(10.1.0.0) 4 65000 ... State/PfxRcd 74
spine2(10.1.0.2) 4 65000 ... State/PfxRcd 74
Total number of neighbors 2
```

Live VNI output from `leaf03`:

```text
VNI        Type VxLAN IF
10300      L2   vxlan10300 ... VRF_DMZ
50006      L3   vxlan50006 ... VRF_DMZ
50007      L3   vxlan50007 ... VRF_SHARED
50005      L3   vxlan50005 ... VRF_PROD
```

Edgeshark capture:

- Interface: `leaf03:eth1`.
- Physical link in the topology: `spine1:eth3 <-> leaf03:eth1`.
- Reason: this shows VXLAN transport for overlay traffic crossing the fabric.

Filter:

```text
udp.port == 4789
```

What to explain:

- VXLAN frames are visible as UDP/4789.
- EVPN avoids flood-only learning by distributing MAC/IP and prefix routes through BGP.

## 4. VRF And Route Leaking

Concept:

- `VRF_ETUDIANT`, `VRF_ENSEIGNANT`, `VRF_RECH`, `VRF_DMZ`, `VRF_SHARED`, and `VRF_PROD` isolate routing tables.
- Route leaking allows selected routes between VRFs through EVPN route-target imports.
- Firewall policy still controls services even when routes exist.

Commands:

```bash
docker exec clab-datacenter-esi-leaf01 ip route show vrf VRF_ETUDIANT
docker exec clab-datacenter-esi-leaf07 ip route show vrf VRF_SHARED
docker exec clab-datacenter-esi-leaf04 ip route show vrf TRANSIT
```

Live output snippets:

```text
leaf01 VRF_ETUDIANT:
10.10.1.0/24 dev br101 proto kernel scope link src 10.10.1.1
10.20.0.0/24 ... nexthop via 10.0.0.18 ... nexthop via 10.0.0.17
10.30.0.0/24 ... nexthop via 10.0.0.15 ... nexthop via 10.0.0.16
10.40.0.0/24 ... nexthop via 10.0.0.14 ... nexthop via 10.0.0.13

leaf07 VRF_SHARED:
10.20.0.0/24 dev br399 proto kernel scope link src 10.20.0.1
10.39.7.0/24 dev br397 proto kernel scope link src 10.39.7.1
10.39.8.0/24 dev br398 proto kernel scope link src 10.39.8.1

leaf04 TRANSIT:
10.50.1.0/24 dev br-fw-ha proto kernel scope link src 10.50.1.1
172.20.0.0/24 ... nexthop via 10.50.1.3 ... nexthop via 10.50.1.2
192.168.30.0/24 ... nexthop via 10.50.1.3 ... nexthop via 10.50.1.2
```

What to explain:

- Seeing a route means the VRF can route to that prefix.
- It does not mean every application is allowed. The firewall still filters.

## 5. SSH, DNS, HTTP, JupyterHub, LDAP/AD, NTP

### 1. SSH From Campus PC

Campus student access commands:

```bash
docker exec clab-datacenter-esi-campus-pc-etudiant ssh -o StrictHostKeyChecking=no student@10.10.1.10 hostname
docker exec clab-datacenter-esi-campus-pc-etudiant ping -c2 -W2 10.10.2.10
```

What it proves:

- The student campus PC can access the student VM.
- The student campus PC cannot initiate traffic to the prof/teacher VM.

Live output:

```text
vm-etudiant
10.10.2.10 -> 100% packet loss
```

### 2. DNS

DNS commands:

```bash
docker exec clab-datacenter-esi-vm-etudiant dig +short jupyter.esi.dz @10.20.0.10
docker exec clab-datacenter-esi-vm-etudiant dig +short talent.esi.dz @10.20.0.10
```

Live output:

```text
10.30.0.10
10.40.1.10
```

### 3. HTTP

DMZ HTTP service commands:

```bash
docker exec clab-datacenter-esi-campus-pc-etudiant curl -s http://www.esi.dz/health
docker exec clab-datacenter-esi-campus-pc-etudiant curl -s http://talent.esi.dz/health
```

What it proves:

- Campus student traffic can reach the allowed DMZ web services by DNS name.
- `www.esi.dz` resolves to the ESI/web service.
- `talent.esi.dz` resolves to the talent service.

Live output:

```text
OK
OK
```

### 4. JupyterHub

JupyterHub command:

```bash
docker exec clab-datacenter-esi-vm-etudiant curl -sL http://10.30.0.10:8000/hub/login | head
```

Live output starts with:

```html
<!DOCTYPE HTML>
<html lang="en">
<title>JupyterHub</title>
```

### 5. LDAP / AD

AD/LDAP directory structure command:

```bash
docker exec clab-datacenter-esi-vm-etudiant ldapsearch -x -H ldap://10.39.8.10 -b dc=esi,dc=dz "(objectClass=organizationalUnit)" ou
```

What it proves:

- The directory has separate organizational units for students and teachers.

Live output:

```text
ou: etudiants
ou: enseignants
```

AD/LDAP user lookup command:

```bash
docker exec clab-datacenter-esi-vm-etudiant ldapsearch -x -H ldap://10.39.8.10 -b dc=esi,dc=dz "(uid=*)" uid cn mail
```

What it proves:

- The user accounts exist.
- `student` is under `ou=etudiants`.
- `teacher` is under `ou=enseignants`.

Live output:

```text
dn: uid=student,ou=etudiants,dc=esi,dc=dz
cn: Etudiant ESI
uid: student
mail: student@esi.dz

dn: uid=teacher,ou=enseignants,dc=esi,dc=dz
cn: Enseignant ESI
uid: teacher
mail: teacher@esi.dz
```

AD/LDAP authentication command:

```bash
docker exec -it clab-datacenter-esi-vm-etudiant ldapwhoami -x -H ldap://10.39.8.10 -D "uid=student,ou=etudiants,dc=esi,dc=dz" -W
```

What it proves:

- The LDAP directory is not only searchable anonymously; it can authenticate a real user bind.
- The password is typed interactively and is not exposed in the command history.

Expected result:

```text
dn:uid=student,ou=etudiants,dc=esi,dc=dz
```

### 6. NTP

NTP command:

```bash
docker exec clab-datacenter-esi-vm-etudiant chronyc sources -v
```

Live output:

```text
^* 10.39.7.10  Stratum 5  Reach 77
```

Edgeshark capture points:

- SSH/student isolation: `firewall01:eth2`.
- DNS: `vm-dns:eth1`.
- DMZ HTTP: `vm-www:eth1`.
- JupyterHub: `vm-k3s-master:eth1`.
- AD/LDAP: `vm-ad:eth1`.
- NTP: `vm-ntp:eth1`.

Filters:

```text
tcp.port == 22 || icmp
udp.port == 53 || tcp.port == 53
tcp.port == 80
tcp.port == 8000
tcp.port == 389
udp.port == 123
```

## 6. Security Policy

Concept:

- DMZ services are exposed from the external side.
- Internal services such as AD and JupyterHub are not exposed to the internet client.
- Campus students can reach student services but cannot initiate traffic to teacher services.

Allowed DMZ:

```bash
docker exec clab-datacenter-esi-internet-client01 curl -s http://10.40.0.10/health
docker exec clab-datacenter-esi-internet-client01 curl -s http://10.40.1.10/health
```

Live output:

```text
OK
OK
```

Blocked internal access:

```bash
docker exec clab-datacenter-esi-internet-client01 ping -c2 -W2 10.39.8.10
docker exec clab-datacenter-esi-internet-client01 curl -m 3 http://10.30.0.10:8000/hub/login
```

Live blocked output:

```text
2 packets transmitted, 0 received, 100% packet loss
curl: (28) Operation timed out
```

Edgeshark capture points:

- Internet/DMZ policy: `firewall01:eth4`.
- Campus student policy: `firewall01:eth2`.
- DMZ server side: `vm-www:eth1`.

Filters:

```text
icmp
tcp.port == 80 || tcp.port == 8000 || tcp.port == 389
```

## 7. Server Dual-Homing

Concept:

- Servers are connected to two leafs in their zone.
- The current lab uses Linux bonding in `active-backup` mode.
- This is not LACP. It is the stable Containerlab approximation for dual-homed service resiliency.

Command:

```bash
docker exec clab-datacenter-esi-server-ha-01 cat /proc/net/bonding/bond0
```

Live output:

```text
Bonding Mode: fault-tolerance (active-backup)
Currently Active Slave: eth1
Slave Interface: eth1
Slave Interface: eth2
MII Status: up
```

Controlled failure demo:

```bash
docker exec clab-datacenter-esi-leaf08 ping -I VRF_PROD -c3 10.31.0.10
docker exec clab-datacenter-esi-server-ha-01 ip link set eth1 down
docker exec clab-datacenter-esi-server-ha-01 cat /proc/net/bonding/bond0
docker exec clab-datacenter-esi-leaf07 ping -I VRF_PROD -c3 10.31.0.10
docker exec clab-datacenter-esi-server-ha-01 ip link set eth1 up
docker exec clab-datacenter-esi-server-ha-01 cat /proc/net/bonding/bond0
docker exec clab-datacenter-esi-leaf08 ping -I VRF_PROD -c3 10.31.0.10
```

Edgeshark capture:

- Interface: `server-ha-01:eth2`.
- Reason: after `eth1` is disabled, this interface shows traffic continuing through the backup member.

Expected result during the demo:

```text
eth1 up   -> active slave eth1 -> leaf08 ping works
eth1 down -> active slave eth2 -> leaf07 ping works
eth1 up   -> active slave eth1 -> leaf08 ping works again
```

Important note:

- `leaf07` ping after restoring `eth1` can fail. That is expected because `primary_reselect always` moves the active bond member back to `eth1`, which is connected to `leaf08`.

## 8. Firewall HA

Concept:

- `firewall01` and `firewall02` use VRRP VIPs.
- One firewall owns the VIPs at a time.
- If the active firewall fails, the backup takes over.

Find VIP owner:

```bash
docker exec clab-datacenter-esi-firewall01 ip -4 addr show | grep -E "192.168.30.1|192.168.40.1|172.20.0.254|10.50.1.254"
docker exec clab-datacenter-esi-firewall02 ip -4 addr show | grep -E "192.168.30.1|192.168.40.1|172.20.0.254|10.50.1.254"
```

Live output currently shows the VIPs on `firewall01`:

```text
10.50.1.254/24 on eth1
192.168.30.1/24 on eth2
192.168.40.1/24 on eth3
172.20.0.254/24 on eth4
```

Controlled failover demo:

```bash
docker pause clab-datacenter-esi-firewall01
sleep 5
docker exec clab-datacenter-esi-firewall02 ip -4 addr show | grep -E "192.168.30.1|192.168.40.1|172.20.0.254"
docker exec clab-datacenter-esi-campus-pc-etudiant ping -c3 10.10.1.10
docker unpause clab-datacenter-esi-firewall01
```

Unpause the firewall before moving to the next demo section.

Edgeshark capture point:

- Interface: `firewall02:eth2`.
- Reason: during failover, the backup firewall takes the campus student VIP path on this interface.

Filters:

```text
vrrp
ip.proto == 112
icmp
```

## 9. Monitoring

Concept:

- `monitoring01` is a lightweight showcase dashboard.
- It checks service reachability and presents a simple health view.

Open:

```text
http://10.189.1.33:8080
```

Terminal command:

```bash
docker exec clab-datacenter-esi-monitoring01 wget -q -O - http://127.0.0.1:8080 | head
```

Live output starts with:

```html
<title>ESI Datacenter Showcase Monitor</title>
<h1>ESI Datacenter Showcase Monitor</h1>
```

## 10. QoS

Concept:

- The lab defines three classes:
  - critical: BGP, BFD, EVPN, DNS, AD.
  - important: JupyterHub, K3s, HTTP/HTTPS.
  - best effort: bulk traffic.
- The current implementation installs Linux `tc prio` queues on selected leaf uplinks.
- It validates configuration, not ASIC-level QoS performance.

Commands:

```bash
sed -n '/^qos:/,/^evpn_multihoming:/p' ansible/group_vars/fabric.yml
docker exec clab-datacenter-esi-leaf05 tc qdisc show dev eth1
docker exec clab-datacenter-esi-leaf05 tc class show dev eth1
docker exec clab-datacenter-esi-leaf05 tc -s qdisc show dev eth1
```

Live output:

```text
critical: BGP, EVPN, BFD, DNS, AD
important: JupyterHub, K3s, HTTP/HTTPS, pedagogic access
best_effort: bulk traffic, downloads, backups
qdisc prio 1: root refcnt 17 bands 3 priomap 1 2 2 2 1 2 0 0 1 1 1 1 1 1 1 1
class prio 1:1 parent 1:
class prio 1:2 parent 1:
class prio 1:3 parent 1:
```

Important limitation:

- `tc class show` proves the three Linux priority bands exist.
- `fabric.yml` proves the intended traffic-to-class mapping.
- `tc filter show dev eth1` is empty in the current lab because DSCP/port classification is not implemented yet.

## 11. Final Validation

Use this at the end, not at the beginning:

```bash
make test
```

Final live result:

```text
81 PASS / 0 FAIL / 0 SKIP
```

Why not start with this:

- The professor wants to see technical actions and packet behavior.
- `make test` is only the final proof that all manual demos match the automated validation.
