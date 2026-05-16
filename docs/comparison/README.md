# Ingress Controller Karşılaştırması

Nginx Ingress Controller'dan alternatif controller'lara geçiş rehberi.

---

## Genel Karşılaştırma

| Özellik | Nginx Ingress | Cilium | HAProxy | Istio Gateway | Traefik |
|---------|--------------|--------|---------|---------------|---------|
| **Kurulum karmaşıklığı** | Düşük | Orta | Düşük | Yüksek | Düşük |
| **Standart `Ingress` kaynağı** | ✅ | ✅ | ✅ | ⚠️ (Gateway API) | ✅ |
| **Özel CRD gereksinimi** | Hayır | Hayır | Hayır | Evet (Gateway/VirtualService) | Opsiyonel (IngressRoute) |
| **CNI bağımlılığı** | Yok | Cilium CNI zorunlu | Yok | Yok | Yok |
| **Service Mesh** | ❌ | Kısmi | ❌ | ✅ | ❌ |
| **mTLS** | ❌ | ✅ | ❌ | ✅ | ❌ |
| **Canary / Traffic splitting** | ✅ (annotation) | ❌ | ❌ | ✅ (VirtualService) | ✅ (IngressRoute) |
| **WebSocket desteği** | ✅ | ✅ | ✅ | ✅ | ✅ |
| **gRPC desteği** | ✅ | ✅ | ✅ | ✅ | ✅ |
| **Dashboard / UI** | ❌ | Hubble UI | HAProxy Stats | Kiali | Traefik Dashboard |
| **Bellek kullanımı (başlangıç)** | ~50 MB | ~100 MB | ~64 MB | ~200 MB+ | ~50 MB |
| **Nginx annotation uyumluluğu** | — | Düşük | Yüksek | Yok | Orta |
| **Helm chart nodePorts field** | `controller.service.nodePorts` | N/A | `controller.service.httpPorts[].nodePort` | `service.ports[].nodePort` | `ports.<name>.nodePort` |

---

## Mimari Farklar

```
Nginx Ingress
─────────────
İstek → LoadBalancer/NodePort → nginx pod → backend Service → Pod

Cilium
──────
İstek → LoadBalancer/NodePort → Cilium eBPF (kernel) → Pod
(nginx pod yok; yönlendirme kernel seviyesinde)

HAProxy
───────
İstek → LoadBalancer/NodePort → haproxy pod → backend Service → Pod

Istio Gateway
─────────────
İstek → LoadBalancer/NodePort → Envoy (Gateway pod) → Envoy (Sidecar) → Pod
(her pod'a sidecar enjekte edilir)

Traefik
───────
İstek → LoadBalancer/NodePort → traefik pod → backend Service → Pod
```

---

## Hangi Controller'ı Seçmeli?

| Senaryo | Öneri |
|---------|-------|
| Halihazırda Cilium CNI kullanıyorsunuz | **Cilium** — ekstra bileşen gerektirmez |
| Nginx'e yakın annotation desteği istiyorsunuz | **HAProxy** |
| Service mesh, mTLS, traffic splitting gerekli | **Istio** |
| Kolay dashboard, otomatik TLS (Let's Encrypt) | **Traefik** |
| Basit geçiş, minimum değişiklik | **HAProxy** veya **Traefik** |

---

## Nginx Ingress Geçişinde Ortak Adımlar

1. Yeni controller'ı kur (mevcut Nginx ile birlikte çalışabilir)
2. Ingress kaynaklarında `ingressClassName` güncelle
3. Nginx annotation'larını yeni controller'ın annotation'larıyla değiştir
4. Test et, traffic'i kademeli kaydır
5. Nginx Ingress'i kaldır

---

## Detaylı Geçiş Prosedürleri

- [Cilium →](cilium.md)
- [HAProxy →](haproxy.md)
- [Istio →](istio.md)
- [Traefik →](traefik.md)
