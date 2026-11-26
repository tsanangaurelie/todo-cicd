#!/usr/bin/env bash
# Installe Docker, un registre local, Kubernetes (k3s), Jenkins, Prometheus et Grafana.
# Peut être relancé sans risque : vagrant provision
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
IP=192.168.56.20

echo "=== 1/6 Paquets et Docker"
apt-get update -y
apt-get install -y curl git
command -v docker >/dev/null || curl -fsSL https://get.docker.com | sh
usermod -aG docker vagrant

echo "=== 2/6 Registre d'images local (localhost:5000)"
docker inspect registry >/dev/null 2>&1 || \
  docker run -d --name registry --restart always -p 127.0.0.1:5000:5000 \
    -v registry-data:/var/lib/registry registry:2

echo "=== 3/6 Kubernetes (k3s)"
mkdir -p /etc/rancher/k3s
cat > /etc/rancher/k3s/registries.yaml <<YAML
mirrors:
  "localhost:5000":
    endpoint:
      - "http://localhost:5000"
YAML
if ! command -v k3s >/dev/null; then
  # enp0s8 = carte réseau privée de la VM (192.168.56.20)
  curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="server --node-ip=$IP --flannel-iface=enp0s8 --write-kubeconfig-mode=644 --disable=traefik" sh -
fi
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
until kubectl get nodes 2>/dev/null | grep -q ' Ready'; do sleep 5; done

echo "=== 4/6 Jenkins"
mkdir -p /opt/cicd/kube
cp "$KUBECONFIG" /opt/cicd/kube/config
chown -R 1000:1000 /opt/cicd/kube
chmod 600 /opt/cicd/kube/config
docker build -t jenkins-cicd /vagrant/jenkins
docker inspect jenkins >/dev/null 2>&1 || \
  docker run -d --name jenkins --restart always --network host \
    --group-add "$(getent group docker | cut -d: -f3)" \
    -v jenkins_home:/var/jenkins_home \
    -v /var/run/docker.sock:/var/run/docker.sock \
    -v /opt/cicd/kube:/kube:ro \
    -e KUBECONFIG=/kube/config \
    jenkins-cicd

echo "=== 5/6 Prometheus et Grafana"
kubectl apply -f /vagrant/monitoring/namespace.yaml
kubectl -n monitoring create configmap grafana-dashboards \
  --from-file=/vagrant/monitoring/dashboard.json \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -f /vagrant/monitoring/monitoring.yaml
kubectl -n monitoring rollout status deployment/prometheus --timeout=600s
kubectl -n monitoring rollout status deployment/grafana --timeout=600s

echo "=== 6/6 Mot de passe initial Jenkins"
for _ in $(seq 60); do
  docker exec jenkins test -f /var/jenkins_home/secrets/initialAdminPassword 2>/dev/null && break
  sleep 5
done
docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword 2>/dev/null \
  || echo "(déjà configuré, ou Jenkins encore en cours de démarrage)"

echo "============================================="
echo " Jenkins     : http://$IP:8080"
echo " Application : http://$IP:30080  (après le 1er pipeline)"
echo " Prometheus  : http://$IP:30090"
echo " Grafana     : http://$IP:30030  (admin / admin)"
echo "============================================="
