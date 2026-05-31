# ESI Datacenter Showcase Runbook

This runbook is the operator script for the final showcase. It assumes the current 8-leaf Containerlab implementation, not Proxmox.

## Preflight

Run from the repository root:

```bash
make render
make build
make deploy
make test
```

Expected baseline:

```text
81 PASS / 0 FAIL / 0 SKIP
```

K3s control-plane visibility remains in the demo. The smoke workload and NodePort path are excluded from `make test` because Docker/Containerlab cgroup namespace behavior blocks nested pod sandbox creation in this lab.

If the lab is already deployed and no Dockerfile changed, use:

```bash
make render
make deploy
make test
```

## Demo Flow

1. Open the Containerlab VS Code graph.
2. Show the physical design:
   - `spine1`, `spine2`
   - leaf pairs: `leaf01/leaf02`, `leaf03/leaf04`, `leaf05/leaf06`, `leaf07/leaf08`
   - HA firewall pair: `firewall01`, `firewall02`
   - edge router: `edge-router01`
3. Run the full verifier:

```bash
make test
```

4. Show underlay and overlay health:

```bash
docker exec clab-datacenter-esi-spine1 vtysh -c "show bgp summary"
docker exec clab-datacenter-esi-leaf01 vtysh -c "show bgp l2vpn evpn summary"
docker exec clab-datacenter-esi-leaf01 vtysh -c "show bfd peers"
```

5. Show services:

```bash
docker exec clab-datacenter-esi-vm-etudiant dig +short jupyter.esi.dz @10.20.0.10
docker exec clab-datacenter-esi-vm-etudiant curl -sL http://10.30.0.10:8000/hub/login | head
docker exec clab-datacenter-esi-vm-etudiant ldapsearch -x -H ldap://10.39.8.10 -b dc=esi,dc=dz uid=student cn mail
docker exec clab-datacenter-esi-vm-etudiant chronyc sources -v
```

6. Show K3s:

```bash
docker exec clab-datacenter-esi-vm-k3s-master k3s kubectl get nodes -o wide
docker exec clab-datacenter-esi-vm-k3s-master k3s kubectl get pods -A -o wide
docker exec clab-datacenter-esi-vm-k3s-master k3s kubectl get events -A --sort-by=.lastTimestamp | tail
```

7. Show firewall HA:

```bash
make test-firewall-ha
```

8. Show the full resilience pack:

```bash
make test-resilience
```

9. Show the monitoring-lite page:

```bash
docker exec clab-datacenter-esi-monitoring01 wget -q -O - http://127.0.0.1:8080 | head
```

From the host, the dashboard is also available on the Containerlab management IP of `monitoring01`:

```text
http://10.189.1.33:8080
```

## Key Story Points

- eBGP, ECMP, and BFD provide the resilient underlay.
- VXLAN/EVPN provides the overlay and route leaking.
- VRFs provide segmentation.
- nftables on the HA firewall enforces service-level access control.
- DNS, NTP, AD/LDAP, DMZ web, JupyterHub, and K3s are demonstrable services.
- Linux active-backup bonding is the validated lab approximation for server dual-homing.
- True EVPN multihoming is documented as a current FRR/container limitation.

## Recovery

If a demo script is interrupted, run:

```bash
make deploy
make test
```

The deploy target recreates the lab and resets interface state.
