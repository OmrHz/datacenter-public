FROM ubuntu:22.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y \
    bind9 bind9utils dnsutils chrony \
    && rm -rf /var/lib/apt/lists/*

COPY named.conf /etc/bind/named.conf
COPY db.esi.dz /etc/bind/db.esi.dz

RUN chown bind:bind /etc/bind/named.conf /etc/bind/db.esi.dz

EXPOSE 53/udp 53/tcp
CMD ["named", "-g", "-u", "bind", "-c", "/etc/bind/named.conf"]
