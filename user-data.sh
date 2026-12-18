```bash
#!/bin/bash
set -e

# Install Git
dnf install -y git

# Download repository
REPO_DIR="/home/ec2-user/web-kubernetes-aws"

git clone https://github.com/audriskasula/web-kubernetes-aws.git "$REPO_DIR"

# Atur permission
chown -R ec2-user:ec2-user "$REPO_DIR"

# Jalankan instalasi Kubernetes
bash "$REPO_DIR/setup-ec2.sh"
```