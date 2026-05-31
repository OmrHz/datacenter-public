# QoS Policy

The presentation defines three traffic classes. The lab implements a visible, low-risk QoS demonstration using Linux `tc` priority queues on selected leaf uplinks.

## Classes

| Class | Priority | Traffic examples | Lab marking |
| --- | --- | --- | --- |
| Critical | High | BGP, EVPN, BFD, DNS, AD/LDAP | documented as `cs6` |
| Important | Medium | JupyterHub, K3s NodePort, HTTP/HTTPS, pedagogic access | documented as `af31` |
| Best effort | Low | bulk transfers, downloads, backups | default |

## Lab Implementation

The current lab applies a `prio` qdisc to the uplinks of the demo leafs listed in `ansible/group_vars/fabric.yml`:

- `leaf05`: research / K3s / JupyterHub
- `leaf07`: production / shared services

This does not claim production-grade QoS behavior inside Docker. It gives a safe, visible proof point for the design:

```bash
sed -n '/^qos:/,/^evpn_multihoming:/p' ansible/group_vars/fabric.yml
docker exec clab-datacenter-esi-leaf05 tc qdisc show dev eth1
docker exec clab-datacenter-esi-leaf05 tc class show dev eth1
docker exec clab-datacenter-esi-leaf05 tc -s qdisc show dev eth1
```

Expected result:

```text
qdisc prio ...
class prio 1:1 parent 1:
class prio 1:2 parent 1:
class prio 1:3 parent 1:
```

`fabric.yml` shows the intended traffic examples for each class. `tc class show` proves that the three priority bands exist on the demo uplink. `tc filter show dev eth1` is currently empty because DSCP/port classification is documented as future work.

## Why This Scope

Containerlab containers do not reproduce ASIC queueing behavior from real datacenter switches. A configuration-level QoS demo is therefore more defensible than pretending to guarantee precise latency under host-level Docker scheduling.
