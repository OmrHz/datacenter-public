FROM alpine:latest
RUN apk add --no-cache \
    bash busybox-extras iproute2 iputils \
    openssh-client openssh \
    curl wget bind-tools \
    tcpdump nmap iperf3 \
    bridge-utils chrony openldap-clients
CMD ["/bin/bash"]
