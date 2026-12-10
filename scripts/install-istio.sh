#!/usr/bin/env bash
# Instala (o actualiza) la malla de servicios Istio en modo sidecar con el plugin CNI:
#   istio-base            CRDs de Istio (Gateway, VirtualService, DestinationRule, ...)
#   istio-cni             configura la red de cada pod desde el nodo: los pods de la app
#                         no necesitan NET_ADMIN/NET_RAW y siguen cumpliendo la Pod
#                         Security Standard "restricted" del namespace peliculas
#   istiod                plano de control: inyecta los sidecars, entrega certificados mTLS
#   istio-ingressgateway  puerta de entrada del tráfico externo (namespace istio-ingress)
# Es idempotente (se puede ejecutar varias veces). Lo usan local-up.sh y el pipeline.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VALUES="$ROOT/monitoring"

# shellcheck source=../monitoring/versions.env
source "$VALUES/versions.env"

echo "==> Repositorio de Helm de Istio"
helm repo add istio https://blob.istio.io/istio-release/charts --force-update >/dev/null
helm repo update >/dev/null

for ns in istio-system istio-ingress; do
  kubectl create namespace "$ns" --dry-run=client -o yaml | kubectl apply -f - >/dev/null
done

echo "==> Istio base (CRDs) $ISTIO_VERSION"
helm upgrade --install istio-base istio/base \
  --namespace istio-system --version "$ISTIO_VERSION" \
  --set defaultRevision=default \
  --wait --timeout 5m

echo "==> Istio CNI (red de los pods sin contenedores privilegiados)"
helm upgrade --install istio-cni istio/cni \
  --namespace istio-system --version "$ISTIO_VERSION" \
  --wait --timeout 5m

echo "==> istiod (plano de control)"
helm upgrade --install istiod istio/istiod \
  --namespace istio-system --version "$ISTIO_VERSION" \
  --values "$VALUES/istiod-values.yaml" \
  --wait --timeout 5m

echo "==> Ingress Gateway (entrada del tráfico a la malla)"
helm upgrade --install istio-ingressgateway istio/gateway \
  --namespace istio-ingress --version "$ISTIO_VERSION" \
  --values "$VALUES/istio-gateway-values.yaml" \
  --wait --timeout 5m

echo "==> Versiones instaladas"
helm list --namespace istio-system
helm list --namespace istio-ingress
