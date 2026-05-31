FROM ubuntu:22.04
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && \
    echo "slapd slapd/root_password password esi2024!" | debconf-set-selections && \
    echo "slapd slapd/root_password_again password esi2024!" | debconf-set-selections && \
    echo "slapd slapd/domain string esi.dz" | debconf-set-selections && \
    echo "slapd slapd/organization string ESI" | debconf-set-selections && \
    echo "slapd slapd/backend select MDB" | debconf-set-selections && \
    echo "slapd slapd/purge_database boolean true" | debconf-set-selections && \
    echo "slapd slapd/move_old_database boolean true" | debconf-set-selections && \
    apt-get install -y slapd ldap-utils iproute2 chrony && \
    rm -rf /var/lib/apt/lists/*

COPY esi-users.ldif /etc/ldap/esi-users.ldif
COPY start.sh /start.sh
RUN chmod +x /start.sh

EXPOSE 389
CMD ["/start.sh"]
