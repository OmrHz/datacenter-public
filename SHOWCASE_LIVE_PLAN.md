# 20-Minute Live Showcase Plan

Goal: show the professor the datacenter behavior manually, not only script results. Use scripts only as backup validation.

Before starting:

```bash
make render
make build
make deploy
```

Open the Containerlab VS Code extension graph and Edgeshark before the presentation.

Live baseline captured on the deployed lab:

```text
make test -> 81 PASS / 0 FAIL / 0 SKIP
```

## 0:00-2:00 - Short Architecture And Fabric Recap

Show the Containerlab graph.

Say:

- Quick reminder from the previous demo: this is a spine-leaf EVPN/VXLAN datacenter.
- `spine1/spine2` are the routed core.
- Every zone is attached to two leafs:
  - `leaf01/leaf02`: student and teacher access.
  - `leaf03/leaf04`: DMZ.
  - `leaf05/leaf06`: research, JupyterHub, K3s.
  - `leaf07/leaf08`: shared and production.
- Today the focus is not the basic fabric explanation. The focus is services, security, HA behavior, monitoring, QoS, and packet captures.

Show only quick proof that the fabric is healthy:

```bash
docker exec clab-datacenter-esi-spine1 vtysh -c "show bgp summary"
docker exec clab-datacenter-esi-leaf01 vtysh -c "show bfd peers"
docker exec clab-datacenter-esi-leaf01 vtysh -c "show bgp l2vpn evpn summary"
docker exec clab-datacenter-esi-leaf03 vtysh -c "show evpn vni"
```

Point only at:

```text
BGP: Peers 8, State/PfxRcd is a number.
BFD: Status up, 300ms interval.
EVPN: spine1/spine2 sessions established.
VNI: DMZ/SHARED/PROD VNIs are present.
```

Capture for this reminder:

- Interface: `leaf01:eth1`.
- Link: `spine1:eth1 <-> leaf01:eth1`.
- Filter:

```text
tcp.port == 179 || udp.port == 3784 || udp.port == 3785 || udp.port == 4789
```

Say:

- BGP and BFD prove the underlay.
- EVPN and VXLAN prove the overlay.
- We already covered this in the previous demo, so we move quickly to the useful services and behavior.

Do not start with `make test`. Start with the design, then prove each behavior manually.

## 2:00-8:00 - Services: SSH, DNS, HTTP, JupyterHub, LDAP/AD, NTP

### 1. SSH From Campus PC

```bash
docker exec -it clab-datacenter-esi-campus-pc-etudiant ssh -o StrictHostKeyChecking=no student@10.10.1.10 
```

Live output to point at:

```text
ssh student@10.10.1.10 hostname -> vm-etudiant
10.10.2.10 -> 100% packet loss
```

Say:

- Campus student can access its own VM.
- Campus student cannot access the prof/teacher VM.

### 2. DNS

```bash
docker exec clab-datacenter-esi-vm-etudiant dig +short jupyter.esi.dz
docker exec clab-datacenter-esi-vm-etudiant dig +short talent.esi.dz
```

Live output:

```text
10.30.0.10
10.40.1.10
```

### 3. HTTP

```bash
docker exec clab-datacenter-esi-campus-pc-etudiant curl -s http://www.esi.dz/
docker exec clab-datacenter-esi-campus-pc-etudiant curl -s http://talent.esi.dz/
```

Live output:

```text
OK
OK
```

### 4. JupyterHub

```bash
docker exec clab-datacenter-esi-vm-etudiant curl -sL http://10.30.0.10:8000/hub/login | head
```

Live output starts with:

```html
<!DOCTYPE HTML>
<html lang="en">
<title>JupyterHub</title>
```

Optional GUI tunnel:

```bash
ssh-keygen -f '/home/omar/.ssh/known_hosts' -R '10.189.1.10'
ssh -N -L 127.0.0.1:18000:10.30.0.10:8000 student@10.189.1.10
```

Open:

```text
http://127.0.0.1:18000/hub/login
```

### 5. LDAP / AD

```bash
docker exec clab-datacenter-esi-vm-etudiant ldapsearch -x -H ldap://10.39.8.10 -b dc=esi,dc=dz "(objectClass=organizationalUnit)" ou
```

Live output to point at:

```text
ou: etudiants
ou: enseignants
```

Show all user accounts and their organizational units:

```bash
docker exec clab-datacenter-esi-vm-etudiant ldapsearch -x -H ldap://10.39.8.10 -b dc=esi,dc=dz "(uid=*)" uid cn mail
```

Live output to point at:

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

Authenticate as the student user without putting the password in the command:

```bash
docker exec -it clab-datacenter-esi-vm-etudiant ldapwhoami -x -H ldap://10.39.8.10 -D "uid=student,ou=etudiants,dc=esi,dc=dz" -W
```

When prompted, type the LDAP password. Expected result:

```text
dn:uid=student,ou=etudiants,dc=esi,dc=dz
```

### 6. NTP

```bash
docker exec clab-datacenter-esi-vm-etudiant chronyc sources -v
```

Live output:

```text
^* 10.39.7.10  Stratum 5  Reach 77
```

Capture points:

- SSH/student isolation: capture `firewall01:eth2`.
- DNS: capture `vm-dns:eth1`.
- DMZ HTTP: capture `vm-www:eth1`.
- JupyterHub: capture `vm-k3s-master:eth1`.
- AD/LDAP: capture `vm-ad:eth1`.
- NTP: capture `vm-ntp:eth1`.

Edgeshark filters:

```text
tcp.port == 22 || icmp
udp.port == 53 || tcp.port == 53
tcp.port == 80
tcp.port == 8000
tcp.port == 389
udp.port == 123
```

## 8:00-12:00 - Security Policy: Allowed And Blocked Flows

Show allowed internet-to-DMZ:

```bash
docker exec clab-datacenter-esi-internet-client01 curl -s http://10.40.0.10/
docker exec clab-datacenter-esi-internet-client01 curl -s http://10.40.1.10/
```

Live output:

```text
OK
OK
```

Show blocked internet-to-internal:

```bash
docker exec clab-datacenter-esi-internet-client01 ping -c2 -W2 10.39.8.10
docker exec clab-datacenter-esi-internet-client01 curl -m 3 http://10.30.0.10:8000/hub/login
```

Live blocked ping output:

```text
2 packets transmitted, 0 received, 100% packet loss
```

Show student isolation:

```bash
docker exec clab-datacenter-esi-campus-pc-etudiant ping -c2 -W2 10.10.2.10
docker exec clab-datacenter-esi-campus-pc-etudiant ssh -o StrictHostKeyChecking=no student@10.10.1.10 hostname
```

Live output:

```text
10.10.2.10 -> 100% packet loss
ssh student@10.10.1.10 hostname -> vm-etudiant
```

Capture points:

- Internet to DMZ: capture `firewall01:eth4`.
- Campus student policy: capture `firewall01:eth2`.
- DMZ service side: capture `vm-www:eth1`.

Edgeshark filters:

```text
icmp
tcp.port == 80 || tcp.port == 8000 || tcp.port == 389 || tcp.port == 22
```

Say:

- Route leaking controls who has routes.
- The firewall controls which services are allowed.
- DMZ is reachable from outside, but internal services are not exposed.

## 12:00-16:00 - Manual High Availability Demo: Server Bond Failure

Show bond status:

```bash
docker exec clab-datacenter-esi-server-ha-01 cat /proc/net/bonding/bond0
```

Live output to point at:

```text
Bonding Mode: fault-tolerance (active-backup)
Currently Active Slave: eth1
Slave Interface: eth1
Slave Interface: eth2
MII Status: up
```

Baseline while `eth1` is active:

```bash
docker exec clab-datacenter-esi-leaf08 ping -I VRF_PROD -c3 10.31.0.10
```

Disable the active member:

```bash
docker exec clab-datacenter-esi-server-ha-01 ip link set eth1 down
```

Verify the bond moved to `eth2`:

```bash
docker exec clab-datacenter-esi-server-ha-01 cat /proc/net/bonding/bond0
```

Verify service is still reachable through `leaf07`, because `eth2` is connected to `leaf07`:

```bash
docker exec clab-datacenter-esi-leaf07 ping -I VRF_PROD -c3 10.31.0.10
```

Restore immediately:

```bash
docker exec clab-datacenter-esi-server-ha-01 ip link set eth1 up
```

Verify the bond returned to primary `eth1`, then test from `leaf08`:

```bash
docker exec clab-datacenter-esi-server-ha-01 cat /proc/net/bonding/bond0
docker exec clab-datacenter-esi-leaf08 ping -I VRF_PROD -c3 10.31.0.10
```

Capture point:

- Server bond failover: capture `server-ha-01:eth2` so you can see traffic after `eth1` is disabled.

Important explanation:

- `eth1` connects to `leaf08`.
- `eth2` connects to `leaf07`.
- When `eth1` is restored, the bond reselects primary `eth1`.
- Therefore, `leaf07` ping after restore can fail; this is expected. Use `leaf08` after restore.

## 16:00-18:00 - Firewall HA And Monitoring

Show active VIP owner:

```bash
docker exec clab-datacenter-esi-firewall01 ip -4 addr show | grep -E "192.168.30.1|192.168.40.1|172.20.0.254|10.50.1.254"
docker exec clab-datacenter-esi-firewall02 ip -4 addr show | grep -E "192.168.30.1|192.168.40.1|172.20.0.254|10.50.1.254"
```

Live VIPs currently on `firewall01`:

```text
10.50.1.254/24 on eth1
192.168.30.1/24 on eth2
192.168.40.1/24 on eth3
172.20.0.254/24 on eth4
```

Controlled failover:

```bash
docker pause clab-datacenter-esi-firewall01
sleep 5
docker exec clab-datacenter-esi-firewall02 ip -4 addr show | grep -E "192.168.30.1|192.168.40.1|172.20.0.254|10.50.1.254"
docker exec clab-datacenter-esi-campus-pc-etudiant ping -c3 10.10.1.10
docker unpause clab-datacenter-esi-firewall01
```

Unpause `firewall01` before moving to monitoring.

Capture point:

- Firewall HA failover: capture `firewall02:eth2` to see the backup firewall take the campus student VIP path.

Edgeshark filter:

```text
vrrp || ip.proto == 112 || icmp
```

Open monitoring:

```text
http://10.189.1.33:8080
```

Terminal alternative:

```bash
docker exec clab-datacenter-esi-monitoring01 wget -q -O - http://127.0.0.1:8080 | head
```

Live output starts with:

```html
<title>ESI Datacenter Showcase Monitor</title>
<h1>ESI Datacenter Showcase Monitor</h1>
```

## 18:00-20:00 - QoS And Closing

Show QoS classes from the Ansible source of truth:

```bash
sed -n '/^qos:/,/^evpn_multihoming:/p' ansible/group_vars/fabric.yml
```

Show installed Linux priority queues and the three queue classes:

```bash
docker exec clab-datacenter-esi-leaf05 tc qdisc show dev eth1
docker exec clab-datacenter-esi-leaf05 tc class show dev eth1
docker exec clab-datacenter-esi-leaf05 tc -s qdisc show dev eth1
```

Live output:

```text
qdisc prio 1: root refcnt 17 bands 3 priomap ...
class prio 1:1 parent 1:
class prio 1:2 parent 1:
class prio 1:3 parent 1:
```

Say:

- We model three classes: critical, important, best effort.
- `fabric.yml` shows the traffic examples for each class.
- `tc class show` proves the three Linux priority classes exist on the demo leaf uplink.
- `tc filter show` is intentionally empty today because real DSCP/port classification is future work.

End with the full validation only as proof:

```bash
make test
```

Final message:

```text
81 PASS / 0 FAIL / 0 SKIP
```
