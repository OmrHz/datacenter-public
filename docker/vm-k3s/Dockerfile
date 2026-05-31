FROM ubuntu:22.04
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y \
    python3 python3-pip nodejs npm \
    curl wget git vim \
    ca-certificates iptables conntrack kmod mount socat procps \
    iputils-ping iproute2 chrony \
    && rm -rf /var/lib/apt/lists/*

RUN curl -sfL https://get.k3s.io -o /tmp/install-k3s.sh \
    && INSTALL_K3S_SKIP_START=true INSTALL_K3S_SKIP_ENABLE=true sh /tmp/install-k3s.sh \
    && rm -f /tmp/install-k3s.sh

RUN npm install -g n \
    && n 18 \
    && hash -r \
    && /usr/local/bin/npm install -g configurable-http-proxy

RUN pip3 install --no-cache-dir \
    jupyterhub \
    jupyterlab \
    notebook \
    oauthenticator

RUN useradd -m -s /bin/bash student && \
    echo 'student:esi2024!' | chpasswd && \
    useradd -m -s /bin/bash teacher && \
    echo 'teacher:esi2024!' | chpasswd

RUN mkdir -p /srv/jupyterhub
COPY jupyterhub_config.py /srv/jupyterhub/jupyterhub_config.py
COPY smoke-workload.yaml /srv/k3s-manifests/smoke-workload.yaml

EXPOSE 8000 6443 30080
CMD ["jupyterhub", "-f", "/srv/jupyterhub/jupyterhub_config.py"]
