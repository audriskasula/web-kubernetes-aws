#!/bin/bash
set -euxo pipefail

dnf install -y git

REPO_URL="https://github.com/audriskasula/web-kubernetes-aws.git"
REPO_DIR="/home/ec2-user/web-kubernetes-aws"

# User Data berjalan saat boot pertama pada EC2 baru.
runuser -u ec2-user -- git clone "$REPO_URL" "$REPO_DIR"

# Setup Kubernetes dan aplikasi dijalankan sebagai root.
bash "$REPO_DIR/scripts/setup-ec2.sh"
