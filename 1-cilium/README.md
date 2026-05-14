# Cilium Ingress Controller

Cilium hem CNI hem de Ingress Controller olarak çalışır. eBPF tabanlıdır, kube-proxy'ye ihtiyaç duymaz.

## Gereksinimler

- [kind](https://kind.sigs.k8s.io/docs/user/quick-start/#installation)
- [kubectl](https://kubernetes.io/docs/tasks/tools/)
- [helm](https://helm.sh/docs/intro/install/)

## Kurulum

```bash
cd 1-cilium
bash setup.sh
```

## Hosts Dosyası

**Linux/macOS/WSL:**
```bash
echo "127.0.0.1  nginx.local" | sudo tee -a /etc/hosts
```

**Windows** (`C:\Windows\System32\drivers\etc\hosts`):
```
127.0.0.1  nginx.local
```

## Erişim Testi

```bash
# curl ile
curl -H "Host: nginx.local" http://localhost:8081

# veya tarayıcıda
http://nginx.local:8081
```

## Mimari

```
localhost:8081
     |
kind node (Docker container)
     | NodePort 30080
Cilium IngressController (kube-system)
     |
nginx Service (demo ns)
     |
nginx Pod
```

## Temizlik

```bash
kind delete cluster --name cilium-ingress
```
