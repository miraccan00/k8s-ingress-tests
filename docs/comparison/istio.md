# Istio Ingress Gateway

[← Karşılaştırma](README.md)

---

## Nedir?

Istio, tam bir service mesh çözümüdür. Ingress Gateway, Istio'nun dış trafiği cluster'a almak için kullandığı Envoy tabanlı bileşendir. Nginx Ingress ile kıyaslandığında en büyük fark kaynak modelidir: standart `Ingress` nesnesi yerine `Gateway` + `VirtualService` CRD'leri kullanılır.

---

## Nginx Ingress'ten Farkları

| Konu | Nginx Ingress | Istio Gateway |
|------|--------------|---------------|
| Routing kaynağı | `Ingress` | `Gateway` + `VirtualService` |
| Proxy motoru | nginx | Envoy |
| Sidecar enjeksiyonu | Yok | Tüm pod'lara Envoy sidecar eklenir |
| mTLS (pod-pod) | ❌ | ✅ |
| Traffic splitting (canary) | annotation ile | `VirtualService` ağırlıklı routing ile |
| Observability | Sınırlı | Kiali, Jaeger, Prometheus, Grafana |
| Kaynak tüketimi | Düşük | Yüksek (her pod + sidecar = 2 container) |
| Annotation desteği | Çok geniş | Yok (farklı model) |
| Kurulum karmaşıklığı | Düşük | Yüksek |

---

## Nginx Ingress'ten Geçiş Prosedürü

### 1. Istio'yu Kur

```bash
# istioctl ile
istioctl install --set profile=minimal -y

# Veya Helm ile
helm repo add istio https://istio-release.storage.googleapis.com/charts
helm repo update

helm install istio-base istio/base -n istio-system --create-namespace
helm install istiod istio/istiod -n istio-system --wait
helm install istio-ingressgateway istio/gateway \
  -n istio-ingress \
  --create-namespace \
  --values gateway-values.yaml
```

### 2. gateway-values.yaml — NodePort Yapılandırması

```yaml
service:
  type: NodePort
  ports:
    - name: status-port
      port: 15021
      targetPort: 15021
    - name: http2
      port: 80
      targetPort: 8080
      nodePort: 30080
    - name: https
      port: 443
      targetPort: 8443
      nodePort: 30443
```

### 3. Namespace'e Sidecar Injection Etiketi Ekle

```bash
kubectl label namespace demo istio-injection=enabled
```

> Bu etiket olmadan pod'lara Envoy sidecar enjekte edilmez ve Istio traffic management çalışmaz.

### 4. Gateway Kaynağı Oluştur

Nginx Ingress'teki tek `Ingress` nesnesinin yerini `Gateway` + `VirtualService` çifti alır.

```yaml
# Önce (Nginx Ingress)
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: nginx
  namespace: demo
spec:
  ingressClassName: nginx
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

```yaml
# Sonra — Istio: Gateway
apiVersion: networking.istio.io/v1beta1
kind: Gateway
metadata:
  name: nginx-gateway
  namespace: demo
spec:
  selector:
    istio: ingressgateway        # Gateway pod'unun etiketiyle eşleşmeli
  servers:
    - port:
        number: 80
        name: http
        protocol: HTTP
      hosts:
        - nginx.local
```

```yaml
# Sonra — Istio: VirtualService
apiVersion: networking.istio.io/v1beta1
kind: VirtualService
metadata:
  name: nginx
  namespace: demo
spec:
  hosts:
    - nginx.local
  gateways:
    - nginx-gateway
  http:
    - match:
        - uri:
            prefix: /
      route:
        - destination:
            host: nginx
            port:
              number: 80
```

### 5. Traffic Splitting (Canary) — Nginx'te Olmayan Özellik

```yaml
# VirtualService ile %80 v1, %20 v2'ye yönlendirme
http:
  - route:
      - destination:
          host: nginx
          subset: v1
        weight: 80
      - destination:
          host: nginx
          subset: v2
        weight: 20
```

### 6. HTTPS Yapılandırması

Gateway'e TLS server bloğu ekle:

```yaml
servers:
  - port:
      number: 80
      name: http
      protocol: HTTP
    hosts:
      - nginx.local
  - port:
      number: 443
      name: https
      protocol: HTTPS
    tls:
      mode: SIMPLE
      credentialName: nginx-local-tls    # TLS Secret adı
    hosts:
      - nginx.local
```

---

## Annotation Eşleme Tablosu

Istio, Nginx annotation modelini kullanmaz. İşlevlerin karşılıkları VirtualService/DestinationRule üzerinden yapılandırılır.

| Nginx Annotation | Istio Karşılığı | Kaynak |
|-----------------|-----------------|--------|
| `nginx.ingress.kubernetes.io/ssl-redirect` | Gateway TLS server bloğu | `Gateway` |
| `nginx.ingress.kubernetes.io/rewrite-target` | `http.rewrite.uri` | `VirtualService` |
| `nginx.ingress.kubernetes.io/proxy-read-timeout` | `http.timeout` | `VirtualService` |
| `nginx.ingress.kubernetes.io/canary-weight` | `route[].weight` | `VirtualService` |
| `nginx.ingress.kubernetes.io/whitelist-source-range` | `AuthorizationPolicy` | CRD |
| `nginx.ingress.kubernetes.io/limit-rps` | `EnvoyFilter` veya `DestinationRule` | CRD |
| `nginx.ingress.kubernetes.io/backend-protocol: HTTPS` | `DestinationRule` TLS settings | CRD |

---

## Dikkat Edilmesi Gereken Noktalar

**Gateway selector:** `Gateway` kaynağındaki `spec.selector` değeri, ingress gateway pod'unun label'ıyla eşleşmelidir. Helm ile kurulumda bu genellikle `istio: ingressgateway`'dir; yanlış selector gateway'in çalışmamasına neden olur.

**Sidecar overhead:** Her pod 2 container çalıştırır (uygulama + envoy). Küçük pod'larda bellek tüketimi %30-50 artabilir.

**Namespace injection etiketi:** `istio-injection: enabled` etiketi olmayan namespace'lerdeki pod'lar mesh'e dahil olmaz. Mevcut pod'ların yeniden başlatılması gerekir.

**HTTPS eksikliği:** `gateway.yaml`'da sadece HTTP server bloğu tanımlandıysa HTTPS port'u (30443) kind seviyesinde açık olsa bile Istio bu portu işlemez.

**`kubernetes.io/ingress.class` annotation'ı çalışmaz:** Istio, standart `Ingress` kaynağını yönlendiremez; `Gateway` + `VirtualService` modeline geçiş zorunludur.

**kind cluster'da:** Gateway servisi `externalTrafficPolicy: Local` kullandığı için NodePort'un kind node üzerinde doğru port'a map edilmesi kritiktir.

```bash
# Gateway pod'unun label'larını doğrula
kubectl get pods -n istio-ingress --show-labels
```
