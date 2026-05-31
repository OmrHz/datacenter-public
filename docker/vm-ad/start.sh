#!/bin/bash
set -euo pipefail

LDAP_ADMIN_PASSWORD="${LDAP_ADMIN_PASSWORD:-esi2024!}"

slapd -h "ldap:/// ldapi:///" -u openldap -g openldap -d 0 &
pid="$!"

for _ in $(seq 1 30); do
    if ldapsearch -x -H ldap://127.0.0.1 -b dc=esi,dc=dz -s base dn >/dev/null 2>&1; then
        break
    fi
    sleep 1
done

root_pw_hash="$(slappasswd -s "$LDAP_ADMIN_PASSWORD")"
cat >/tmp/rootpw.ldif <<EOF
dn: olcDatabase={1}mdb,cn=config
changetype: modify
replace: olcRootPW
olcRootPW: $root_pw_hash
EOF
ldapmodify -Q -Y EXTERNAL -H ldapi:/// -f /tmp/rootpw.ldif >/tmp/ldap-rootpw.log 2>&1 || {
    cat /tmp/ldap-rootpw.log >&2
    exit 1
}

if ! ldapsearch -x -H ldap://127.0.0.1 -b dc=esi,dc=dz uid=student 2>/dev/null | grep -q "uid: student"; then
    ldapadd -x -H ldap://127.0.0.1 -D "cn=admin,dc=esi,dc=dz" -w "$LDAP_ADMIN_PASSWORD" -f /etc/ldap/esi-users.ldif >/tmp/ldap-seed.log 2>&1 || {
        cat /tmp/ldap-seed.log >&2
        exit 1
    }
fi

wait "$pid"
