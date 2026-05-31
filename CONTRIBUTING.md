# Contributing

This repository is a reproducible networking lab. Keep changes easy to review
and validate.

## Development Flow

1. Render generated configuration:

   ```bash
   make render
   ```

2. Deploy and validate:

   ```bash
   make deploy
   make test
   ```

3. For topology, firewall, HA, or bonding changes, also run:

   ```bash
   make test-resilience
   make test-qos
   ```

## Rules

- Do not commit generated Containerlab state under `clab-*`.
- Do not commit private keys, TLS material, packet captures, or logs.
- Keep lab-only demo credentials documented as demo credentials.
- Prefer updating Ansible templates and then running `make render`.
- Keep validation output at `0 FAIL / 0 SKIP` before opening a pull request.
