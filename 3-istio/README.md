# Istio Ingress Gateway

Istio, service mesh özelliklerini Ingress ile birleştirir. Standart `Ingress` yerine `Gateway` + `VirtualService` CRD'leri kullanır.

## Gereksinimler

- [kind](https://kind.sigs.k8s.io/docs/user/quick-start/#installation)
- [kubectl](https://kubernetes.io/docs/tasks/tools/)
- [helm](https://helm.sh/docs/intro/install/)

## Kurulum

```bash
cd 3-istio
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
curl -H "Host: nginx.local" http://localhost:8083
```

veya tarayıcıda: `http://nginx.local:8083`

## Mimari

```
localhost:8083
     |
kind node (Docker container)
     | NodePort 30080
Istio IngressGateway (istio-ingress ns)
     |  [Gateway + VirtualService routing]
nginx Service (demo ns)  <-- Envoy sidecar injected
     |
nginx Pod
```

## Nginx vs Istio Farkı

| Özellik | Nginx Ingress | Istio Gateway |
|---------|---------------|---------------|
| Kaynak tipi | `Ingress` | `Gateway` + `VirtualService` |
| Sidecar | Yok | Otomatik inject |
| mTLS | Manuel | Otomatik |
| Observability | Sınırlı | Tam (Kiali, Jaeger) |

## Temizlik

```bash
kind delete cluster --name istio-ingress
```
