# HAProxy Ingress Controller

HAProxy Ingress, yüksek performanslı load balancing için kullanılan battle-tested bir ingress controller'dır.

## Gereksinimler

- [kind](https://kind.sigs.k8s.io/docs/user/quick-start/#installation)
- [kubectl](https://kubernetes.io/docs/tasks/tools/)
- [helm](https://helm.sh/docs/intro/install/)

## Kurulum

```bash
cd 2-haproxy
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
curl -H "Host: nginx.local" http://localhost:8082
```

veya tarayıcıda: `http://nginx.local:8082`

## Mimari

```
localhost:8082
     |
kind node (Docker container)
     | NodePort 30080
HAProxy Ingress Controller (ingress-controller ns)
     |
nginx Service (demo ns)
     |
nginx Pod
```

## HAProxy Stats

```bash
kubectl port-forward -n ingress-controller svc/haproxy-ingress 1936:1936
# http://localhost:1936/haproxy?stats
```

## Temizlik

```bash
kind delete cluster --name haproxy-ingress
```
