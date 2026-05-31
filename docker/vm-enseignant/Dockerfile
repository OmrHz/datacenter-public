FROM ubuntu:22.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y \
    openssh-server sudo \
    nmap tcpdump tshark dnsutils traceroute \
    netcat-openbsd git python3 python3-pip vim \
    ansible tmux htop jq iperf3 \
    iputils-ping iproute2 curl wget chrony ldap-utils \
    && rm -rf /var/lib/apt/lists/*

RUN useradd -m -s /bin/bash teacher && \
    echo 'teacher:esi2024!' | chpasswd && \
    echo 'teacher ALL=(ALL) NOPASSWD:ALL' >> /etc/sudoers

RUN mkdir -p /run/sshd && \
    sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin no/' /etc/ssh/sshd_config && \
    sed -i 's/#PasswordAuthentication yes/PasswordAuthentication yes/' /etc/ssh/sshd_config

EXPOSE 22
CMD ["/usr/sbin/sshd", "-D"]
