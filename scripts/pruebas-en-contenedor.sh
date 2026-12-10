#!/usr/bin/env bash
# Ejecuta las pruebas y la verificación de cobertura DENTRO de un contenedor,
# igual que el gate 1 del pipeline (etapa "pruebas" del Dockerfile).
# Los reportes quedan en peliculas/peliculas/peliculas/target/ (surefire y JaCoCo).
#
# Uso: ./scripts/pruebas-en-contenedor.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROYECTO="$ROOT/peliculas/peliculas/peliculas"

DOCKER_BUILDKIT=1 docker build \
  --target reportes-pruebas \
  --output "type=local,dest=$PROYECTO/target" \
  -f "$ROOT/Dockerfile" "$PROYECTO"

estado="$(cat "$PROYECTO/target/estado-pruebas" 2>/dev/null || echo 1)"
if [[ "$estado" != "0" ]]; then
  echo "Pruebas fallidas o cobertura bajo el 80 % (código $estado). Revisa target/surefire-reports/."
  exit 1
fi
echo "Pruebas y cobertura OK. Reporte de cobertura: $PROYECTO/target/site/jacoco/index.html"
