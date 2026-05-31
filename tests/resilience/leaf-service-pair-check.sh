#!/bin/sh
set -eu

TOPO="${TOPO:-lab.clab.yml}"

require_link() {
  left="$1"
  right="$2"
  if grep -Fq "endpoints: [ \"$left\", \"$right\" ]" "$TOPO" || grep -Fq "endpoints: [ \"$right\", \"$left\" ]" "$TOPO"; then
    echo "[PASS] $left <-> $right"
  else
    echo "[FAIL] missing link: $left <-> $right"
    exit 1
  fi
}

if grep -Eq 'endpoints: \[ "leaf[0-9]+:eth[0-9]+", "leaf[0-9]+:eth[0-9]+" \]' "$TOPO"; then
  echo "[FAIL] direct leaf-to-leaf link found in $TOPO"
  exit 1
fi
echo "[PASS] no direct leaf-to-leaf fabric links"

require_link "leaf01:eth3" "vm-etudiant:eth1"
require_link "leaf02:eth4" "vm-etudiant:eth2"
require_link "leaf02:eth3" "vm-enseignant:eth1"
require_link "leaf01:eth4" "vm-enseignant:eth2"

require_link "leaf05:eth3" "vm-k3s-master:eth1"
require_link "leaf06:eth3" "vm-k3s-master:eth2"

require_link "leaf07:eth3" "vm-dns:eth1"
require_link "leaf08:eth6" "vm-dns:eth2"
require_link "leaf07:eth4" "vm-ntp:eth1"
require_link "leaf08:eth7" "vm-ntp:eth2"
require_link "leaf08:eth3" "vm-ad:eth1"
require_link "leaf07:eth5" "vm-ad:eth2"
require_link "leaf08:eth4" "server-ha-01:eth1"
require_link "leaf07:eth6" "server-ha-01:eth2"

require_link "leaf04:eth3" "vm-www:eth1"
require_link "leaf03:eth3" "vm-www:eth2"
require_link "leaf04:eth4" "vm-talent:eth1"
require_link "leaf03:eth4" "vm-talent:eth2"

echo "[PASS] all service zones are attached to their leaf pairs"

