# Ansible Automation

This directory renders the current 8-leaf FRR ContainerLab paired service layout.

Rendered outputs:

- per-node FRR configs under `config/<node>/frr.conf`
- per-node FRR daemon files under `config/<node>/daemons`
- per-node startup scripts under `config/<node>/startup.sh`
- firewall HA configs under `config/firewall01/`, `config/firewall02/`, and `config/firewall-common/`
- DNS `docker/vm-dns/named.conf`
- DNS zone `docker/vm-dns/db.esi.dz`
- showcase startup scripts for `internet-client01` and `monitoring01`

Run:

```bash
make render
```

The first implementation intentionally preserves the working topology behavior.
The templates are now the baseline source for later refactors where FRR, VRF,
DNS, and firewall policy can become more data-driven.

Common source-of-truth edits:

- Add or change DNS records in `group_vars/fabric.yml` under `dns_zone.records`.
- Change BGP/BFD/ECMP values under `fabric.bgp`.
- Change firewall demo policy under `firewall_policy`.
- Change QoS demo classes under `qos`.

After editing variables, run:

```bash
make render
make deploy
make test
```
