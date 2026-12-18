#!/bin/bash
set -e

dnf install -y git

REPO_DIR="/home/ec2-user/web-kubernetes-aws"

git clone https://github.com/audriskasula/web-kubernetes-aws.git "$REPO_DIR"

chown -R ec2-user:ec2-user "$REPO_DIR"

bash "$REPO_DIR/setup-ec2.sh"