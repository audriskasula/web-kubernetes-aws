#!/bin/bash
set -euo pipefail

echo "Menginstal Cert-Manager..."

kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.21.3/cert-manager.yaml

echo "Menunggu Cert-Manager siap..."

kubectl wait --for=condition=Available deployment/cert-manager \
  -n cert-manager --timeout=300s

kubectl wait --for=condition=Available deployment/cert-manager-cainjector \
  -n cert-manager --timeout=300s

kubectl wait --for=condition=Available deployment/cert-manager-webhook \
  -n cert-manager --timeout=300s

echo "Cert-Manager berhasil dipasang."
kubectl get pods -n cert-manager
