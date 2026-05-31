# Lab Access Notes

This file collects practical access commands for the local Containerlab demo.

## JupyterHub Tunnel

After the lab is deployed, JupyterHub is reachable inside the lab at:

```text
http://10.30.0.10:8000/hub/login
```

If you want to access it from your browser through the management network, use
an SSH tunnel through `vm-etudiant`:

```bash
ssh-keygen -f "$HOME/.ssh/known_hosts" -R "10.189.1.10"
ssh -N -L 127.0.0.1:18000:10.30.0.10:8000 student@10.189.1.10
```

Open:

```text
http://127.0.0.1:18000/hub/login
```

## Campus SSH Tests

The lab generates a local SSH key at deploy time:

```text
config/lab_ssh_key
config/lab_ssh_key.pub
```

Campus client containers use the private key. Student and teacher VMs install
the generated public key into their `authorized_keys`.

Validation examples:

```bash
docker exec clab-datacenter-esi-campus-pc-etudiant \
  ssh -o StrictHostKeyChecking=no student@10.10.1.10 hostname

docker exec clab-datacenter-esi-campus-pc-enseignant \
  ssh -o StrictHostKeyChecking=no teacher@10.10.2.10 hostname
```
