#!/usr/bin/env bash
set -euo pipefail

CLUSTER_NAME="traefik-ingress"
HOST_PORT=8084

echo "==> [1/5] kind cluster oluşturuluyor..."
kind create cluster --config kind-config.yaml

echo "==> [2/5] Traefik Helm repo ekleniyor..."
helm repo add traefik https://traefik.github.io/charts --force-update
helm repo update

echo "==> [3/5] Traefik kuruluyor..."
helm install traefik traefik/traefik \
  --namespace traefik \
  --create-namespace \
  --values values.yaml \
  --wait --timeout=3m

echo "==> [4/5] nginx deployment uygulanıyor..."
kubectl apply -f manifests/nginx-deployment.yaml
kubectl apply -f manifests/ingress.yaml

kubectl wait --for=condition=available deployment/nginx -n demo --timeout=60s

echo "==> [5/5] Erişim bilgileri..."
echo ""
echo "  Hosts dosyasına ekle: 127.0.0.1  nginx.local"
echo ""
echo "  Test:"
echo "  curl -H 'Host: nginx.local' http://localhost:${HOST_PORT}"
echo "  veya tarayıcıda: http://nginx.local:${HOST_PORT}"
echo ""
echo "  Traefik dashboard: kubectl port-forward -n traefik svc/traefik 9000:9000"
echo "  Dashboard URL: http://localhost:9000/dashboard/"
echo ""
echo "  Temizlik: kind delete cluster --name ${CLUSTER_NAME}"
