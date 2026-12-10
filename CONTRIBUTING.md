# Cómo contribuir

Resumen de las reglas de trabajo. El detalle está en [docs/estrategia-ramas.md](docs/estrategia-ramas.md).

1. **Rama:** crea una rama temporal desde `develop` (`feature/`, `fix/`, `docs/`, `chore/`, `ci/`) o,
   para un error en producción, desde `main` (`hotfix/`). Nombre: `<tipo>/<descripcion-en-minusculas>`.
2. **Commits:** [Conventional Commits](https://www.conventionalcommits.org/es/v1.0.0/):
   `<tipo>(<alcance>): <descripción>`, con un cuerpo que explique qué se hizo y cómo se verificó.
3. **Verificación local:** `./scripts/pruebas-en-contenedor.sh` (pruebas y cobertura ≥ 80 % dentro
   de un contenedor, igual que el pipeline) y, si cambian `k8s/`, `monitoring/` o `scripts/`,
   `./scripts/local-up.sh`.
4. **Pull Request:** hacia `develop` (o `main` y luego `develop` para un hotfix), completando la
   plantilla. Se integra con merge commit cuando los 5 gates están en verde y no hay conversaciones abiertas.
5. **Seguridad:** nunca subas secretos ni archivos `.env`. Para reportar una vulnerabilidad, sigue
   [SECURITY.md](SECURITY.md).
