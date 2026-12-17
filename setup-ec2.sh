#!/bin/bash
set -euxo pipefail

# ==========================================
# 1. Persiapan sistem
# ==========================================
dnf update -y
dnf install -y docker curl wget conntrack socat iptables tar

systemctl enable --now docker

# Berikan akses Docker kepada ec2-user
usermod -aG docker ec2-user

# ==========================================
# 2. Install kubectl
# ==========================================
KUBECTL_VERSION=$(curl -L -s https://dl.k8s.io/release/stable.txt)

curl -L "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl" \
  -o /usr/local/bin/kubectl

chmod +x /usr/local/bin/kubectl

# ==========================================
# 3. Install Minikube
# ==========================================
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64

install minikube-linux-amd64 /usr/local/bin/minikube
rm -f minikube-linux-amd64

# ==========================================
# 4. Jalankan Minikube
# ==========================================
runuser -u ec2-user -- env HOME=/home/ec2-user \
  minikube start --driver=docker --kubernetes-version=v1.36.1 --cpus=2 --memory=2500

# Tunggu node siap
runuser -u ec2-user -- env HOME=/home/ec2-user \
  kubectl wait --for=condition=Ready node --all --timeout=300s

# ==========================================
# 5. Aktifkan NGINX Ingress
# ==========================================
runuser -u ec2-user -- env HOME=/home/ec2-user \
  minikube addons enable ingress

runuser -u ec2-user -- env HOME=/home/ec2-user \
  kubectl wait --for=condition=Available deployment/ingress-nginx-controller \
  -n ingress-nginx --timeout=300s

# ==========================================
# 6. Install Cert-Manager
# ==========================================
runuser -u ec2-user -- env HOME=/home/ec2-user \
  kubectl apply -f \
  https://github.com/cert-manager/cert-manager/releases/download/v1.21.3/cert-manager.yaml

# Tunggu CRD tersedia
runuser -u ec2-user -- env HOME=/home/ec2-user \
  kubectl wait --for=condition=Established \
  crd/clusterissuers.cert-manager.io --timeout=180s

# Tunggu Cert-Manager siap
for deployment in cert-manager cert-manager-cainjector cert-manager-webhook; do
  runuser -u ec2-user -- env HOME=/home/ec2-user \
    kubectl wait --for=condition=Available \
    deployment/"$deployment" -n cert-manager --timeout=300s
done

# ==========================================
# 7. Terapkan seluruh konfigurasi YAML
# ==========================================
REPO_DIR="/home/ec2-user/web-kubernetes-aws"

runuser -u ec2-user -- env HOME=/home/ec2-user \
  kubectl apply -f "$REPO_DIR/k8s.yaml"

# ==========================================
# 8. Tunggu aplikasi siap
# ==========================================
runuser -u ec2-user -- env HOME=/home/ec2-user \
  kubectl rollout status deployment/web-deployment --timeout=300s

# ==========================================
# 9. Buat service port forwarding
# ==========================================
cat > /etc/systemd/system/k8s-ingress-forward.service <<'EOF'
[Unit]
Description=Kubernetes Ingress Port Forward
After=docker.service network-online.target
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
EOF

systemctl daemon-reload
systemctl enable --now k8s-ingress-forward.service

echo "=========================================="
echo "AUTOMATISASI KUBERNETES SELESAI"
echo "=========================================="
