# HAProxy Ingress Controller

[← Karşılaştırma](README.md)

---

## Nedir?

HAProxy Ingress Controller, yüksek performanslı HAProxy proxy'sini Kubernetes Ingress kaynakları için bir gateway olarak kullanır. Nginx Ingress'e en yakın geçiş deneyimini sunar: standart `Ingress` kaynakları desteklenir, annotation yapısı benzerdir.

---

## Nginx Ingress'ten Farkları

| Konu | Nginx Ingress | HAProxy |
|------|--------------|---------|
| Proxy motoru | nginx | haproxy |
| Standart Ingress | ✅ | ✅ |
| Annotation prefix | `nginx.ingress.kubernetes.io/` | `haproxy-ingress.github.io/` |
| Canary deployment | ✅ | ❌ |
| Stats / Dashboard | ❌ (sadece Prometheus) | ✅ (yerleşik stats endpoint) |
| Snippet annotation | ✅ (güvenlik riski) | ✅ |
| Config reload stratejisi | Graceful reload | Graceful reload |
| Performans | İyi | Çok iyi (HAProxy özellikle L4/L7'de güçlü) |

---

## Nginx Ingress'ten Geçiş Prosedürü

### 1. Helm Chart'ı Kur

```bash
helm repo add haproxy-ingress https://haproxy-ingress.github.io/charts
helm repo update

helm install haproxy-ingress haproxy-ingress/haproxy-ingress \
  --namespace ingress-controller \
  --create-namespace \
  --values values.yaml
```

### 2. values.yaml — NodePort Yapılandırması

> **Önemli:** `nodePorts.http` / `nodePorts.https` alanları bu chart'ta çalışmaz.
> Doğru alan yapısı `httpPorts[].nodePort` şeklindedir.

```yaml
# YANLIŞ — servis rastgele port alır
controller:
  service:
    type: NodePort
    nodePorts:
      http: 30080   # Bu alan yok sayılır!

# DOĞRU
controller:
  service:
    type: NodePort
    httpPorts:
      - port: 80
        targetPort: http
        nodePort: 30080
    httpsPorts:
      - port: 443
        targetPort: https
        nodePort: 30443
```

Eğer yanlış kurulum yaptıysanız servisi patch'leyebilirsiniz:

```bash
kubectl patch svc haproxy-ingress -n ingress-controller \
  --type='json' \
  -p='[
    {"op":"replace","path":"/spec/ports/0/nodePort","value":30080},
    {"op":"replace","path":"/spec/ports/1/nodePort","value":30443}
  ]'
```

### 3. IngressClass Güncelle

```yaml
# Önce
metadata:
  annotations:
    kubernetes.io/ingress.class: "nginx"

# Sonra
spec:
  ingressClassName: haproxy
```

### 4. Annotation'ları Dönüştür

```yaml
# Nginx → HAProxy annotation eşlemesi (aşağıdaki tabloya bak)
```

### 5. Paralel Geçiş (Önerilen)

```bash
# 1. HAProxy'yi kur (Nginx hâlâ çalışıyor)
# 2. Test namespace'inde ingressClassName: haproxy yap
# 3. Doğrula
# 4. Production namespace'lerini teker teker geçir
# 5. Nginx'i kaldır
helm uninstall ingress-nginx -n ingress-nginx
```

---

## Annotation Eşleme Tablosu

| Nginx Annotation | HAProxy Karşılığı | Durum |
|-----------------|-------------------|-------|
| `nginx.ingress.kubernetes.io/ssl-redirect` | `haproxy-ingress.github.io/ssl-redirect` | ✅ |
| `nginx.ingress.kubernetes.io/proxy-body-size` | `haproxy-ingress.github.io/proxy-body-size` | ✅ |
| `nginx.ingress.kubernetes.io/proxy-read-timeout` | `haproxy-ingress.github.io/timeout-server` | ✅ |
| `nginx.ingress.kubernetes.io/proxy-connect-timeout` | `haproxy-ingress.github.io/timeout-connect` | ✅ |
| `nginx.ingress.kubernetes.io/rewrite-target` | `haproxy-ingress.github.io/rewrite-target` | ✅ |
| `nginx.ingress.kubernetes.io/backend-protocol: HTTPS` | `haproxy-ingress.github.io/secure-backends: "true"` | ✅ |
| `nginx.ingress.kubernetes.io/whitelist-source-range` | `haproxy-ingress.github.io/whitelist-source-range` | ✅ |
| `nginx.ingress.kubernetes.io/canary-*` | — | ❌ Desteklenmiyor |
| `nginx.ingress.kubernetes.io/limit-rps` | `haproxy-ingress.github.io/limit-rps` | ✅ |
| `nginx.ingress.kubernetes.io/configuration-snippet` | `haproxy-ingress.github.io/config-frontend` | ⚠️ Sözdizimi farklı |

---

## Dikkat Edilmesi Gereken Noktalar

**Helm values.yaml nodePorts alanı:** Chart v0.16.x'te `controller.service.nodePorts.http` geçersizdir; `controller.service.httpPorts[].nodePort` kullanılmalıdır. Yanlış field kullanılırsa servis rastgele NodePort alır ve kind port mapping'i çalışmaz.

**Stats endpoint:** HAProxy `/haproxy?stats` endpoint'ini `1936` portunda açar. Production'da bu portu dışarıya açmamaya dikkat edin.

```bash
# Stats'a erişmek için port-forward kullan
kubectl port-forward svc/haproxy-ingress-stats 1936:1936 -n ingress-controller
# Sonra: http://localhost:1936/haproxy?stats
```

**Canary yok:** Nginx'teki `canary-weight` annotation'ı HAProxy'de desteklenmez. Canary gerekiyorsa Istio veya Traefik IngressRoute tercih edin.

**Config reload:** HAProxy config değişikliklerinde mevcut bağlantıları kesmeden reload yapabilir; Nginx'e benzer davranış gösterir.
