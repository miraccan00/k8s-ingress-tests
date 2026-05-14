#!/usr/bin/env bash
set -euo pipefail

CLUSTER_NAME="cilium-ingress"
HOST_PORT=8081

echo "==> [1/6] kind cluster oluşturuluyor..."
kind create cluster --config kind-config.yaml

echo "==> [2/6] Cilium Helm repo ekleniyor..."
helm repo add cilium https://helm.cilium.io/ --force-update
helm repo update

echo "==> [3/6] Cilium kuruluyor (CNI + kube-proxy replacement + Ingress Controller)..."
# k8sServiceHost dinamik olarak node IP'sinden alınır
CILIUM_K8S_HOST=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')

helm install cilium cilium/cilium \
  --namespace kube-system \
  --values values.yaml \
  --set k8sServiceHost="${CILIUM_K8S_HOST}" \
  --wait --timeout=5m

echo "==> [4/6] Cilium hazır olana kadar bekleniyor..."
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=cilium-agent \
  -n kube-system --timeout=120s

echo "==> [5/6] nginx deployment uygulanıyor..."
kubectl apply -f manifests/nginx-deployment.yaml
kubectl apply -f manifests/ingress.yaml

kubectl wait --for=condition=available deployment/nginx -n demo --timeout=60s

echo "==> [6/6] /etc/hosts kontrolü..."
echo ""
echo "  Aşağıdaki satırı /etc/hosts dosyasına ekle (WSL için /etc/hosts veya Windows için C:\Windows\System32\drivers\etc\hosts):"
echo "  127.0.0.1  nginx.local"
echo ""
echo "  Ardından test et:"
echo "  curl -H 'Host: nginx.local' http://localhost:${HOST_PORT}"
echo "  veya tarayıcıda: http://nginx.local:${HOST_PORT}"
echo ""
echo "  Temizlik icin: kind delete cluster --name ${CLUSTER_NAME}"
