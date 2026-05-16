# Traefik Ingress Controller

[← Karşılaştırma](README.md)

---

## Nedir?

Traefik, Kubernetes-native bir reverse proxy ve load balancer'dır. Standart `Ingress` kaynaklarını desteklediği gibi, kendi `IngressRoute` CRD'si üzerinden daha gelişmiş yönlendirme kuralları da tanımlanabilir. Nginx Ingress'ten en az sürtünmeli geçişlerden birini sağlar.

---

## Nginx Ingress'ten Farkları

| Konu | Nginx Ingress | Traefik |
|------|--------------|---------|
| Standart `Ingress` | ✅ | ✅ |
| Gelişmiş routing CRD | ❌ | ✅ (`IngressRoute`) |
| Dashboard | ❌ | ✅ (yerleşik, varsayılan açık) |
| Let's Encrypt (ACME) | cert-manager gerekir | ✅ Yerleşik |
| Middleware zinciri | Annotation ile | `Middleware` CRD |
| Canary / Traffic splitting | Annotation ile | `IngressRoute` + `TraefikService` |
| gRPC | ✅ | ✅ |
| TCP/UDP yönlendirme | ❌ | ✅ (`IngressRouteTCP/UDP`) |
| Annotation prefix | `nginx.ingress.kubernetes.io/` | `traefik.ingress.kubernetes.io/` |

---

## Nginx Ingress'ten Geçiş Prosedürü

### 1. Helm Chart'ı Kur

```bash
helm repo add traefik https://helm.traefik.io/traefik
helm repo update

helm install traefik traefik/traefik \
  --namespace ingress-controller \
  --create-namespace \
  --values values.yaml
```

### 2. values.yaml — NodePort Yapılandırması

```yaml
service:
  type: NodePort

ports:
  web:
    port: 8000
    nodePort: 30080
    expose:
      default: true
  websecure:
    port: 8443
    nodePort: 30443
    expose:
      default: true

ingressClass:
  enabled: true
  isDefaultClass: false
  name: traefik
```

> **Dikkat:** Traefik Helm chart'ında NodePort alanı `ports.<name>.nodePort` şeklindedir.
> Nginx chart'ındaki `controller.service.nodePorts.http` yapısıyla karıştırılmamalıdır.

### 3. IngressClass Güncelle

```yaml
# Önce
metadata:
  annotations:
    kubernetes.io/ingress.class: "nginx"

# Sonra
spec:
  ingressClassName: traefik
```

### 4. Standart Ingress ile Kullanım (Minimum Değişiklik)

Nginx annotation'larını kaldırıp `ingressClassName: traefik` eklemek çoğu basit senaryo için yeterlidir.

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: nginx
  namespace: demo
spec:
  ingressClassName: traefik
  rules:
    - host: nginx.local
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: nginx
                port:
                  number: 80
```

### 5. IngressRoute ile Gelişmiş Kullanım

Middleware, header manipulation veya canary için `IngressRoute` CRD kullan:

```yaml
apiVersion: traefik.io/v1alpha1
kind: IngressRoute
metadata:
  name: nginx
  namespace: demo
spec:
  entryPoints:
    - web
  routes:
    - match: Host(`nginx.local`)
      kind: Rule
      services:
        - name: nginx
          port: 80
```

### 6. Middleware ile Rate Limiting (Nginx limit_req Karşılığı)

```yaml
apiVersion: traefik.io/v1alpha1
kind: Middleware
metadata:
  name: rate-limit
  namespace: demo
spec:
  rateLimit:
    average: 100
    burst: 50
---
apiVersion: traefik.io/v1alpha1
kind: IngressRoute
metadata:
  name: nginx
  namespace: demo
spec:
  routes:
    - match: Host(`nginx.local`)
      kind: Rule
      middlewares:
        - name: rate-limit
      services:
        - name: nginx
          port: 80
```

### 7. Let's Encrypt (ACME) — Otomatik TLS

```yaml
# values.yaml'a ekle
certificatesResolvers:
  letsencrypt:
    acme:
      email: admin@example.com
      storage: /data/acme.json
      httpChallenge:
        entryPoint: web
```

```yaml
# IngressRoute'ta kullan
spec:
  tls:
    certResolver: letsencrypt
```

---

## Annotation Eşleme Tablosu

| Nginx Annotation | Traefik Karşılığı | Yöntem |
|-----------------|-------------------|--------|
| `nginx.ingress.kubernetes.io/ssl-redirect` | `traefik.ingress.kubernetes.io/router.tls: "true"` | Annotation |
| `nginx.ingress.kubernetes.io/rewrite-target` | `ReplacePath` / `ReplacePathRegex` Middleware | CRD |
| `nginx.ingress.kubernetes.io/proxy-read-timeout` | — (IngressRoute'ta service timeout) | IngressRoute |
| `nginx.ingress.kubernetes.io/limit-rps` | `RateLimit` Middleware | CRD |
| `nginx.ingress.kubernetes.io/whitelist-source-range` | `IPWhiteList` Middleware | CRD |
| `nginx.ingress.kubernetes.io/canary-weight` | `TraefikService` weighted | CRD |
| `nginx.ingress.kubernetes.io/backend-protocol: HTTPS` | `ServersTransport` (TLS) | CRD |
| `nginx.ingress.kubernetes.io/auth-type: basic` | `BasicAuth` Middleware | CRD |
| `nginx.ingress.kubernetes.io/configuration-snippet` | Middleware zinciri | CRD |

---

## Dikkat Edilmesi Gereken Noktalar

**Dashboard varsayılan açık:** Traefik kurulumunda `api.insecure: true` ve `ingressRoute.dashboard.enabled: true` ile dashboard `/dashboard/` path'inde herkesin erişimine açılır. Production'da bunu kapat veya authentication ekle:

```yaml
# values.yaml
api:
  dashboard: true
  insecure: false   # HTTP üzerinden erişimi kapat
```

**Standart Ingress ile kısıtlı özellik:** `rewrite-target`, `rate-limit` gibi gelişmiş özellikler standart `Ingress` annotation'larıyla tam çalışmayabilir; `IngressRoute` + `Middleware` CRD'sine geçmek gerekir.

**Canary için TraefikService:** Nginx'teki `canary-weight` annotation'ına karşılık Traefik, `TraefikService` kaynağı ve ağırlıklı backend tanımı kullanır.

```yaml
apiVersion: traefik.io/v1alpha1
kind: TraefikService
metadata:
  name: nginx-weighted
  namespace: demo
spec:
  weighted:
    services:
      - name: nginx-v1
        port: 80
        weight: 80
      - name: nginx-v2
        port: 80
        weight: 20
```

**NodePort field adı karışıklığı:** Traefik Helm chart'ı `ports.web.nodePort` kullanır. `controller.service.nodePorts` (Nginx chart syntax) veya `controller.service.httpPorts[].nodePort` (HAProxy chart syntax) ile karıştırılmamalıdır.

**TCP/UDP routing:** Nginx Ingress yalnızca HTTP/HTTPS yönlendirebilir. Traefik `IngressRouteTCP` ve `IngressRouteUDP` CRD'leri ile TCP/UDP yönlendirmesi de yapabilir.
