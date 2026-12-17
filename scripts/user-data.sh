#!/bin/bash
set -euxo pipefail

dnf install -y git

# Clone repository sebagai ec2-user
runuser -u ec2-user -- git clone \
  https://github.com/audriskasula/web-kubernetes-aws.git \
  /home/ec2-user/web-kubernetes-aws

# Jalankan instalasi sebagai root
bash /home/ec2-user/web-kubernetes-aws/scripts/setup-ec2.sh
