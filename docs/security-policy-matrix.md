# Security Policy Matrix

This file documents the demo security policy implemented by VRF route leaking plus the HA firewall nftables rules.

## Segmentation Model

| Zone | VRF / subnet | Main role |
| --- | --- | --- |
| Students | `VRF_ETUDIANT` / `10.10.1.0/24` | Student VM and campus student access |
| Teachers | `VRF_ENSEIGNANT` / `10.10.2.0/24` | Teacher VM and campus teacher access |
| Research | `VRF_RECH` / `10.30.0.0/24` | JupyterHub and K3s workloads |
| Production | `VRF_PROD` / `10.31.0.0/24` | Production demo server |
| Shared | `VRF_SHARED` / `10.20.0.0/24`, `10.39.7.0/24`, `10.39.8.0/24` | DNS, NTP, LDAP/AD |
| DMZ | `VRF_DMZ` / `10.40.0.0/23` | Public web and talent services |
| Edge | `172.20.0.0/24` | External demo network |
| Campus students | `192.168.30.0/24` | Student campus clients |
| Campus teachers | `192.168.40.0/24` | Teacher campus clients and monitoring demo |

## Allowed Flows

| Source | Destination | Protocol / port | Reason |
| --- | --- | --- | --- |
| Campus student | `10.10.1.0/24` | ICMP, SSH | Student access to student VM |
| Campus teacher | `10.10.2.0/24` | ICMP, SSH | Teacher access to teacher VM |
| Campus student/teacher | DNS `10.20.0.10` | TCP/UDP 53 | Shared DNS |
| Campus student/teacher | NTP `10.39.7.10` | UDP 123, ICMP for demo | Time service |
| Campus student/teacher | AD `10.39.8.10` | LDAP/AD ports, ICMP for demo | Identity service |
| Campus student/teacher | JupyterHub `10.30.0.10` | TCP 8000 | Research service access |
| Campus student/teacher | DMZ `10.40.0.0/23` | TCP 80/443, ICMP for demo | Web access |
| External demo client | DMZ `10.40.0.0/23` | TCP 80/443 | Public service exposure |

## Denied Flows

| Source | Destination | Reason |
| --- | --- | --- |
| Campus student | Teacher network `10.10.2.0/24` | Pedagogic isolation |
| External demo client | Student/teacher/shared/research internal networks | Internet must not reach internal services |
| DMZ services | Student/teacher/shared/research internal networks | DMZ compromise must not pivot inside |
| Anything not explicitly allowed by nftables | Any protected network | Default deny |

## Validation

The full validation suite checks:

```bash
make test
```

The HA failover test checks that allowed flows stay allowed and blocked flows stay blocked after firewall failover:

```bash
make test-firewall-ha
```

The external demo client is `internet-client01` at `172.20.0.10`. It can reach DMZ web services but cannot reach internal VRFs.

