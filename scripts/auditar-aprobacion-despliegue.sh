#!/usr/bin/env bash
# Auditoría automática de configuración: verifica que el entorno de GitHub donde
# despliega el pipeline (por defecto "produccion") exija aprobación manual de un
# revisor y que solo permita desplegar desde la rama main.
# Imprime "ok" o la lista de lo que falta. La usa el job reporte-auditoria del pipeline
# y scripts/configurar-repositorio.sh.
#
# Uso:  ./scripts/auditar-aprobacion-despliegue.sh <owner/repo> [entorno]
# Requiere gh autenticado (en el pipeline: GH_TOKEN = github.token, solo lectura).
set -euo pipefail

REPO="$1"
ENTORNO="${2:-produccion}"

if ! ENTORNO_JSON="$(gh api "repos/$REPO/environments/$ENTORNO" 2>/dev/null)"; then
  echo "sin datos (el entorno $ENTORNO no existe o no se pudo consultar)"
  exit 0
fi
RAMAS_JSON="$(gh api "repos/$REPO/environments/$ENTORNO/deployment-branch-policies" 2>/dev/null || echo '{}')"

ENTORNO_JSON="$ENTORNO_JSON" RAMAS_JSON="$RAMAS_JSON" python3 - <<'PY'
import json, os
entorno = json.loads(os.environ["ENTORNO_JSON"])
ramas = json.loads(os.environ.get("RAMAS_JSON") or "{}")
faltan = []
revisores = [
    r for regla in entorno.get("protection_rules", [])
    if regla.get("type") == "required_reviewers"
    for r in regla.get("reviewers", [])
]
if not revisores:
    faltan.append("revisor obligatorio")
politica = entorno.get("deployment_branch_policy") or {}
nombres = {p.get("name") for p in ramas.get("branch_policies", [])}
if not (politica.get("custom_branch_policies") and nombres == {"main"}):
    faltan.append("despliegue solo desde main")
print("ok" if not faltan else "faltan: " + ", ".join(faltan))
PY
