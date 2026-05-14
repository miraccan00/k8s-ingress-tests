# Traefik Ingress Controller

Traefik, otomatik servis keşfi ve built-in dashboard'u ile modern bir ingress controller'dır. Kubernetes Ingress ve kendi IngressRoute CRD'sini destekler.

## Gereksinimler

- [kind](https://kind.sigs.k8s.io/docs/user/quick-start/#installation)
- [kubectl](https://kubernetes.io/docs/tasks/tools/)
- [helm](https://helm.sh/docs/intro/install/)

## Kurulum

```bash
cd 4-traefik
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
curl -H "Host: nginx.local" http://localhost:8084
```

veya tarayıcıda: `http://nginx.local:8084`

## Traefik Dashboard

```bash
kubectl port-forward -n traefik svc/traefik 9000:9000
# http://localhost:9000/dashboard/
```

## Mimari

```
localhost:8084
     |
kind node (Docker container)
     | NodePort 30080
Traefik Ingress Controller (traefik ns)
     |
nginx Service (demo ns)
     |
nginx Pod
```

## Temizlik

```bash
kind delete cluster --name traefik-ingress
```
