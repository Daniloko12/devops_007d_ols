#!/usr/bin/env bash
# Demostración del autoescalado (HPA): genera carga de CPU sobre peliculas desde
# dentro del clúster y muestra cada 15 s cómo el HPA agrega réplicas.
# Al terminar elimina el generador de carga; el HPA retira las réplicas extra
# después de 2 minutos de carga baja.
#
# Uso: ./scripts/demo-autoescalado.sh [segundos_de_carga] [pods_generadores]
#      ./scripts/demo-autoescalado.sh 180 4
set -euo pipefail

DURACION="${1:-180}"
GENERADORES="${2:-4}"
NS_CARGA=carga
URL="http://peliculas.peliculas.svc.cluster.local:8080/peliculas"

limpiar() { kubectl delete namespace "$NS_CARGA" --wait=false >/dev/null 2>&1 || true; }
trap limpiar EXIT

kubectl create namespace "$NS_CARGA" --dry-run=client -o yaml | kubectl apply -f - >/dev/null
kubectl -n "$NS_CARGA" apply -f - >/dev/null <<YAML
apiVersion: apps/v1
kind: Deployment
metadata:
  name: generador-carga
spec:
  replicas: $GENERADORES
  selector:
    matchLabels: {app: generador-carga}
  template:
    metadata:
      labels: {app: generador-carga}
    spec:
      securityContext:
        runAsNonRoot: true
        runAsUser: 65534
        seccompProfile: {type: RuntimeDefault}
      containers:
        - name: carga
          image: busybox:1.37
          # 8 peticiones en paralelo, en bucle, contra el Service de peliculas
          command: ["sh", "-c", "while true; do for i in 1 2 3 4 5 6 7 8; do wget -q -O /dev/null $URL & done; wait; done"]
          resources:
            requests: {cpu: 50m, memory: 16Mi}
            limits: {cpu: 200m, memory: 64Mi}
          securityContext:
            allowPrivilegeEscalation: false
            readOnlyRootFilesystem: true
            capabilities: {drop: ["ALL"]}
YAML

echo "Carga durante ${DURACION}s con $GENERADORES pods generadores. Estado del HPA cada 15 s:"
printf '%-10s %-14s %-9s %-9s %-9s\n' HORA "CPU ACTUAL %" OBJETIVO ACTUALES DESEADAS
FIN=$((SECONDS + DURACION))
while ((SECONDS < FIN)); do
  read -r cpu objetivo actuales deseadas < <(kubectl -n peliculas get hpa peliculas -o jsonpath='{.status.currentMetrics[0].containerResource.current.averageUtilization} {.spec.metrics[0].containerResource.target.averageUtilization} {.status.currentReplicas} {.status.desiredReplicas}')
  printf '%-10s %-14s %-9s %-9s %-9s\n' "$(date +%T)" "${cpu:--}" "${objetivo:--}" "${actuales:--}" "${deseadas:--}"
  sleep 15
done
echo "Carga detenida. Para ver cómo el HPA retira réplicas: kubectl -n peliculas get hpa peliculas -w"
