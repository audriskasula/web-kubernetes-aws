#!/bin/bash
set -e

echo "================================="
echo "  SETUP KUBERNETES PADA AWS EC2"
echo "================================="

# 1. Instalasi kebutuhan dasar
sudo dnf update -y
sudo dnf install -y docker git curl conntrack socat

# 2. Menjalankan Docker
sudo systemctl enable --now docker
sudo usermod -aG docker ec2-user

# 3. Instalasi kubectl
K8S_VERSION=$(curl -L -s https://dl.k8s.io/release/stable.txt)

curl -LO "https://dl.k8s.io/release/${K8S_VERSION}/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
rm -f kubectl

# 4. Instalasi Minikube
curl -LO https://github.com/kubernetes/minikube/releases/latest/download/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube
rm -f minikube-linux-amd64

# 5. Menyiapkan Docker driver
sudo systemctl restart docker

# 6. Menjalankan Minikube
minikube start --driver=docker --cpus=2 --memory=2500

# 7. Mengaktifkan Ingress
minikube addons enable ingress

kubectl wait --namespace ingress-nginx \
  --for=condition=Ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=300s

# 8. Menginstal Cert-Manager
bash scripts/install-cert-manager.sh

# 9. Menerapkan konfigurasi Kubernetes
kubectl apply -f clusterissuer-staging.yaml
kubectl apply -f clusterissuer-prod.yaml
kubectl apply -f deployment.yaml
kubectl apply -f service.yaml
kubectl apply -f ingress.yaml

# 10. Memberi izin port 80 dan 443 pada kubectl
sudo setcap CAP_NET_BIND_SERVICE=+eip /usr/local/bin/kubectl

# 11. Membuat layanan port forwarding otomatis
sudo tee /etc/systemd/system/k8s-ingress-forward.service > /dev/null <<'SERVICE'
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

[Install]
WantedBy=multi-user.target
SERVICE

sudo systemctl daemon-reload
sudo systemctl enable --now k8s-ingress-forward

echo "================================="
echo "  SETUP SELESAI"
echo "================================="

kubectl get nodes
kubectl get pods -A
kubectl get deployments
kubectl get services
kubectl get ingress
kubectl get certificates
