#!/bin/sh
set -eu

ip addr replace 192.168.40.50/24 dev eth1
ip route replace default via 192.168.40.1 dev eth1
ip link set eth1 up
printf '%s\n' 'nameserver 10.20.0.10' 'search esi.dz' > /etc/resolv.conf

mkdir -p /www

cat > /usr/local/bin/refresh-dashboard.sh <<'DASHBOARD'
#!/bin/sh

ok=0
warn=0

probe() {
  label="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    printf '<tr><td>%s</td><td class="ok">UP</td></tr>\n' "$label"
    ok=$((ok + 1))
  else
    printf '<tr><td>%s</td><td class="bad">DOWN</td></tr>\n' "$label"
    warn=$((warn + 1))
  fi
}

tmp="/www/index.html.tmp"
{
  printf '%s\n' '<!doctype html>'
  printf '%s\n' '<html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
  printf '%s\n' '<title>ESI Datacenter Showcase Monitor</title>'
  printf '%s\n' '<style>body{font-family:Arial,sans-serif;margin:28px;color:#111827;background:#f8fafc}h1{margin-bottom:4px}.meta{color:#475569;margin-bottom:20px}table{border-collapse:collapse;background:white;min-width:520px;box-shadow:0 1px 4px #cbd5e1}td,th{border:1px solid #e2e8f0;padding:10px 14px;text-align:left}.ok{color:#047857;font-weight:700}.bad{color:#b91c1c;font-weight:700}.pill{display:inline-block;padding:4px 8px;border-radius:999px;background:#e0f2fe;color:#075985;font-weight:700}</style>'
  printf '%s\n' '</head><body>'
  printf '%s\n' '<h1>ESI Datacenter Showcase Monitor</h1>'
  printf '<div class="meta">Generated at %s from monitoring01. Scope: management reachability and service health.</div>\n' "$(date -Iseconds)"
  printf '%s\n' '<table><thead><tr><th>Check</th><th>Status</th></tr></thead><tbody>'
  probe "spine1 management" ping -c1 -W1 10.189.1.2
  probe "spine2 management" ping -c1 -W1 10.189.1.3
  probe "leaf08 management" ping -c1 -W1 10.189.1.17
  probe "firewall teacher VIP" ping -c1 -W1 192.168.40.1
  probe "DNS talent.esi.dz" sh -c "dig +short talent.esi.dz @10.20.0.10 | grep -q 10.40.1.10"
  probe "DNS jupyter.esi.dz" sh -c "dig +short jupyter.esi.dz @10.20.0.10 | grep -q 10.30.0.10"
  probe "JupyterHub" curl -fsS --max-time 5 http://10.30.0.10:8000/hub/login
  probe "DMZ www health" curl -fsS --max-time 5 http://10.40.0.10/health
  probe "DMZ talent health" curl -fsS --max-time 5 http://10.40.1.10/health
  probe "AD LDAP port" nc -z -w2 10.39.8.10 389
  probe "NTP reachability" ping -c1 -W1 10.39.7.10
  printf '%s\n' '</tbody></table>'
  printf '<p><span class="pill">%s OK</span> <span class="pill">%s warning</span></p>\n' "$ok" "$warn"
  printf '%s\n' '</body></html>'
} > "$tmp"
mv "$tmp" /www/index.html
DASHBOARD

chmod +x /usr/local/bin/refresh-dashboard.sh
/usr/local/bin/refresh-dashboard.sh || true
(
  while true; do
    /usr/local/bin/refresh-dashboard.sh >/dev/null 2>&1 || true
    sleep 30
  done
) &

httpd -p 0.0.0.0:8080 -h /www
