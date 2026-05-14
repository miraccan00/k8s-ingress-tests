#!/usr/bin/env bash
set -euo pipefail

CLUSTER_NAME="istio-ingress"
HOST_PORT=8083

echo "==> [1/6] kind cluster oluşturuluyor..."
kind create cluster --config kind-config.yaml

echo "==> [2/6] Istio Helm repo ekleniyor..."
helm repo add istio https://istio-release.storage.googleapis.com/charts --force-update
helm repo update

echo "==> [3/6] Istio base + istiod kuruluyor..."
helm install istio-base istio/base \
  --namespace istio-system \
  --create-namespace \
  --wait --timeout=3m

helm install istiod istio/istiod \
  --namespace istio-system \
  --values istiod-values.yaml \
  --wait --timeout=3m

echo "==> [4/6] Istio Ingress Gateway kuruluyor (NodePort)..."
helm install istio-ingressgateway istio/gateway \
  --namespace istio-ingress \
  --create-namespace \
  --values gateway-values.yaml \
  --wait --timeout=3m

echo "==> [5/6] nginx deployment + Istio Gateway/VirtualService uygulanıyor..."
kubectl apply -f manifests/nginx-deployment.yaml

# demo namespace'ine sidecar injection aktif (namespace label'ı zaten manifests'te var)
kubectl wait --for=condition=available deployment/nginx -n demo --timeout=90s

kubectl apply -f manifests/gateway.yaml
kubectl apply -f manifests/virtualservice.yaml

echo "==> [6/6] Erişim bilgileri..."
echo ""
echo "  Hosts dosyasına ekle: 127.0.0.1  nginx.local"
echo ""
echo "  Test:"
echo "  curl -H 'Host: nginx.local' http://localhost:${HOST_PORT}"
echo "  veya tarayıcıda: http://nginx.local:${HOST_PORT}"
echo ""
echo "  Temizlik: kind delete cluster --name ${CLUSTER_NAME}"
