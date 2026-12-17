#!/bin/bash
set -eux

dnf install -y git

runuser -l ec2-user -c '
  git clone https://github.com/audriskasula/web-kubernetes-aws.git
  cd ~/web-kubernetes-aws
  bash scripts/setup-ec2.sh
'
