# EVPN Multihoming Brick

## Target Design

The target design is to dual-home `server-ha-01` to a production leaf pair and use EVPN Ethernet Segment signaling for host redundancy.

- Server: `server-ha-01`
- Current service IP: `10.31.0.10/24`
- VLAN/VNI: `310 / 10310`
- VRF: `VRF_PROD`
- Target production pair after topology scale: `leaf07` and `leaf08`
- Stable Ethernet Segment:
  - ESI: `00:00:00:00:00:00:00:03:10:01`
  - ES-ID: `3101`
  - ES system MAC: `00:11:22:33:44:31`

Reference-project style FRR commands:

```frr
interface <server-facing-interface>
 evpn mh es-id 3101
 evpn mh es-sys-mac 00:11:22:33:44:31
```

Expected validation when supported:

```text
show evpn es
show bgp l2vpn evpn route type es
```

## Current Lab Limitation

The current lab uses `frrouting/frr:latest`, which reports FRR `8.4_git` at runtime. The EVPN multihoming show commands exist, but the configuration command is rejected on the current Linux interface model:

```text
% ESI cannot be associated with this interface type
```

Because of that, this brick does not force unsupported `evpn mh` lines into the generated FRR configs. Doing so would make the fabric brittle without providing real Ethernet Segment behavior.

## Working Approximation

The validated fallback is now a dual-leaf Linux bond model:

- `server-ha-01` has `bond0` in `active-backup` mode.
- `server-ha-01:eth1` connects to `leaf08`.
- `server-ha-01:eth2` connects to `leaf07`.
- `leaf07` and `leaf08` both carry VLAN/VNI `310 / 10310` in `VRF_PROD`.
- The server is reachable at `10.31.0.10`.
- Verification confirms traffic survives one member-link failure.

This keeps the lab operational while documenting exactly what has to change later: use an FRR/container/kernel combination that accepts EVPN multihoming on server-facing interfaces, then move `server-ha-01` from active-backup dual-leaf bonding to a true EVPN Ethernet Segment.
