LAB  = datacenter-esi
TOPO = lab.clab.yml
LAB_SSH_KEY = config/lab_ssh_key

.PHONY: init-secrets build deploy destroy test test-firewall-ha test-resilience test-qos save render render-check validate

init-secrets:
	@if [ ! -f "$(LAB_SSH_KEY)" ]; then \
	  echo "Generating local lab SSH key: $(LAB_SSH_KEY)"; \
	  ssh-keygen -t rsa -b 2048 -N "" -f "$(LAB_SSH_KEY)" -C "esi-datacenter-lab" >/dev/null; \
	fi
	@chmod 600 "$(LAB_SSH_KEY)"
	@chmod 644 "$(LAB_SSH_KEY).pub"

build:
	docker build -t esi-vm-etudiant:latest  docker/vm-etudiant/
	docker build -t esi-vm-enseignant:latest docker/vm-enseignant/
	docker build -t esi-vm-dns:latest        docker/vm-dns/
	docker build -t esi-vm-ntp:latest        docker/vm-ntp/
	docker build -t esi-vm-ad:latest         docker/vm-ad/
	docker build -t esi-network-tools:latest docker/network-tools/
	docker build -t esi-vm-www:latest        docker/vm-www/
	docker build -t esi-vm-talent:latest     docker/vm-talent/
	docker build -t esi-vm-k3s:latest        docker/vm-k3s/
	docker build -t esi-fortigate:latest     docker/fortigate/

render:
	cd ansible && ansible-playbook render.yml

render-check:
	cd ansible && ansible-playbook --check render.yml

deploy: init-secrets
	sudo containerlab deploy --reconfigure -t $(TOPO)
	@echo "Attente convergence BGP (10s)..."
	@sleep 10
destroy:
	sudo containerlab destroy -t $(TOPO) --cleanup

test:
	@bash tests/verify.sh

test-firewall-ha:
	@sh tests/resilience/firewall-ha.sh

test-resilience:
	@sh tests/resilience/leaf-service-pair-check.sh
	@sh tests/resilience/spine-uplink-failover.sh
	@sh tests/resilience/bond-member-failover.sh
	@sh tests/resilience/firewall-ha.sh

test-qos:
	@docker exec clab-$(LAB)-leaf05 tc qdisc show dev eth1 | grep -q "prio"
	@docker exec clab-$(LAB)-leaf07 tc qdisc show dev eth1 | grep -q "prio"
	@echo "QoS demo qdisc installed on leaf05 and leaf07"

validate: test test-resilience test-qos

save:
	@for n in spine1 spine2 leaf01 leaf02 leaf03 leaf04 leaf05 leaf06 leaf07 leaf08; do \
	  docker exec clab-$(LAB)-$$n vtysh -c "write memory" 2>/dev/null \
	  && echo "Saved $$n"; done
