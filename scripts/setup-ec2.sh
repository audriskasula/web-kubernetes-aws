#!/bin/bash
set -euo pipefail

# Dijalankan sebagai root melalui EC2 User Data.
if [ "$EUID" -ne 0 ]; then
  echo "Jalankan script menggunakan sudo."
  exit 1
fi

REPO_DIR="/home/ec2-user/web-kubernetes-aws"
IMAGE="audriskasula/pencatat-keuangan:1.0"

echo "=== SETUP PENCATAT KEUANGAN DI KUBERNETES ==="

# 1. Pastikan repository tersedia
if [ ! -d "$REPO_DIR/.git" ]; then
  echo "Repository tidak ditemukan di $REPO_DIR"
  exit 1
fi

# 2. Instalasi kebutuhan dasar
dnf update -y
dnf install -y docker git curl conntrack socat iproute libcap

# 3. Menyiapkan Docker
systemctl enable --now docker
usermod -aG docker ec2-user

# 4. Instalasi kubectl
K8S_VERSION="$(curl -fsSL https://dl.k8s.io/release/stable.txt)"
curl -fsSLo /tmp/kubectl "https://dl.k8s.io/release/${K8S_VERSION}/bin/linux/amd64/kubectl"
install -o root -g root -m 0755 /tmp/kubectl /usr/local/bin/kubectl
rm -f /tmp/kubectl

# Beri kubectl kemampuan bind port 80/443 untuk service port-forward.
setcap cap_net_bind_service=+ep /usr/local/bin/kubectl

# 5. Instalasi Minikube
curl -fsSLo /tmp/minikube https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
install -o root -g root -m 0755 /tmp/minikube /usr/local/bin/minikube
rm -f /tmp/minikube

# 6. Jalankan Minikube sebagai ec2-user
runuser -u ec2-user -- env HOME=/home/ec2-user \
  minikube start --driver=docker --cpus=2 --memory=2500

# 7. Aktifkan NGINX Ingress
runuser -u ec2-user -- env HOME=/home/ec2-user minikube addons enable ingress

runuser -u ec2-user -- env HOME=/home/ec2-user \
  kubectl wait --namespace ingress-nginx \
  --for=condition=Ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=300s

# 8. Pasang Cert-Manager
runuser -u ec2-user -- env HOME=/home/ec2-user \
  bash "$REPO_DIR/scripts/install-cert-manager.sh"

# 9. Terapkan ClusterIssuer sebelum Ingress
cd "$REPO_DIR"
for file in clusterissuer-staging.yaml clusterissuer-prod.yaml; do
  if [ -f "$file" ]; then
    runuser -u ec2-user -- env HOME=/home/ec2-user kubectl apply -f "$file"
  fi
done

# 10. Pastikan image aplikasi tersedia di Docker Hub.
# Image dibangun dan dipush dari komputer pengembang sebelum EC2 dibuat.
echo "Image yang akan digunakan: $IMAGE"
echo "Pastikan image tersebut sudah public/tersedia di Docker Hub."

# 11. Terapkan Deployment, Service, dan Ingress aplikasi Pencatat Keuangan
for file in deployment.yaml service.yaml ingress.yaml; do
  if [ ! -f "$file" ]; then
    echo "File wajib tidak ditemukan: $REPO_DIR/$file"
    exit 1
  fi
done

runuser -u ec2-user -- env HOME=/home/ec2-user kubectl apply -f "$REPO_DIR/deployment.yaml"
runuser -u ec2-user -- env HOME=/home/ec2-user kubectl apply -f "$REPO_DIR/service.yaml"
runuser -u ec2-user -- env HOME=/home/ec2-user kubectl apply -f "$REPO_DIR/ingress.yaml"

# 12. Tunggu deployment selesai
runuser -u ec2-user -- env HOME=/home/ec2-user \
  kubectl rollout status deployment/web-deployment --timeout=300s

# 13. Aktifkan port forwarding otomatis setelah Ingress siap
cat > /etc/systemd/system/k8s-ingress-forward.service <<'SERVICE'
[Unit]
Description=Kubernetes Ingress Port Forward
After=docker.service
Requires=docker.service

[Service]
User=ec2-user
Environment=HOME=/home/ec2-user
ExecStart=/usr/local/bin/kubectl port-forward -n ingress-nginx service/ingress-nginx-controller 80:80 443:443 --address 0.0.0.0
Restart=always
RestartSec=10
AmbientCapabilities=CAP_NET_BIND_SERVICE
CapabilityBoundingSet=CAP_NET_BIND_SERVICE

[Install]
WantedBy=multi-user.target
SERVICE

systemctl daemon-reload
systemctl enable --now k8s-ingress-forward

echo "=== SETUP PENCATAT KEUANGAN SELESAI ==="
runuser -u ec2-user -- env HOME=/home/ec2-user kubectl get nodes
runuser -u ec2-user -- env HOME=/home/ec2-user kubectl get pods -A
runuser -u ec2-user -- env HOME=/home/ec2-user kubectl get deployment,service,ingress
runuser -u ec2-user -- env HOME=/home/ec2-user kubectl get certificates
