# Public Release Checklist

Use this checklist before pushing the project to a public GitHub repository.

## Required

- [ ] Confirm no private keys are tracked:

  ```bash
  git ls-files | grep -Ei '(^|/)(.*key|.*pem|authorized_keys)$'
  ```

- [ ] Confirm generated Containerlab files are not tracked:

  ```bash
  git status --ignored --short clab-datacenter-esi
  ```

- [ ] Run the full lab validation:

  ```bash
  make render
  make build
  make deploy
  make test
  ```

- [ ] Run resilience validation:

  ```bash
  make test-resilience
  make test-qos
  ```

- [ ] Choose a repository license and add `LICENSE`.
- [ ] Replace student/team-only notes with documentation under `docs/`.
- [ ] Review the README screenshots/graph before adding images.

## Optional Polish

- [ ] Add a topology screenshot under `docs/assets/`.
- [ ] Add a short demo GIF or terminal recording.
- [ ] Add GitHub topics: `containerlab`, `frr`, `evpn`, `vxlan`,
  `datacenter`, `bgp`, `network-automation`.
- [ ] Add a GitHub Actions workflow for shell linting and YAML checks.
- [ ] Add a short architecture diagram generated from the Containerlab graph.

## Notes

Public credentials in this repository are demo-only passwords for isolated lab
containers. They are not production credentials. Do not reuse them outside the
lab.
