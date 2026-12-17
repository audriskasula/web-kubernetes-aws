#!/bin/bash
set -euo pipefail

# Script ini dijalankan sebagai root melalui EC2 User Data
if [ "$EUID" -ne 0 ]; then
  echo "Jalankan script menggunakan sudo."
  exit 1
fi

echo "=== SETUP KUBERNETES AWS EC2 ==="

# 1. Instalasi kebutuhan dasar
dnf update -y
dnf install -y docker git curl conntrack socat iproute

# 2. Menyiapkan Docker
systemctl enable --now docker
usermod -aG docker ec2-user

# 3. Instalasi kubectl
K8S_VERSION=$(curl -fsSL https://dl.k8s.io/release/stable.txt)

curl -fsSLO "https://dl.k8s.io/release/${K8S_VERSION}/bin/linux/amd64/kubectl"
install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
rm -f kubectl

# 4. Instalasi Minikube
curl -fsSLO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
install minikube-linux-amd64 /usr/local/bin/minikube
rm -f minikube-linux-amd64

# 5. Menjalankan Minikube sebagai ec2-user
runuser -u ec2-user -- env HOME=/home/ec2-user \
  minikube start --driver=docker --cpus=2 --memory=2500

# 6. Mengaktifkan Ingress
runuser -u ec2-user -- env HOME=/home/ec2-user \
  minikube addons enable ingress

# 7. Menunggu Ingress siap
runuser -u ec2-user -- env HOME=/home/ec2-user \
  kubectl wait --namespace ingress-nginx \
  --for=condition=Ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=300s

# 8. Memasang Cert-Manager
runuser -u ec2-user -- env HOME=/home/ec2-user \
  bash /home/ec2-user/web-kubernetes-aws/scripts/install-cert-manager.sh

# 9. Menerapkan konfigurasi Kubernetes
cd /home/ec2-user/web-kubernetes-aws

for file in clusterissuer-staging.yaml clusterissuer-prod.yaml deployment.yaml service.yaml ingress.yaml; do
  runuser -u ec2-user -- env HOME=/home/ec2-user \
    kubectl apply -f "$file"
done

# 10. Menunggu deployment aplikasi
runuser -u ec2-user -- env HOME=/home/ec2-user \
  kubectl rollout status deployment/web-deployment --timeout=300s

# 11. Mengaktifkan port forwarding otomatis
cat > /etc/systemd/system/k8s-ingress-forward.service <<'SERVICE'
[Unit]
Description=Kubernetes Ingress Port Forward
After=docker.service
Requires=docker.service

[Service]
User=ec2-user
Environment=HOME=/home/ec2-user
AmbientCapabilities=CAP_NET_BIND_SERVICE
CapabilityBoundingSet=CAP_NET_BIND_SERVICE
ExecStart=/usr/local/bin/kubectl port-forward -n ingress-nginx service/ingress-nginx-controller 80:80 443:443 --address 0.0.0.0
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
SERVICE

systemctl daemon-reload
systemctl enable --now k8s-ingress-forward

echo "=== SETUP SELESAI ==="

runuser -u ec2-user -- env HOME=/home/ec2-user kubectl get nodes
runuser -u ec2-user -- env HOME=/home/ec2-user kubectl get pods -A
runuser -u ec2-user -- env HOME=/home/ec2-user kubectl get certificates
