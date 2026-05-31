# Resilience Tests

These scripts are showcase-safe failure simulations. Each script restores the
lab state before exiting.

- `firewall-ha.sh`: pauses the active firewall and verifies VRRP failover.
- `spine-uplink-failover.sh`: disables one leaf-to-spine uplink and verifies fabric/service reachability.
- `bond-member-failover.sh`: disables one `server-ha-01` bond member and verifies service reachability.
- `leaf-service-pair-check.sh`: verifies dual-leaf service placement and rejects direct leaf-to-leaf links.
- `simulate_link_down.sh`: generic manual helper for ad-hoc testing.

Run all presentation resilience checks:

```bash
make test-resilience
```
