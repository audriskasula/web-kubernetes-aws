#!/bin/bash
set -euxo pipefail

# Simpan log proses User Data
exec > >(tee -a /var/log/user-data-k8s.log) 2>&1

echo "=== Memulai otomatisasi Kubernetes ==="

# Install Git
dnf install -y git

# Download repository
REPO_DIR="/home/ec2-user/web-kubernetes-aws"

if [ ! -d "$REPO_DIR/.git" ]; then
    git clone https://github.com/audriskasula/web-kubernetes-aws.git "$REPO_DIR"
else
    git -C "$REPO_DIR" pull
fi

# Atur kepemilikan repository
chown -R ec2-user:ec2-user "$REPO_DIR"

# Jalankan instalasi Kubernetes
bash "$REPO_DIR/setup-ec2.sh"

echo "=== Otomatisasi selesai ==="
