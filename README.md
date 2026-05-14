# Nginx Deprecation - Ingress Controller Alternatifleri

Nginx Ingress Controller'dan geçiş sürecini adım adım gösteren kind cluster örnekleri.

## Klasör Yapısı

```
.
├── 1-cilium/     → Cilium Ingress (eBPF tabanlı, CNI + Ingress bir arada)
├── 2-haproxy/    → HAProxy Ingress (yüksek performanslı, battle-tested)
├── 3-istio/      → Istio Gateway (service mesh, Gateway + VirtualService)
└── 4-traefik/    → Traefik (modern, auto-discovery, built-in dashboard)
```

## Port Haritası

Her cluster farklı host portunda çalışır — aynı anda birden fazlası ayakta olabilir:

| Controller | Host Port | Cluster Adı       |
|------------|-----------|-------------------|
| Cilium     | 8081      | cilium-ingress    |
| HAProxy    | 8082      | haproxy-ingress   |
| Istio      | 8083      | istio-ingress     |
| Traefik    | 8084      | traefik-ingress   |

## Hızlı Başlangıç

```bash
# Hosts dosyasına ekle (bir kez yapılır)
echo "127.0.0.1  nginx.local" | sudo tee -a /etc/hosts

# İstediğin controller'ı kur (WSL veya Git Bash'te)
cd 1-cilium && bash setup.sh
cd 2-haproxy && bash setup.sh
cd 3-istio   && bash setup.sh
cd 4-traefik && bash setup.sh
```

## Her Klasörde Ne Var?

```
<controller>/
├── kind-config.yaml          # kind cluster konfigürasyonu (port mappings dahil)
├── setup.sh                  # Tek komutla kuran bash scripti
├── README.md                 # Controller'a özel detaylar
└── manifests/
    ├── nginx-deployment.yaml # Namespace + Deployment + ConfigMap + Service
    └── ingress.yaml          # Ingress kaynağı (Istio için: gateway.yaml + virtualservice.yaml)
```

## Karşılaştırma

| Özellik              | Cilium      | HAProxy     | Istio       | Traefik     |
|----------------------|-------------|-------------|-------------|-------------|
| Ingress API          | standard    | standard    | Gateway API | standard    |
| CNI                  | dahili      | harici      | harici      | harici      |
| Service Mesh         | kısmi       | hayır       | tam         | hayır       |
| Dashboard            | Hubble UI   | Stats page  | Kiali       | dahili      |
| eBPF                 | evet        | hayır       | hayır       | hayır       |
| Öğrenme eğrisi       | orta        | düşük       | yüksek      | düşük       |
