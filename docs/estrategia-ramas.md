# Estrategia de ramas y convenciones del repositorio

Este documento define cómo se trabaja en el repositorio: qué ramas existen, para qué sirve
cada una, cómo se nombran, cómo se escriben los commits y los Pull Requests, y cómo se
mantiene la trazabilidad desde un commit hasta la versión que corre en producción.

## 1. Ramas

| Rama | Duración | Nace de | Se integra en | Propósito | Protección |
|---|---|---|---|---|---|
| `main` | Permanente | — | — | Código en producción. Cada merge ejecuta el pipeline completo y, tras la aprobación del entorno `produccion`, se despliega y se promueve a la imagen `stable` | Ruleset `proteccion-main-develop` + entorno `produccion` con aprobación obligatoria |
| `develop` | Permanente | `main` | `main` (PR de release) | Integración de los cambios terminados. Cada push ejecuta los gates y construye la imagen, sin desplegar | Ruleset `proteccion-main-develop` |
| `feature/<descripcion>` | Temporal | `develop` | `develop` | Funcionalidad nueva o mejora: código de la app, pipeline, Kubernetes, monitoreo | Checks del pipeline en el PR |
| `hotfix/<descripcion>` | Temporal | `main` | `main` y luego `develop` | Corrección urgente de un error que ya está en producción | Checks del pipeline en el PR |
| `fix/`, `docs/`, `chore/`, `ci/`, `refactor/`, `test/` | Temporal | `develop` | `develop` | Corrección no urgente, documentación, mantenimiento, pipeline, refactorización o pruebas | Checks del pipeline en el PR |
| `dependabot/...` | Temporal (automática) | `develop` | `develop` | Actualizaciones de dependencias propuestas por Dependabot | Checks del pipeline en el PR |
| `metrics-history` | Permanente (solo datos) | — | Nunca | `historial.csv`: una fila por despliegue a `main`, escrita por el pipeline | No se integra con el código |

Reglas que aplica GitHub sobre `main` y `develop` (`.github/rulesets/proteccion-ramas.json`):
solo se modifican por Pull Request con merge commit, con los 5 gates en verde
(`gate-tests-cobertura`, `gate-sonarcloud`, `gate-snyk`, `gate-auditoria`, `imagen-docker`),
con las conversaciones resueltas, sin force-push, sin borrado y sin excepciones para administradores.

## 2. Ciclo de vida

```mermaid
gitGraph
    commit id: "EP3 en producción"
    branch develop
    checkout develop
    commit id: "base de develop"
    branch feature/filtro-por-genero
    checkout feature/filtro-por-genero
    commit id: "feat: filtro por género"
    checkout develop
    merge feature/filtro-por-genero id: "PR feature → develop"
    checkout main
    branch hotfix/validar-largo-campos
    checkout hotfix/validar-largo-campos
    commit id: "fix: largo de campos"
    checkout main
    merge hotfix/validar-largo-campos id: "PR hotfix → main" tag: "v1.0.1"
    checkout develop
    merge hotfix/validar-largo-campos id: "PR hotfix → develop"
    checkout main
    merge develop id: "PR release develop → main" tag: "v1.1.0"
```

1. Cada cambio nace en una rama temporal y llega a `develop` por un PR con los gates en verde.
2. Cuando `develop` reúne un conjunto de cambios listo para producción, se abre el **PR de release**
   `develop → main`. Ese PR exige además el Quality Gate de SonarCloud.
3. El merge en `main` ejecuta el pipeline completo: el job `despliegue-k8s` espera la aprobación
   del entorno `produccion`, despliega, ejecuta las verificaciones (smoke test) y promueve la imagen
   a `stable`, o hace rollback automático si algo falla.
4. Un **hotfix** sale de `main`, vuelve a `main` y se integra también en `develop` para que la
   corrección no se pierda en el siguiente release.

## 3. Flujo de una funcionalidad (`feature/*`)

```bash
git switch develop && git pull                     # partir de develop actualizado
git switch -c feature/filtro-por-genero            # rama temporal
# ... cambios + pruebas ...
git add -A
git commit                                          # mensaje según la sección 6
git push -u origin feature/filtro-por-genero
gh pr create --base develop --head feature/filtro-por-genero \
  --title "feat: filtrar películas por género" --body-file descripcion.md
# El pipeline ejecuta los gates en el PR. Con todo en verde: merge (merge commit) y borrar la rama.
gh pr merge --merge --delete-branch
```

## 4. Flujo de un hotfix (`hotfix/*`)

```bash
git switch main && git pull                        # el error está en producción: se parte de main
git switch -c hotfix/validar-largo-campos
# ... prueba que reproduce el error + corrección ...
git commit
git push -u origin hotfix/validar-largo-campos
gh pr create --base main    --head hotfix/validar-largo-campos --title "fix: ..."   # 1) a producción
# tras el merge en main (y el despliegue aprobado):
gh pr create --base develop --head hotfix/validar-largo-campos --title "fix: ..."   # 2) a develop
```

La rama del hotfix se borra recién después del segundo merge.

## 5. Nombres de ramas

`<tipo>/<descripcion-corta>`: tipo en la lista de la sección 1, descripción en minúsculas,
sin tildes ni espacios, palabras separadas por guiones. Ejemplos: `feature/autoescalado-hpa`,
`hotfix/validar-largo-campos`, `docs/estrategia-ramas`.

El job `convenciones-pr` del pipeline revisa en cada PR que el nombre de la rama siga este formato,
que el destino corresponda al tipo de rama (por ejemplo, `feature/*` solo hacia `develop`) y que el
título del PR siga la convención de commits.

## 6. Commits (Conventional Commits)

```text
<tipo>(<alcance opcional>): <qué cambia, en presente y en minúsculas>

<cuerpo: qué se hizo y cómo, en viñetas; configuración relevante y cómo se verificó>

<pie opcional: Refs #<issue>, BREAKING CHANGE: ...>
```

| Tipo | Uso | Ejemplo del historial |
|---|---|---|
| `feat` | Funcionalidad nueva | `feat: despliegue en Kubernetes (kind) con Prometheus, Grafana, Loki y alertas` |
| `fix` | Corrección de un error | `fix: evita títulos duplicados cuando 2 réplicas cargan los datos iniciales` |
| `ci` | Pipeline de GitHub Actions | `ci: pipeline con gates bloqueantes, despliegue en kind, rollback y auditoria` |
| `docs` | Documentación | `docs: documentación técnica de EP3 en el README` |
| `chore` | Mantenimiento, dependencias | `chore(deps): Spring Boot 4.1.3 (corrige vulnerabilidades ...)` |
| `refactor` | Cambio interno sin cambiar el comportamiento | `refactor: corrige issues de SonarCloud ...` |
| `test` | Solo pruebas | `test: ...` |

Un commit = un cambio coherente que compila y pasa las pruebas. Los mensajes de Dependabot usan
el prefijo `chore(deps)` (maven y docker) y `ci(deps)` (acciones), configurado en `.github/dependabot.yml`.

## 7. Pull Requests

- Se usa la plantilla `.github/pull_request_template.md` (descripción, tipo de cambio, verificación local y seguridad).
- Un PR tiene un solo objetivo y apunta al destino que corresponde según la sección 1.
- No se integra con checks en rojo ni con conversaciones abiertas (lo impone el ruleset).
- Se integra con **merge commit** (único método permitido): el historial conserva qué commits
  llegaron en cada PR.
- Después del merge se borra la rama temporal.

## 8. Versionado y trazabilidad

| Del… | …al | Cómo se enlaza |
|---|---|---|
| Cambio | Commit | PR con título y commits en Conventional Commits |
| Commit | Imagen | Tag `sha-<7 caracteres del commit>` en GHCR y Docker Hub; etiqueta OCI `org.opencontainers.image.revision` |
| Imagen | Despliegue | Anotación `kubernetes.io/change-cause` (`kubectl rollout history`), métrica `app_build_version{commit}`, `/actuator/info` |
| Despliegue | Producción | Aprobación registrada en el entorno `produccion` (pestaña Actions y Deployments) y promoción a `stable` |
| Producción | Historial | Fila en `historial.csv` (rama `metrics-history`) y reporte de auditoría del run |
| Release | Versión | Tag anotado `vMAJOR.MINOR.PATCH` (SemVer) sobre el merge en `main` |

Tag de una versión, después del merge en `main`:

```bash
git switch main && git pull
git tag -a v1.1.0 -m "v1.1.0: filtro por género, autoescalado, Istio, pruebas en contenedor y aprobación de despliegues"
git push origin v1.1.0
```

SemVer: `PATCH` para un hotfix, `MINOR` para funcionalidades compatibles, `MAJOR` para cambios
incompatibles de la API.

## 9. Modelos de ramificación (referencia)

| Modelo | Ramas | Cómo se integra | Contexto donde suele usarse |
|---|---|---|---|
| Git Flow | `main`, `develop` y temporales `feature/*`, `release/*`, `hotfix/*` | Las funcionalidades se integran en `develop`; los releases y hotfix pasan a `main` y vuelven a `develop` | Productos con versiones planificadas y una versión en producción que se debe poder corregir aparte |
| GitHub Flow | `main` y ramas cortas por cambio | Cada rama se integra en `main` por PR y `main` se despliega de inmediato | Despliegue continuo de un solo entorno, equipos pequeños |
| Trunk-based development | Una rama principal (trunk) y ramas de muy corta vida (horas) o commits directos | Integración varias veces al día; lo incompleto se oculta con feature flags | Equipos con pruebas automatizadas muy completas y alta frecuencia de entrega |
| GitLab Flow | `main` más ramas de entorno (`staging`, `production`) o de versión | Los cambios avanzan de `main` hacia las ramas de entorno | Varios entornos de despliegue o versiones mantenidas en paralelo |

Fuentes: V. Driessen, [A successful Git branching model](https://nvie.com/posts/a-successful-git-branching-model/) (Git Flow) ·
GitHub Docs, [GitHub flow](https://docs.github.com/en/get-started/using-github/github-flow) ·
[trunkbaseddevelopment.com](https://trunkbaseddevelopment.com/) ·
GitLab, [What is GitLab Flow?](https://about.gitlab.com/topics/version-control/what-is-gitlab-flow/)

## 10. Elección del modelo para este proyecto

<!-- Redacción del equipo, sin apoyo de IA (pauta EFT: las justificaciones técnicas deben ser propias).
     Explicar por qué se eligió este modelo frente a los de la sección 9. -->

_Pendiente: redacción del equipo._
