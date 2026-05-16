# Cilium Ingress Controller

[← Karşılaştırma](README.md)

---

## Nedir?

Cilium, eBPF tabanlı bir CNI (Container Network Interface) çözümüdür. Ingress desteği, Cilium CNI'nin yerleşik bir özelliği olarak gelir — ayrı bir nginx/haproxy pod'u çalışmaz; yönlendirme Linux kernel seviyesinde yapılır.

**Kilit nokta:** Cilium Ingress'i kullanabilmek için cluster'ın CNI'si Cilium olmalıdır. Flannel veya Calico kullanıyorsanız bu seçenek mevcut değildir.

---

## Nginx Ingress'ten Farkları

| Konu | Nginx Ingress | Cilium |
|------|--------------|--------|
| Proxy pod | Var (nginx süreci) | Yok (eBPF kernel path) |
| CNI bağımlılığı | Yok | Cilium CNI zorunlu |
| Annotation zenginliği | Çok geniş | Sınırlı |
| Canary deployment | `nginx.ingress.kubernetes.io/canary-*` | Desteklenmiyor |
| Rate limiting | `nginx.ingress.kubernetes.io/limit-*` | Desteklenmiyor |
| Header manipulation | ✅ | Kısmi |
| Performans | İyi | Çok iyi (kernel bypass) |

---

## Nginx Ingress'ten Geçiş Prosedürü

### 1. Ön Kontrol

```bash
# CNI'nin Cilium olduğunu doğrula
kubectl get pods -n kube-system | grep cilium

# Cilium versiyonunu kontrol et (>= 1.13 gerekli)
cilium version
```

### 2. Cilium Ingress'i Etkinleştir

```bash
helm upgrade cilium cilium/cilium \
  --namespace kube-system \
  --reuse-values \
  --set ingressController.enabled=true \
  --set ingressController.loadbalancerMode=shared
```

`loadbalancerMode`:
- `shared` — tüm Ingress'ler tek bir LoadBalancer IP paylaşır
- `dedicated` — her Ingress kendi IP'sini alır

### 3. IngressClass Oluştur

```yaml
apiVersion: networking.k8s.io/v1
kind: IngressClass
metadata:
  name: cilium
spec:
  controller: io.cilium/ingress
```

### 4. Mevcut Ingress Kaynaklarını Güncelle

```yaml
# Önce
metadata:
  annotations:
    kubernetes.io/ingress.class: "nginx"

# Sonra
spec:
  ingressClassName: cilium
```

`kubernetes.io/ingress.class` annotation'ı yerine `spec.ingressClassName` kullan — eski yöntem deprecated.

### 5. Desteklenmeyen Nginx Annotation'larını Temizle

Aşağıdaki annotation'ların Cilium karşılığı **yoktur**, kaldır:

```yaml
nginx.ingress.kubernetes.io/canary: "true"
nginx.ingress.kubernetes.io/canary-weight: "20"
nginx.ingress.kubernetes.io/limit-rps: "100"
nginx.ingress.kubernetes.io/limit-connections: "10"
nginx.ingress.kubernetes.io/proxy-body-size: "10m"
nginx.ingress.kubernetes.io/proxy-read-timeout: "60"
```

### 6. Geçici Paralel Çalışma (Zero-Downtime)

```bash
# Nginx hâlâ çalışırken Cilium IngressClass'ı oluştur
# Tek tek servisleri cilium'a taşı, test et, nginx annotation'larını kaldır
# Tüm servisler geçince nginx ingress controller'ı kaldır
helm uninstall ingress-nginx -n ingress-nginx
```

---

## Annotation Eşleme Tablosu

| Nginx Annotation | Cilium Karşılığı | Durum |
|-----------------|------------------|-------|
| `nginx.ingress.kubernetes.io/rewrite-target` | — | ❌ Desteklenmiyor |
| `nginx.ingress.kubernetes.io/ssl-redirect` | Ingress TLS tanımı | ✅ Standart Ingress ile |
| `nginx.ingress.kubernetes.io/backend-protocol: HTTPS` | — | ❌ Desteklenmiyor |
| `nginx.ingress.kubernetes.io/canary-*` | — | ❌ Desteklenmiyor |
| `nginx.ingress.kubernetes.io/proxy-body-size` | — | ❌ Desteklenmiyor |

---

## Dikkat Edilmesi Gereken Noktalar

**CNI değiştirme riski:** Mevcut cluster'ın CNI'sini Flannel/Calico'dan Cilium'a geçirmek, cluster'ı yeniden kurmak anlamına gelebilir. In-place CNI değişimi production'da risklidir.

**Eksik annotation desteği:** Nginx'in annotation ekosistemi çok zengindir. Eğer `rewrite-target`, `canary`, `rate-limit` gibi özelliklere bağımlıysanız Cilium bu ihtiyaçları karşılayamaz.

**kind cluster'da:** Cilium CNI'yi kind'da kurmak için özel kind config gerekir (kindnet devre dışı bırakılmalı).

```yaml
# kind-config.yaml
networking:
  disableDefaultCNI: true  # kindnet'i devre dışı bırak
```
