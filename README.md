# ESI Datacenter Containerlab

FRRouting + Containerlab implementation of a modern ESI datacenter fabric.

The lab demonstrates a spine-leaf EVPN/VXLAN design with eBGP underlay, BFD,
ECMP, VRF segmentation, HA firewall behavior, shared services, DMZ services,
JupyterHub/K3s, lightweight monitoring, QoS queue modeling, and resilience
tests.

## Topology

Current lab layout:

| Role | Nodes |
| --- | --- |
| Spines | `spine1`, `spine2` |
| Pedagogy leaf pair | `leaf01`, `leaf02` |
| DMZ / border leaf pair | `leaf03`, `leaf04` |
| Research leaf pair | `leaf05`, `leaf06` |
| Shared / production leaf pair | `leaf07`, `leaf08` |
| HA firewall | `firewall01`, `firewall02` |
| Edge router | `edge-router01` |
| Campus clients | `campus-pc-etudiant`, `campus-pc-enseignant` |
| Services | DNS, LDAP/AD, NTP, JupyterHub/K3s, DMZ web, talent web |

The service zones are attached to leaf pairs to model a realistic datacenter
access design. There are no direct leaf-to-leaf links; inter-zone transport goes
through the routed spine-leaf fabric and the firewall policy where required.

## Features

- eBGP underlay with one AS per leaf and a shared spine AS.
- BFD on fabric BGP peers for fast failure detection.
- ECMP over both spines.
- EVPN/VXLAN overlay with L2/L3 VNIs.
- VRF segmentation for students, teachers, research, production, DMZ, shared
  services, and transit.
- HA firewall pair with `keepalived` VIPs and `nftables` policy.
- DNS, LDAP/AD, NTP, JupyterHub, K3s control-plane visibility, and HTTP DMZ
  services.
- Linux active-backup bonding for a dual-attached production server.
- Ansible render scaffold for generated FRR, startup, DNS, and firewall config.
- Verification and resilience tests.

## Repository Layout

```text
.
├── ansible/                 # Render logic and templates
├── config/                  # Rendered node configs and startup scripts
├── docker/                  # Service/container images
├── docs/                    # Architecture and demo documentation
├── tests/                   # Validation and resilience tests
├── lab.clab.yml             # Containerlab topology
├── lab.clab.yml.annotations.json
├── Makefile
└── README.md
```

## Requirements

- Linux host with Docker.
- Containerlab.
- GNU Make.
- Ansible.
- Sudo access for `containerlab deploy`.

## Quick Start

Build images, render config, deploy the lab, and run validation:

```bash
make render
make build
make deploy
make test
```

Expected validation baseline:

```text
81 PASS / 0 FAIL / 0 SKIP
```

Run resilience checks:

```bash
make test-resilience
```

Run QoS configuration check:

```bash
make test-qos
```

Destroy the lab:

```bash
make destroy
```

## Local Lab Credentials

The lab uses a local SSH key for campus-to-VM SSH tests. The private key is not
stored in Git. `make deploy` automatically creates:

```text
config/lab_ssh_key
config/lab_ssh_key.pub
```

These files are ignored by Git and are safe to regenerate.

## Useful Commands

Underlay:

```bash
docker exec clab-datacenter-esi-spine1 vtysh -c "show bgp summary"
docker exec clab-datacenter-esi-leaf01 vtysh -c "show bfd peers"
```

Overlay:

```bash
docker exec clab-datacenter-esi-leaf01 vtysh -c "show bgp l2vpn evpn summary"
docker exec clab-datacenter-esi-leaf03 vtysh -c "show evpn vni"
```

Services:

```bash
docker exec clab-datacenter-esi-vm-etudiant dig +short jupyter.esi.dz @10.20.0.10
docker exec clab-datacenter-esi-campus-pc-etudiant curl -s http://www.esi.dz/health
docker exec clab-datacenter-esi-vm-etudiant chronyc sources -v
```

## Measured Lab Results

Measured on the Containerlab prototype:

| Metric | Result |
| --- | --- |
| Full validation | `81 PASS / 0 FAIL / 0 SKIP` |
| Average service latency | about `171 us` |
| Intra-DMZ iperf3 throughput | `3.59 Gbit/s` |
| BFD link failure detection | about `940 ms` |
| Firewall VIP failover | about `3.253 s` |
| Server bond failover | about `102 ms` |
| Ansible render time | about `28.5 s` |
| Containerlab deploy time | about `25.9 s` |
| Full validation runtime | about `60.6 s` |

These measurements are for the local Containerlab environment. They validate
behavior and control-plane design, not physical switch ASIC performance.

## Documentation

- [Showcase runbook](docs/showcase-runbook.md)
- [Security policy matrix](docs/security-policy-matrix.md)
- [QoS policy](docs/qos-policy.md)
- [EVPN multihoming notes](docs/evpn-multihoming.md)
- [Lab access notes](docs/lab-access.md)
- [Public release checklist](docs/public-release-checklist.md)

## Known Limitations

- The lab uses Linux containers and FRRouting, not physical Arista/FortiGate
  appliances.
- EVPN multihoming is documented as a limitation of the current FRR/container
  setup; active-backup bonding is used as the validated lab approximation.
- K3s control-plane visibility is present, but nested Kubernetes workload
  behavior depends on Docker/Containerlab cgroup support.
- QoS is modeled with Linux `tc` queue configuration, not ASIC-level scheduling.

## License

No license has been selected yet. Before publishing as an open-source repository,
choose a license such as MIT, Apache-2.0, or GPL-3.0.
