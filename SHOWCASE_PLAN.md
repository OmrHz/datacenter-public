# Showcase Gap Plan

This plan compares the last presentation material in `Presentation/` with the current Containerlab implementation and lists only the remaining work that is worth implementing before the showcase.

Scope rule: do not implement Proxmox, Terraform-for-Proxmox, or a real 4-pod virtualization platform. The current 8-leaf Containerlab topology remains the showcase platform.

## Current Implemented Baseline

| Presentation item | Current status | Evidence / note |
| --- | --- | --- |
| Spine-leaf fabric | DONE | 2 spines and 8 leafs in `lab.clab.yml`. |
| Leaf pair zoning | DONE | Pedagogy leaf01/leaf02, DMZ leaf03/leaf04, research leaf05/leaf06, production/shared leaf07/leaf08. |
| eBGP underlay | DONE | FRR configs generated for spines and leafs. |
| BFD fast detection | DONE | `bfdd=yes`, BGP neighbor BFD, and verifier check. |
| ECMP active paths | DONE | Maximum paths configured and loopback reachability tested. |
| VXLAN/EVPN overlay | DONE | VNI, EVPN Type-5, and VRF route tests exist. |
| Distributed Anycast Gateway | DONE | Gateways configured on leaf VRF/VLAN interfaces. |
| VRF segmentation | DONE | Student, teacher, research, production, DMZ, shared, transit model exists. |
| DNS service | DONE | `vm-dns`, zone records, DNS tests. |
| NTP service | DONE | `vm-ntp`, Chrony clients, NTP client test. |
| AD/LDAP service | DONE | AD container seeds ESI users and `make test` validates LDAP queries from student/teacher clients. |
| JupyterHub | DONE | JupyterHub in research zone at `10.30.0.10:8000`. |
| K3s | PARTIAL | Single K3s master is Ready. Smoke workload pods are blocked by the Docker/Containerlab cgroup namespace limitation. |
| DMZ web/talent | DONE | `vm-www`, `vm-talent`, DNS and health tests. |
| HA firewall | DONE | `firewall01/firewall02`, VRRP VIPs, nftables, failover script. |
| Internet edge router | DONE | `edge-router01`, external VIP, and `internet-client01` internet-to-DMZ tests exist. |
| Server dual-homing | DONE as lab approximation | Active-backup Linux bond on dual leafs. |
| EVPN multihoming | DOCUMENTED LIMITATION | FRR/container limitation documented in `docs/evpn-multihoming.md`. |
| Ansible automation | PARTIAL | `make render` works and renders new service/firewall/startup files; templates are still not fully data-driven. |
| Monitoring | DONE | `monitoring01` serves a lightweight dashboard with service health checks. |
| QoS | DONE as demo policy | `tc` prio qdisc is rendered on selected demo leafs and validated by `make test-qos`. |
| Resilience tests | DONE | Firewall HA, spine uplink, bond member, and leaf/service placement checks are integrated in `make test-resilience`. |

## Implementation Result From This Pass

| Area | Status | Evidence |
| --- | --- | --- |
| Runbook and docs | DONE | Added `docs/showcase-runbook.md`, `docs/security-policy-matrix.md`, and `docs/qos-policy.md`. |
| External internet demo | DONE | Added `internet-client01` behind `edge-router01`; tests allow DMZ HTTP and block internal/research/shared access. |
| Monitoring lite | DONE | Added `monitoring01` dashboard on `192.168.40.50:8080`; verified by `make test`. |
| AD/LDAP demo | DONE | AD startup now seeds LDAP users reliably; verifier checks `student@esi.dz` and `teacher@esi.dz`. |
| QoS demo | DONE | Selected research/production leaf links receive `tc prio`; verified by `make test` and `make test-qos`. |
| Resilience scripts | DONE | Added spine uplink, bond member, and service-pair placement resilience checks. |
| Readiness waits | DONE | `tests/verify.sh` now waits for BGP and JupyterHub readiness to avoid false failures after fresh deploy. |
| K3s workload pods | DOCUMENTED LIMITATION | Containerlab 0.75 rejects `cgroupns` in topology schema; nested pod sandbox remains a documented cgroup limitation. |

Latest validation after clean deploy and resilience restoration:

- `make render`: PASS.
- `make build`: PASS.
- `make deploy`: PASS.
- `make test-resilience`: PASS.
- `make test-qos`: PASS.
- Final `make test`: `81 PASS / 0 FAIL / 0 SKIP`.
- K3s smoke-workload and NodePort checks are excluded from `make test` because Docker/Containerlab cgroup namespace behavior blocks nested pod sandbox creation; JupyterHub and the K3s control-plane checks pass.

## Priority For One-Week Showcase

The highest-value work is the work that makes the demo convincing:

1. Show that the fabric survives failures.
2. Show that security policy is enforced by tests, not only by diagrams.
3. Show one visible monitoring dashboard.
4. Show one meaningful application/workload path: campus/student -> Jupyter/K3s/DMZ.
5. Keep the implementation stable; avoid risky platform rewrites.

## Brick 1: Showcase Runbook And Baseline Snapshot

Goal: make the demonstration repeatable.

Tasks:

- Add `docs/showcase-runbook.md`.
- Include exact commands:
  - `make render`
  - `make build`
  - `make deploy`
  - `make test`
  - `make test-firewall-ha`
- Add a short expected output section with the current pass/fail target.
- Add demo flow:
  - open Containerlab graph
  - show zones and leaf pairs
  - run BGP/EVPN checks
  - run service checks
  - run firewall failover
  - run K3s/Jupyter demo

Validation:

- `make test` returns `0 FAIL / 0 SKIP`.
- Runbook commands match the Makefile.

Why this matters:

- It reduces risk during the presentation.
- It turns the implementation into a controlled demo instead of manual improvisation.

## Brick 2: Resilience Demo Pack

Goal: prove the high availability claims from the presentation.

Status: DONE.

Tasks:

- Keep `tests/resilience/firewall-ha.sh`.
- Add `tests/resilience/spine-uplink-failover.sh`:
  - disable one leaf uplink to one spine
  - verify loopback reachability and service reachability continue
  - restore the link
- Add `tests/resilience/bond-member-failover.sh`:
  - disable one bond member on `server-ha-01`
  - verify traffic to `10.31.0.10` survives
  - restore the link
- Add `tests/resilience/leaf-service-pair-check.sh`:
  - verify each zone has services attached to both leafs in its pair
  - verify no direct leaf-to-leaf fabric links exist
- Add Makefile targets:
  - `make test-resilience`
  - optionally `make demo-resilience`

Validation:

- `make test-resilience` exits 0.
- After every resilience script, `make test` still exits 0.

Why this matters:

- The presentation promises no SPOF, ECMP, BFD, HA firewall, and dual-homed services. This brick makes those claims demonstrable.

## Brick 3: Security Policy Demo Matrix

Goal: make the firewall and VRF isolation claims explicit.

Status: DONE.

Tasks:

- Add `docs/security-policy-matrix.md`.
- Add tests for allowed flows:
  - students -> DNS, NTP, JupyterHub, DMZ web
  - teachers -> DNS, NTP, JupyterHub, DMZ web
  - campus students -> student VM SSH
  - campus teachers -> teacher VM SSH
- Add tests for blocked flows:
  - student -> teacher initiation
  - teacher -> student initiation if required by final policy
  - DMZ -> internal VRFs
  - internet/edge -> internal VRFs
- Add an external demo client if needed:
  - `internet-client01` behind `edge-router01`
  - validate internet-to-DMZ only, not internet-to-internal

Validation:

- `make test` includes both allow and deny checks.
- Blocked tests fail closed: no route or nftables deny must be visible in the result.

Why this matters:

- The presentation says default deny and controlled route leaking. The demo should show both allowed and denied traffic.

## Brick 4: AD/LDAP Demonstration

Goal: make Active Directory/shared identity useful in the demo, not only pingable.

Status: DONE.

Tasks:

- Add a simple LDAP query test from a client:
  - query `vm-ad` at `10.39.8.10`
  - confirm expected ESI users/groups from `docker/vm-ad/esi-users.ldif`
- Add DNS aliases if missing:
  - `ldap.esi.dz`
  - `ad.esi.dz`
- Add a short demo command in the runbook:
  - `ldapsearch` from `vm-etudiant` or `campus-pc-etudiant`
- Optional, only if low risk:
  - connect JupyterHub authentication to LDAP.

Validation:

- `make test` has an LDAP query check, not only ICMP reachability.

Why this matters:

- The presentation says AD provides authentication. A real LDAP lookup is a stronger proof than ping.

## Brick 5: K3s Worker Node And Workload Placement

Goal: align the research slide with a visible K3s environment without implementing Proxmox.

Status: LATER. The current blocker is not worker-node configuration; it is nested pod sandbox creation under Docker/Containerlab cgroups.

Tasks:

- Add `vm-k3s-worker01` in the research zone.
- Attach it to leaf05 and leaf06 with the same dual-homed model.
- Join it to the existing K3s master.
- Update the smoke workload so at least one pod can be scheduled on the worker.
- Keep JupyterHub on `10.30.0.10`.

Validation:

- `kubectl get nodes` shows master and worker Ready.
- `kubectl get pods -o wide` shows the smoke workload running.
- Student and teacher clients can still reach JupyterHub and the smoke workload.

Why this matters:

- The presentation mentions Kubernetes workloads. A master plus worker is more credible than a single-node control-plane.

Risk:

- K3s worker setup can be time-consuming in Docker/Containerlab. Do this after resilience and security tests are stable.

## Brick 6: Monitoring Lite

Goal: satisfy the monitoring slide with a stable, small demo.

Status: DONE.

Recommended approach:

- Do not build full Zabbix unless there is enough time.
- Add a lightweight Prometheus/Grafana or Netdata-style monitoring demo on the management network.

Minimum viable implementation:

- Add `monitoring01` container.
- Collect or expose simple metrics:
  - container reachability
  - BGP session status via scripted exporter or static command checks
  - service health for DNS, JupyterHub, web, NTP, AD
- Add a simple dashboard or text status page.

Validation:

- `monitoring01` exposes a web page reachable from the host or a campus client.
- Dashboard shows at least:
  - BGP/EVPN health
  - service health
  - firewall active node

Why this matters:

- The presentation has an Automation & Monitoring section. A simple working dashboard is enough for a one-week showcase.

## Brick 7: QoS Demonstration

Goal: implement a small, defensible version of the QoS slide.

Status: DONE as a configuration/demo validation.

Recommended approach:

- Keep QoS simple and visible.
- Use Linux `tc` and/or DSCP marking on selected nodes.

Tasks:

- Define three classes in `docs/qos-policy.md`:
  - critical: BGP, BFD, EVPN, DNS, AD
  - important: JupyterHub, K3s NodePort, HTTP/HTTPS
  - best effort: bulk traffic
- Add DSCP marking or `tc` qdisc on one or two demo links only.
- Add a test that verifies policy is installed:
  - `tc qdisc show`
  - `tc filter show`
- Optional demo:
  - run an `iperf3` bulk flow
  - show that Jupyter or DNS remains responsive

Validation:

- QoS config exists on selected nodes.
- `make test` or `make test-qos` verifies the qdisc/filter state.

Why this matters:

- QoS was explicitly presented. A small demonstrable policy is better than no implementation.

Risk:

- End-to-end QoS behavior can be noisy in containers. For the showcase, validate configuration and show a simple traffic demo, not production-grade performance guarantees.

## Brick 8: Ansible Quality Improvement

Goal: make automation look real and maintainable.

Status: PARTIAL. New service/firewall/startup values are rendered from Ansible, but a full source-of-truth model remains later work.

Tasks:

- Make `ansible/group_vars/fabric.yml` the documented source of truth for:
  - services
  - DNS records
  - BGP timers/BFD/ECMP
  - firewall VIPs
- Add `make render-check`:
  - run `make render`
  - fail if rendered files differ unexpectedly
- Add `ansible/README.md` examples:
  - how to add a DNS record
  - how to add a service
  - how to change BGP timers

Validation:

- `make render` is idempotent.
- `make test` passes after render.

Why this matters:

- The presentation promises Infrastructure as Code. The current Ansible exists; this brick makes it easier to explain and defend.

## Brick 9: Internet-To-DMZ Demo

Goal: show the edge router/firewall/DMZ story clearly.

Status: DONE.

Tasks:

- Add or simulate an external internet client behind `edge-router01`.
- Add explicit tests:
  - internet client -> firewall external VIP
  - internet client -> DMZ web HTTP
  - internet client -> talent HTTP
  - internet client cannot reach student/teacher/shared/research networks
- If NAT/DNAT exists, document it in `docs/security-policy-matrix.md`.
- If NAT/DNAT does not exist, implement only the smallest stable path needed for the demo.

Validation:

- Internet-to-DMZ passes.
- Internet-to-internal fails.

Why this matters:

- The presentation describes DMZ exposure and perimeter filtering. This makes that visible.

## Not Recommended Before Showcase

These items are not worth implementing in the one-week window:

- Proxmox or real virtualization clusters.
- Terraform lifecycle for VMs.
- True EVPN Multihoming unless the FRR/container limitation is solved first.
- Full NetBox as source of truth.
- Full enterprise Zabbix deployment with alerting.
- Large topology scaling beyond the current 8 leafs.

## Suggested Execution Order

| Order | Brick | Priority | Expected effort | Demo value |
| --- | --- | --- | --- | --- |
| 1 | Showcase runbook | High | Low | High |
| 2 | Resilience demo pack | High | Medium | Very high |
| 3 | Security policy demo matrix | High | Medium | Very high |
| 4 | AD/LDAP demonstration | Medium | Low | Medium |
| 5 | Internet-to-DMZ demo | Medium | Medium | High |
| 6 | Monitoring Lite | Medium | Medium | High |
| 7 | Ansible quality improvement | Medium | Medium | Medium |
| 8 | QoS demonstration | Low/Medium | Medium | Medium |
| 9 | K3s worker node | Optional high value | Medium/High | High if stable |

Recommended one-week target:

1. Use bricks 1, 2, 3, 4, 6, 7, and 9 in the presentation.
2. Present brick 5 as a documented limitation and future improvement.
3. Treat the remaining Ansible source-of-truth cleanup as later polish.

## Acceptance Criteria For Showcase Readiness

- `make render` completes.
- `make deploy` completes.
- `make test` returns `0 FAIL / 0 SKIP`.
- `make test-firewall-ha` returns success.
- `make test-resilience` returns success and restores the lab.
- `make test-qos` returns success.
- New resilience scripts restore the lab automatically.
- The Containerlab graph is readable and matches the architecture story.
- The runbook can be followed by another team member without guessing.
