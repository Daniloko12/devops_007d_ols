# Microservicio Películas · DevOps (DOY0101)

[![CI/CD Microservicio Peliculas](https://github.com/Daniloko12/devops_007d_ols/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Daniloko12/devops_007d_ols/actions/workflows/ci.yml)

API REST de catálogo de películas (Java 21, Spring Boot 4.1.3, MySQL 8.0) con pipeline CI/CD,
despliegue orquestado en Kubernetes con autoescalado y malla de servicios (Istio), y observabilidad
completa (métricas, logs, trazas, alertas y dashboards).

- [Evaluación Final Transversal (EFT)](#evaluación-final-transversal-eft)
- [Evaluación Parcial 3: Observabilidad y entornos reales](#evaluación-parcial-3-observabilidad-y-entornos-reales) (arquitectura, pipeline, despliegue y observabilidad)
- [Documentación de evaluaciones anteriores (EP1 y EP2)](#documentación-de-evaluaciones-anteriores-ep1-y-ep2)

---

## Evaluación Final Transversal (EFT)

Entrega final del proyecto: el ciclo de vida completo del microservicio automatizado con GitHub
Actions, Docker y Kubernetes. Sobre lo construido en las evaluaciones parciales se agregó:
estrategia de ramas documentada y aplicada (`feature/*` y `hotfix/*` con Pull Requests),
pruebas ejecutadas dentro del contenedor, publicación en Docker Hub, autoescalado (HPA),
malla de servicios Istio y aprobación obligatoria para desplegar a producción.

### Requisitos de la pauta y dónde se cumplen

| Requisito (pauta EFT) | IE | Implementación | Evidencia |
|---|---|---|---|
| Esquema de ramas: `main` y ramas temporales `feature/*`, `hotfix/*` | IE1 | `main`, `develop`, `feature/*`, `hotfix/*` y tipos de apoyo ([docs/estrategia-ramas.md](docs/estrategia-ramas.md)) | [Ramas](https://github.com/Daniloko12/devops_007d_ols/branches/all) |
| Nueva característica y hotfix integrados por Pull Request | IE3 | `feature/filtro-por-genero` → `develop` (endpoint `GET /peliculas/genero/{genero}`); `hotfix/parches-seguridad-imagen` → `main` y `develop` (Trivy bloqueó la imagen por vulnerabilidades nuevas de Alpine: se actualizan los paquetes en la imagen final); `hotfix/validar-largo-campos` → `main` y `develop` (un título de más de 100 caracteres respondía 409 en vez de 400) | [PR de la feature](https://github.com/Daniloko12/devops_007d_ols/pulls?q=is%3Apr+head%3Afeature%2Ffiltro-por-genero) · [PR hotfix imagen](https://github.com/Daniloko12/devops_007d_ols/pulls?q=is%3Apr+head%3Ahotfix%2Fparches-seguridad-imagen) · [PR hotfix validación](https://github.com/Daniloko12/devops_007d_ols/pulls?q=is%3Apr+head%3Ahotfix%2Fvalidar-largo-campos) |
| Documentación del propósito y uso de cada rama, convenciones | IE5 | [docs/estrategia-ramas.md](docs/estrategia-ramas.md), [CONTRIBUTING.md](CONTRIBUTING.md), plantilla de PR, job `convenciones-pr` | Check `convenciones-pr` en cada PR |
| Dockerfile para contenerizar la aplicación | IE2 | `Dockerfile` multi-stage: dependencias → pruebas → compilación → imagen final JRE Alpine, usuario no root (UID 10001) | `Dockerfile` |
| Pipeline en GitHub Actions | IE4 | `.github/workflows/ci.yml` (sección [Arquitectura](#1-arquitectura)) | [Actions](https://github.com/Daniloko12/devops_007d_ols/actions/workflows/ci.yml) |
| Construcción de la imagen Docker | IE6 | Job `imagen-docker` (Buildx, caché, tag `sha-<commit>`) | Resumen de cada run |
| Pruebas unitarias dentro del contenedor | IE7 | `gate-tests-cobertura`: `docker build --target reportes-pruebas` ejecuta `mvn verify` (JUnit, Mockito, H2, JaCoCo ≥ 80 %) en el contenedor; local: `scripts/pruebas-en-contenedor.sh` | Artefacto `reportes-pruebas` |
| Publicación en Docker Hub si las pruebas pasan | IE7 | `imagen-docker` publica `docker.io/<usuario>/peliculas:sha-<commit>` y `:latest` solo si las pruebas, los 4 gates y Trivy pasaron | Docker Hub del usuario configurado en `DOCKERHUB_USUARIO` |
| Acciones en cada push a `develop` y PR a `main` | IE9 | `on: push [develop, main]` y `pull_request [develop, main]` | [Actions](https://github.com/Daniloko12/devops_007d_ols/actions/workflows/ci.yml) |
| SonarQube en cada PR a `main` | IE8 | `gate-sonarcloud` (SonarQube Cloud) espera el Quality Gate | Comentario de SonarCloud en el PR |
| Dependencias y secretos (Snyk, Dependabot, SonarQube) | IE8 | `gate-snyk`, `.github/dependabot.yml`, Gitleaks y secret scanning con push protection | Pestaña [Security](https://github.com/Daniloko12/devops_007d_ols/security) |
| Interrumpir el despliegue ante problemas críticos | IE9 | Cada gate termina con exit 1; los jobs siguientes dependen de él (`needs`) | [Gates](#3-gates-de-calidad-y-seguridad) |
| Despliegue continuo en Kubernetes (producción simulada) | IE10 | `despliegue-k8s`: kind, versión `stable` → versión nueva → verificación → promoción o rollback | Artefacto `evidencia-despliegue` |
| Istio para redes y métricas de los servicios | IE12 | Sidecars con CNI, Ingress Gateway, `VirtualService`, `DestinationRule` (balanceo, circuit breaker), mTLS, métricas Envoy en Prometheus | Fila "Malla de servicios (Istio)" en Grafana |
| AWS CloudWatch para métricas | IE12 | No se usa AWS por indicación del docente; las métricas, dashboards y alertas están en Prometheus y Grafana | Dashboard y `PrometheusRule` |
| Pruebas de aceptación antes de producción | IE13 | `scripts/smoke-test.sh` (17 verificaciones) antes de promover a `stable` | Paso "Desplegar la nueva versión y ejecutar smoke tests" |
| Políticas que requieran revisiones y aprobaciones para desplegar | IE13 | Ruleset (PR obligatorio con 5 checks) + entorno `produccion` con revisor obligatorio, solo desde `main` | [Rules](https://github.com/Daniloko12/devops_007d_ols/rules), [Deployments](https://github.com/Daniloko12/devops_007d_ols/deployments), control 10 del reporte de auditoría |

**Temas de la presentación** y dónde mostrarlos:

| Tema | Dónde |
|---|---|
| Flujos de trabajo DevOps | `docs/estrategia-ramas.md`, PR de la feature y del hotfix, `ci.yml`, [Actions](https://github.com/Daniloko12/devops_007d_ols/actions) |
| Contenedores | `Dockerfile` (etapas), `scripts/pruebas-en-contenedor.sh`, GHCR y Docker Hub |
| Escalabilidad y seguridad | `k8s/hpa.yaml`, `k8s/pdb.yaml`, `k8s/istio/destinationrule.yaml`, `scripts/demo-autoescalado.sh`; Trivy, Snyk, Gitleaks, PSS `restricted`, Secrets |
| Orquestación | `k8s/`, job `despliegue-k8s`, rollback automático |
| Monitoreo y logging | Grafana (filas HPA e Istio), Loki, `k8s/prometheusrule.yaml` (9 alertas), `historial.csv` |

### Escalabilidad y seguridad en el despliegue

| Parámetro | Configuración | Archivo |
|---|---|---|
| Autoescalado horizontal | HPA de 2 a 5 réplicas, CPU del contenedor `peliculas` al 70 % de su request; sube hasta 2 pods cada 30 s y baja 1 por minuto tras 2 min estable | `k8s/hpa.yaml` |
| Métricas para el HPA | metrics-server (chart 3.14.0), resolución 15 s | `monitoring/metrics-server-values.yaml` |
| Disponibilidad | PodDisruptionBudget `minAvailable: 1`; RollingUpdate `maxUnavailable: 0` | `k8s/pdb.yaml`, `k8s/deployment.yaml` |
| Balanceo de carga | Service de Kubernetes + `DestinationRule` `LEAST_REQUEST` | `k8s/service.yaml`, `k8s/istio/destinationrule.yaml` |
| Resiliencia | Outlier detection (5 errores 5xx seguidos → réplica fuera 30 s), límites de conexiones, timeout 10 s y reintentos solo ante fallas de conexión | `k8s/istio/` |
| Cifrado entre servicios | mTLS automático de Istio (modo PERMISSIVE: Prometheus, que está fuera de la malla, sigue leyendo las métricas en texto plano; las probes del kubelet pasan por el agente del sidecar) | `k8s/istio/peerauthentication.yaml` |
| Exposición mínima | El Ingress Gateway solo expone `/peliculas` y Swagger; `/actuator` queda interno | `k8s/istio/virtualservice.yaml` |
| Pods | PSS `restricted`, sin root, sin capacidades, FS de solo lectura, seccomp `RuntimeDefault` (Istio con CNI, sin `NET_ADMIN`) | `k8s/namespace.yaml`, `k8s/deployment.yaml` |
| Imagen y dependencias | Trivy `image` y `config`, Snyk, Gitleaks; `apk upgrade` en la imagen final en cada build | jobs `imagen-docker`, `gate-snyk`, `gate-auditoria`; `Dockerfile` |
| Variables protegidas | Credenciales de MySQL aleatorias por ejecución (Secret), `SONAR_TOKEN`, `SNYK_TOKEN` y `DOCKERHUB_TOKEN` como secretos de Actions | `scripts/create-secrets.sh`, `ci.yml` |

Demostración del autoescalado en el entorno local: `./scripts/demo-autoescalado.sh 180 4` genera
carga desde dentro del clúster y muestra cada 15 s el uso de CPU y las réplicas del HPA.

### Configuración inicial (una vez)

1. **Docker Hub:** crear un token de acceso (Account settings → Personal access tokens, permiso
   Read & Write) y en GitHub (Settings → Secrets and variables → Actions) crear la variable
   `DOCKERHUB_USUARIO` y el secreto `DOCKERHUB_TOKEN`.
2. **Entorno `produccion` y gobernanza:** `./scripts/configurar-repositorio.sh` crea el entorno con
   revisor obligatorio (el usuario autenticado en `gh`, u otros con `REVISORES="usuario1 usuario2"`)
   y la regla de desplegar solo desde `main`, además del ruleset y la seguridad del repositorio.

### Justificación técnica (EFT)


Sobre la base de la EP3, cada cambio de esta entrega responde a un problema concreto.

**Pruebas dentro del contenedor.** Antes las pruebas corrían directo en el runner de GitHub Actions, con el JDK y el Maven que tuviera instalados esa máquina, mientras la imagen se construía por separado. Que pasaran ahí no aseguraba que el código se comportara igual en la imagen. Ahora las pruebas son una etapa del `Dockerfile`, sobre la imagen fijada `maven:3.9.6-eclipse-temurin-21`, así que corren igual en mi PC (`scripts/pruebas-en-contenedor.sh`) y en el pipeline. Si una prueba falla o la cobertura baja del 80 %, no se construye ni se publica nada en Docker Hub.

**Autoescalado (HPA).** En la EP3 el Deployment tenía 2 réplicas fijas. Ante un pico de carga esas dos réplicas se saturan de CPU, la latencia sube y nada agrega capacidad. Con el HPA el servicio crece de 2 a 5 réplicas cuando la CPU supera el 70 % del request, y vuelve a bajar cuando la carga se normaliza. La bajada es más lenta que la subida (1 pod por minuto tras 2 minutos estable) para no estar creando y borrando pods a cada rato. El PodDisruptionBudget (`minAvailable: 1`) y `maxUnavailable: 0` evitan que las interrupciones planificadas, como una actualización o el mantenimiento de un nodo, dejen el servicio sin réplicas. Ante una caída imprevista de un pod o de un nodo no actúan; en ese caso ayuda que el HPA mantenga un mínimo de 2 réplicas.

**Istio.** La malla agrega balanceo por menor cantidad de peticiones (`LEAST_REQUEST`), saca del balanceo a una réplica que devuelve 5 errores 5xx seguidos y cifra el tráfico entre pods con mTLS, sin tocar el código Java. El Ingress Gateway expone solo `/peliculas` y Swagger porque `/actuator` entrega información interna del servicio (salud, métricas, versión) que solo necesita Prometheus dentro del clúster; publicarlo le daría a cualquiera un mapa de la aplicación. mTLS quedó en modo PERMISSIVE porque Prometheus está fuera de la malla y lee las métricas en texto plano. Las probes del kubelet no lo impiden: Istio las redirige al agente del sidecar (puerto 15020), que no pasa por mTLS. Istio se instaló con CNI porque, sin él, el init container `istio-init` necesita `NET_ADMIN` y `NET_RAW` para configurar las reglas de red del pod, y eso no cumple PSS `restricted`. Con CNI esa configuración la hace el nodo y el namespace se mantiene en `restricted`.

**Aprobación en `produccion`.** En este repositorio cada merge a `main` dispara un despliegue. Los gates revisan pruebas, calidad y vulnerabilidades, pero no deciden si el cambio es el que se quiere liberar ni si es el momento de hacerlo. Con el entorno `produccion`, el pipeline se detiene antes de desplegar hasta que un revisor lo aprueba, y solo se permite desde `main`. Junto con el ruleset (PR obligatorio con 5 checks), ningún cambio llega a producción sin que lo revise una persona.

**Docker Hub.** La imagen se publica ahí solo si pasaron las pruebas, los gates y Trivy. Trivy bloquea las vulnerabilidades altas o críticas que ya tienen corrección (`--ignore-unfixed`). Las de severidad baja o media, o las que todavía no tienen parche, no detienen la publicación.

### Conclusiones y reflexiones individuales (EFT)


#### Conclusiones

_Pendiente: redacción del equipo._

#### Reflexión individual

Lo que más me enseñó esta etapa fue que muchas fallas del pipeline no venían de mi código. El gate de SonarCloud empezó a fallar porque el token había vencido, y lo resolví generando uno nuevo y actualizando el secreto `SONAR_TOKEN`. Después un job falló con un error 429 de Maven Central, que es un límite de solicitudes del repositorio de dependencias. Y Trivy bloqueó una imagen que antes había pasado, porque se habían publicado vulnerabilidades nuevas de Alpine. En los tres casos aprendí a leer el log completo antes de cambiar cualquier cosa.

Lo de Trivy me cambió la forma de ver la seguridad: una imagen que hoy está limpia puede dejar de estarlo mañana aunque nadie toque el código. Por eso tiene sentido escanear en cada build y tener listo el flujo de hotfix.

También me marcó aprobar mi primer despliegue con revisión obligatoria. El pipeline se detuvo esperando mi aprobación, y antes de darla tuve que revisar los resultados y qué versión iba a salir. Ahí entendí que la automatización no reemplaza la responsabilidad de quien libera una versión.



### Declaración de uso de Inteligencia Artificial (EFT)

En esta entrega usé Claude Opus 5.5 (Anthropic) como asistente de desarrollo.

**Qué generó la IA:**
- Código y pruebas del filtro por género (`GET /peliculas/genero/{genero}`) y de los dos hotfix (validación del largo de campos y `apk upgrade` en la imagen final), incluido el diagnóstico del bloqueo de Trivy.
- Etapas del `Dockerfile` (pruebas dentro del contenedor) y cambios al pipeline (`ci.yml`): publicación en Docker Hub, job `convenciones-pr` y entorno `produccion`.
- Manifiestos y scripts de Kubernetes: HPA, PodDisruptionBudget, metrics-server, Istio (Gateway, VirtualService, DestinationRule, PeerAuthentication, PodMonitor), paneles nuevos de Grafana y verificaciones del smoke test.
- Documentación técnica: `docs/estrategia-ramas.md` (excepto la sección 10), `CONTRIBUTING.md`, la sección EFT del README (excepto la justificación técnica, las conclusiones y la reflexión) y la matriz de cumplimiento.
- Mensajes de commit y descripciones de los Pull Requests.

**Qué hice yo:** apliqué cada cambio con su rama y su Pull Request (#60 a #70), revisé los resultados del pipeline, renové el token de SonarCloud, configuré Docker Hub y el entorno `produccion`, y aprobé el despliegue a producción.

**Cómo se validó:** con los checks de cada Pull Request (pruebas y cobertura ≥ 80 % dentro del contenedor, SonarCloud, Snyk, Gitleaks y Trivy), un despliegue de prueba desde `develop` en GitHub Actions (17 de 17 verificaciones) y el release aprobado en `produccion` (40 pruebas, 100 % de cobertura y 0 vulnerabilidades altas, registrado en `historial.csv`).

**Sin IA:** la justificación técnica, las conclusiones, la reflexión individual y la elección del modelo de ramas (sección 10 de `docs/estrategia-ramas.md`). La IA solo revisó su exactitud técnica.

La redacción de esta declaración también la propuso la IA, a partir de lo realizado, y yo la revisé.

**Referencia:** Anthropic. (2026). *Claude Opus 5.5* (versión del 10 de diciembre) [Modelo de lenguaje de gran tamaño]. https://claude.ai

---

## Evaluación Parcial 3: Observabilidad y entornos reales

### 1. Arquitectura

**Pipeline** (`.github/workflows/ci.yml`): cada gate termina con exit code distinto de 0 si no se
cumple su umbral, y los jobs que dependen de él no se ejecutan.

```mermaid
flowchart LR
    PR["Pull Request / push"] --> C["convenciones-pr<br/>rama, destino y título (solo PR)"]
    PR --> T["gate-tests-cobertura<br/>docker build --target pruebas<br/>JUnit + JaCoCo ≥ 80 % en el contenedor"]
    T --> S["gate-sonarcloud<br/>Quality Gate"]
    T --> K["gate-snyk<br/>0 high/critical"]
    T --> A["gate-auditoria<br/>Gitleaks + Trivy config"]
    S --> I["imagen-docker<br/>build + Trivy image<br/>→ GHCR y Docker Hub"]
    K --> I
    A --> I
    I --> D{"push a main o<br/>ejecución manual"}
    D -->|sí| AP["entorno produccion<br/>aprobación de un revisor"]
    AP --> K8["despliegue-k8s<br/>kind + Istio: stable → nueva versión → smoke test"]
    K8 -->|verificaciones OK| P["promoción a :stable<br/>+ historial.csv"]
    K8 -->|falla| R["rollback a stable<br/>la versión no se promueve"]
    P --> RA["reporte-auditoria"]
    R --> RA
```

**Entorno de ejecución** (Kubernetes con kind, el mismo en el PC y en el runner del pipeline):

```mermaid
flowchart TB
    subgraph kind["Clúster kind 'ep3'"]
        subgraph nsi["namespace istio-ingress"]
            GW["Ingress Gateway<br/>(Envoy)"]
        end
        subgraph ns1["namespace peliculas · PSS 'restricted' · istio-injection"]
            APP["Deployment peliculas<br/>HPA 2–5 réplicas · sidecar istio-proxy<br/>/actuator/prometheus · logs JSON (ECS)"]
            DB[("StatefulSet mysql-0<br/>+ sidecar mysqld-exporter<br/>(fuera de la malla)")]
        end
        subgraph nss["namespaces istio-system y kube-system"]
            ISTIOD["istiod + istio-cni"]
            MS["metrics-server"]
        end
        subgraph ns2["namespace monitoring"]
            PROM["Prometheus<br/>+ PrometheusRule"]
            GRAF["Grafana<br/>dashboard EP3"]
            LOKI["Loki"]
            ALLOY["Alloy"]
            PG["Pushgateway"]
        end
    end
    USR["Cliente"] -->|"/peliculas"| GW
    GW -->|"mTLS · LEAST_REQUEST"| APP
    APP --> DB
    ISTIOD -.->|"config y certificados"| APP
    MS -.->|"CPU para el HPA"| APP
    PROM -->|"ServiceMonitor 15 s"| APP
    PROM -->|"PodMonitor Envoy"| GW
    PROM -->|"ServiceMonitor 30 s"| DB
    PROM --> PG
    ALLOY -->|"logs de los pods"| LOKI
    GRAF --> PROM
    GRAF --> LOKI
    CI["Pipeline CI/CD"] -->|"métricas ci_*"| PG
```

### 2. Herramientas por etapa

| Etapa | Herramienta | Versión | Configuración |
|---|---|---|---|
| Build y pruebas | Maven, JUnit 5, Mockito, H2, ejecutados en el contenedor `maven:3.9.6-eclipse-temurin-21` | Maven 3.9, Java 21 | `pom.xml`, `Dockerfile` (etapa `pruebas`) |
| Cobertura | JaCoCo | 0.8.16 | `pom.xml` (`cobertura.minima` = 0.80) |
| SAST | SonarCloud (scanner Maven) | — | `pom.xml` (`sonar.*`), job `gate-sonarcloud` |
| SCA | Snyk CLI | 1.x | `.snyk`, job `gate-snyk` |
| Secretos | Gitleaks + secret scanning / push protection de GitHub | 8.30.1 | job `gate-auditoria` |
| Configuración IaC | Trivy `config` | 0.69.3 | `.trivyignore.yaml`, job `gate-auditoria` |
| Imagen | Docker multi-stage + Trivy `image` | Trivy 0.69.3 | `Dockerfile`, job `imagen-docker` |
| Registro | GitHub Container Registry (despliegue) y Docker Hub | — | `ghcr.io/daniloko12/devops_007d_ols`, `docker.io/<DOCKERHUB_USUARIO>/peliculas` |
| Orquestación | Kubernetes (kind) + Kustomize | — | `k8s/`, `monitoring/kind-config.yaml` |
| Autoescalado | HorizontalPodAutoscaler + metrics-server | chart 3.14.0 | `k8s/hpa.yaml`, `monitoring/metrics-server-values.yaml` |
| Malla de servicios | Istio (sidecar + CNI, Ingress Gateway) | 1.32.1 | `k8s/istio/`, `scripts/install-istio.sh`, `monitoring/istio*-values.yaml` |
| Aprobación de despliegues | GitHub Environment `produccion` | — | `ci.yml` (`environment`), `scripts/configurar-repositorio.sh` |
| Métricas | Spring Boot Actuator + Micrometer + Prometheus | kube-prometheus-stack 93.6.0 | `application.properties`, `k8s/servicemonitor.yaml` |
| Logs | Logs estructurados ECS + Alloy + Loki | Loki 21.4.2 · Alloy 1.16.0 (charts) | `application-k8s.properties`, `monitoring/alloy-values.yaml` |
| Trazas | Micrometer Tracing (Brave) | — | `traceId`/`spanId` en cada log |
| Alertas | PrometheusRule | — | `k8s/prometheusrule.yaml` |
| Dashboards | Grafana (provisionado por sidecar) | — | `k8s/dashboards/peliculas-overview.json` |
| Métricas del pipeline | Pushgateway + `historial.csv` | Pushgateway 3.11.2 (chart) | `scripts/metricas-ci.py`, rama `metrics-history` |
| Gobernanza | Ruleset de GitHub, Dependabot, convenciones de ramas y commits | — | `.github/rulesets/proteccion-ramas.json`, `.github/dependabot.yml`, `docs/estrategia-ramas.md` |

Las versiones de los charts de Helm están fijadas en `monitoring/versions.env` y la imagen de MySQL
por digest en `k8s/mysql.yaml`, para que el PC y el pipeline instalen exactamente lo mismo.

### 3. Gates de calidad y seguridad

| # | Gate (job) | Umbral | Si no se cumple |
|---|---|---|---|
| 1 | `gate-tests-cobertura` (dentro del contenedor) | 0 tests fallidos | Exit 1, no corre ningún job posterior |
| 2 | `gate-tests-cobertura` (JaCoCo, dentro del contenedor) | Líneas y ramas ≥ 80 % | Exit 1, no corre ningún job posterior |
| 3 | `gate-sonarcloud` | Quality Gate aprobado (`sonar.qualitygate.wait=true`) | Exit 1, no se construye la imagen |
| 4 | `gate-snyk` | 0 vulnerabilidades high/critical | Exit 1 (o 2 si el escáner falla), no se construye la imagen |
| 5 | `gate-auditoria` (Gitleaks) | 0 secretos en los commits del cambio | Exit 1, no se construye la imagen |
| 6 | `gate-auditoria` (Trivy config) | 0 HIGH/CRITICAL en Dockerfile y manifiestos | Exit 1, no se construye la imagen |
| 7 | `imagen-docker` (Trivy image) | 0 HIGH/CRITICAL con corrección disponible | Exit 1, la imagen no se publica |
| 8 | `despliegue-k8s` (`smoke-test.sh`) | Aprobación del entorno `produccion`, rollout completo y 17 verificaciones | Sin aprobación no se despliega; si falla: rollback a `stable`, la versión no se promueve, exit 1 |

- El plan Free de SonarCloud solo analiza `main` y los PR hacia `main`; en `develop` el gate se informa como "no aplica".
- Los resultados de Snyk, Gitleaks y Trivy se publican en la pestaña **Security** (SARIF).
- Las excepciones aceptadas tienen justificación y vencimiento en `.snyk` y `.trivyignore.yaml`.
- El detalle por control (evidencia, retención y referencias ISO/IEC 27001:2022) está en [docs/cumplimiento.md](docs/cumplimiento.md).

**Protección de ramas** (ruleset `proteccion-main-develop`, aplicado con `scripts/configurar-repositorio.sh`):
`main` y `develop` solo aceptan cambios por Pull Request con los gates 1 a 7 como checks obligatorios,
sin force-push, sin borrado y sin excepciones para administradores. El job `reporte-auditoria`
verifica en cada ejecución que la protección siga activa (control 9 del reporte).

### 4. Despliegue en Kubernetes

| Recurso | Archivo | Configuración relevante |
|---|---|---|
| Namespace | `k8s/namespace.yaml` | Pod Security Standards `restricted` (enforce, warn, audit), `istio-injection: enabled` |
| App | `k8s/deployment.yaml` | Réplicas controladas por el HPA (2 a 5), RollingUpdate `maxUnavailable: 0` / `maxSurge: 1`, `progressDeadlineSeconds: 180`, startup/liveness/readiness en `/actuator/health/*`, usuario no root, sistema de archivos de solo lectura, requests 250m/384Mi, límites 1 CPU/768Mi |
| Base de datos | `k8s/mysql.yaml` | StatefulSet con PVC de 1 Gi, usuario `mysql` (UID 999), credenciales desde el Secret `mysql-credentials`, sidecar `mysqld-exporter` con usuario de solo lectura |
| Métricas | `k8s/servicemonitor.yaml` | App cada 15 s, MySQL cada 30 s |
| Autoescalado | `k8s/hpa.yaml`, `k8s/pdb.yaml` | HPA 2–5 réplicas por CPU (70 % del request), PDB `minAvailable: 1` |
| Malla de servicios | `k8s/istio/` | Gateway, VirtualService (solo `/peliculas` y Swagger), DestinationRule (LEAST_REQUEST, circuit breaker, outlier detection), PeerAuthentication, PodMonitor de Envoy |
| Alertas | `k8s/prometheusrule.yaml` | 9 reglas (sección 6) |
| Dashboard | `k8s/dashboards/` | ConfigMap con la etiqueta `grafana_dashboard: "1"` |
| Configuración | `k8s/kustomization.yaml` | ConfigMaps generados con hash (un cambio de configuración reinicia los pods) |

**Secuencia de despliegue en el pipeline** (`despliegue-k8s`, solo en push a `main` o ejecución manual):

0. Espera la aprobación de un revisor del entorno `produccion` (solo se permite desde `main`).
1. Crea el clúster kind, instala el stack de monitoreo y metrics-server (`install-monitoring.sh`) e Istio (`install-istio.sh`).
2. Crea credenciales aleatorias para la base de datos (`create-secrets.sh`); nunca aparecen en los logs.
3. Despliega la imagen `stable` vigente (`desplegar.sh`), que representa la versión en producción.
4. Despliega la imagen nueva `sha-<commit>` y ejecuta `smoke-test.sh` (17 verificaciones):
   códigos HTTP 200/404/400 (incluidas la búsqueda por título y el filtro por género), métrica `app_build_version`,
   réplicas leídas por Prometheus, `mysql_up`, Pushgateway, líneas de log en Loki, HPA con métricas de CPU,
   sidecar de Istio, API por el Ingress Gateway, `/actuator` no expuesto y métricas de Istio en Prometheus.
5. Si todo pasa: promueve la imagen a `:stable`, envía las métricas al Pushgateway y agrega una fila a `historial.csv`.
6. Si algo falla: `kubectl rollout undo` vuelve a `stable`, se verifica de nuevo y la versión no se promueve.

Cada revisión queda registrada con la imagen que trae (`kubectl rollout history`, anotación `change-cause`).
La ejecución manual con `simular_falla_despliegue = true` despliega la versión apuntando a una base de
datos inexistente para comprobar el rollback.

### 5. Observabilidad

| Señal | Origen | Destino | Cómo consultarla |
|---|---|---|---|
| Métricas HTTP | Micrometer (`http_server_requests_seconds_*`, con histograma) | Prometheus | Dashboard, fila "Tráfico y errores HTTP" |
| Métricas JVM y de recursos | Micrometer, cAdvisor, kube-state-metrics | Prometheus | Fila "Recursos: CPU y memoria" |
| Métricas de negocio | Contador `peliculas_operaciones_total{operacion}` | Prometheus | Panel "Operaciones de negocio" |
| Versión desplegada | Gauge `app_build_version{version, commit}` | Prometheus | Panel "Versión en producción" |
| Base de datos | `mysqld-exporter` (`mysql_up`, conexiones, consultas) | Prometheus | Paneles "Base de datos MySQL" y "MySQL: …" |
| Logs | JSON ECS por consola (perfil `k8s`), con `traceId`/`spanId` | Alloy → Loki | Fila "Logs (Loki)", filtro por `traceId` o texto |
| Tráfico de la malla | Sidecars Envoy de Istio (`istio_requests_total`, `istio_request_duration_milliseconds`) | Prometheus (PodMonitor) | Fila "Malla de servicios (Istio)" |
| Logs de acceso de red | Envoy (JSON por la salida del contenedor `istio-proxy`) | Alloy → Loki | Explore en Grafana: `{namespace="peliculas", container="istio-proxy"}` |
| Autoescalado | kube-state-metrics (`kube_horizontalpodautoscaler_*`) y cAdvisor | Prometheus | Fila "Escalabilidad: autoescalado (HPA)" |
| Pipeline | `scripts/metricas-ci.py` (`ci_*`) | Pushgateway → Prometheus | Fila "CI/CD" |
| Historial del pipeline | `scripts/registrar-historial.sh` | `historial.csv` en la rama `metrics-history` | GitHub o cualquier planilla |

**Dashboard "EP3 · Microservicio Películas"** (carpeta "EP3 Peliculas" en Grafana):

| Fila | Paneles |
|---|---|
| Disponibilidad y versión desplegada | Réplicas respondiendo, disponibilidad en el rango, MySQL, alertas activas, versión en producción |
| Tráfico y errores HTTP | Peticiones/s por endpoint, respuestas por código, tasa de error 5xx y 4xx, latencia p50/p95/p99, operaciones de negocio |
| Recursos: CPU y memoria | CPU y memoria por pod vs. límite, heap de la JVM, reinicios, conexiones y consultas de MySQL |
| Escalabilidad: autoescalado (HPA) | Réplicas actuales, deseadas, mínimo y máximo; CPU por pod vs. objetivo del HPA |
| Malla de servicios (Istio) | Peticiones/s por código y origen, latencia p50/p95 medida por Envoy, % de tráfico con mTLS, tasa de error 5xx |
| CI/CD: métricas del pipeline | Cobertura de líneas y ramas, tests ejecutados/fallidos, duración del build, tiempo de despliegue, vulnerabilidades high/critical, última ejecución |
| Logs (Loki) | Líneas por nivel, errores y advertencias, búsqueda libre |

El clúster del pipeline se elimina al terminar cada ejecución, así que el registro permanente de las
métricas del pipeline es `historial.csv`. En el entorno local, `scripts/push-metricas-ci.sh` envía las
métricas del último `mvnw clean verify` al Pushgateway para verlas en la fila CI/CD.

### 6. Métricas, umbrales y acciones automáticas

| Métrica / señal | Umbral | Acción automática | Dónde |
|---|---|---|---|
| Tests fallidos | > 0 | El pipeline se detiene; no se construye la imagen | `gate-tests-cobertura` |
| Cobertura de líneas o ramas | < 80 % | El build falla (`jacoco:check`) | `gate-tests-cobertura` |
| Quality Gate de SonarCloud | Fallido | Bloquea la imagen y el despliegue | `gate-sonarcloud` |
| Vulnerabilidades high/critical en dependencias | > 0 | Bloquea la imagen y el despliegue | `gate-snyk` |
| Secretos en el código | > 0 | Bloquea el PR (y GitHub rechaza el push si reconoce el secreto) | `gate-auditoria`, push protection |
| Configuración HIGH/CRITICAL | > 0 | Bloquea la imagen | `gate-auditoria` |
| Vulnerabilidades HIGH/CRITICAL con corrección en la imagen | > 0 | La imagen no se publica | `imagen-docker` |
| Rollout sin progreso | 180 s (`progressDeadlineSeconds`) | Rollback a `stable` | `despliegue-k8s` |
| Verificaciones post-despliegue | Cualquier falla | Rollback a `stable`; la versión no se promueve | `smoke-test.sh` |
| Réplicas respondiendo (`up`) | Ninguna durante 1 min | Alerta `PeliculasSinReplicasDisponibles` (critical) | PrometheusRule |
| Réplica caída | `up == 0` durante 2 min | Alerta `PeliculasReplicaCaida` (warning) | PrometheusRule |
| `mysql_up` | 0 o ausente durante 1 min | Alerta `MySQLCaido` (critical) | PrometheusRule |
| Tasa de error 5xx (sin `/actuator`) | > 5 % durante 5 min | Alerta `PeliculasTasaErrores5xxAlta` (critical) | PrometheusRule |
| Latencia p95 (sin `/actuator`) | > 1 s durante 5 min | Alerta `PeliculasLatenciaP95Alta` (warning) | PrometheusRule |
| Reinicios de contenedores | > 2 en 15 min | Alerta `PeliculasReiniciosFrecuentes` (warning) | PrometheusRule |
| Memoria del pod / límite | > 90 % durante 5 min | Alerta `PeliculasMemoriaCercaDelLimite` (warning) | PrometheusRule |
| CPU del pod / límite | > 80 % durante 10 min | Alerta `PeliculasCPUCercaDelLimite` (warning) | PrometheusRule |
| CPU del contenedor / request | > 70 % en promedio | El HPA agrega réplicas (hasta 5); bajo el objetivo las retira | `k8s/hpa.yaml` |
| Réplicas del HPA en el máximo | Durante 10 min | Alerta `PeliculasAutoescaladoEnElMaximo` (warning) | PrometheusRule |
| Errores 5xx de una réplica | 5 seguidos | Istio la saca del balanceo por 30 s (outlier detection) | `k8s/istio/destinationrule.yaml` |
| Liveness / readiness | Falla de la probe | Kubernetes reinicia el contenedor / lo saca del Service | `k8s/deployment.yaml` |

Las alertas activas se ven en Prometheus (`/alerts`) y en el panel "Alertas activas" del dashboard.

### 7. Ejecución local

**Requisitos:** Docker, kind, kubectl, Helm, OpenSSL, Python 3 y curl (unos 8 GB de RAM libres para Docker). Para las pruebas: Java 21
(el proyecto incluye Maven Wrapper).

```bash
# Entorno completo: clúster kind + monitoreo + imagen + MySQL + app + verificación
./scripts/local-up.sh

# Accesos (dejar corriendo en otra terminal)
./scripts/port-forward.sh
#   App (Swagger): http://localhost:8080/swagger-ui.html
#   App por Istio: http://localhost:8081/peliculas   (Ingress Gateway)
#   Grafana:       http://localhost:3000   (usuario admin, la clave la imprime el script)
#   Prometheus:    http://localhost:9090/targets   ·   alertas: /alerts

# Tráfico de prueba para poblar el dashboard (200, 201, 204, 400 y 404), por el Ingress Gateway
./scripts/generar-trafico.sh 120

# Pruebas y cobertura dentro de un contenedor (igual que el gate 1 del pipeline)
./scripts/pruebas-en-contenedor.sh

# Demostración del autoescalado: carga durante 180 s con 4 generadores
./scripts/demo-autoescalado.sh 180 4

# Pruebas + cobertura, y envío de esas métricas a la fila CI/CD del dashboard
(cd peliculas/peliculas/peliculas && ./mvnw clean verify)
./scripts/push-metricas-ci.sh

# Eliminar todo el entorno local
./scripts/local-down.sh
```

Con Docker Compose (sin Kubernetes ni monitoreo), desde la raíz del repositorio:
`cp .env.example .env`, completar las claves y ejecutar `docker compose up --build`.

### 8. Evidencia

| Evidencia | Ubicación |
|---|---|
| Ejecuciones del pipeline y reporte de auditoría de cada una | [Actions](https://github.com/Daniloko12/devops_007d_ols/actions/workflows/ci.yml) (resumen del run y artefacto `reporte-auditoria-<n>`) |
| Estado del clúster, logs y `rollout history` de cada despliegue | Artefacto `evidencia-despliegue` de cada run |
| Imágenes publicadas y versión en producción | [GHCR](https://github.com/Daniloko12/devops_007d_ols/pkgs/container/devops_007d_ols) (tags `sha-<commit>` y `stable`) y Docker Hub (`<DOCKERHUB_USUARIO>/peliculas`) |
| Aprobaciones de despliegue | [Deployments](https://github.com/Daniloko12/devops_007d_ols/deployments) (entorno `produccion`) |
| Flujo de ramas (feature y hotfix) | [Pull requests](https://github.com/Daniloko12/devops_007d_ols/pulls?q=is%3Apr) · [docs/estrategia-ramas.md](docs/estrategia-ramas.md) |
| Historial de métricas del pipeline | [`historial.csv`](https://github.com/Daniloko12/devops_007d_ols/blob/metrics-history/historial.csv) |
| Hallazgos de seguridad | Pestaña [Security](https://github.com/Daniloko12/devops_007d_ols/security) |
| Análisis estático | [SonarCloud](https://sonarcloud.io/project/overview?id=Daniloko12_devops_007d_ols2) |
| Reglas de protección vigentes | [Rules](https://github.com/Daniloko12/devops_007d_ols/rules) |
| Política de seguridad y matriz de cumplimiento | [SECURITY.md](SECURITY.md) · [docs/cumplimiento.md](docs/cumplimiento.md) |

### 9. Estructura del repositorio

```text
.github/
  workflows/ci.yml                 pipeline CI/CD (gates, imagen, despliegue, auditoría)
  rulesets/proteccion-ramas.json   protección de main y develop
  dependabot.yml                   actualizaciones de dependencias, acciones e imágenes
  pull_request_template.md         checklist de cada PR
peliculas/peliculas/peliculas/     microservicio Spring Boot (código, pruebas, pom.xml)
Dockerfile                         multi-stage: pruebas en contenedor + imagen final no root
docker-compose.yml · .env.example  ejecución con Docker Compose (sin Kubernetes)
k8s/                               manifiestos de Kubernetes (Kustomize), HPA, PDB, alertas y dashboard
k8s/istio/                         Gateway, VirtualService, DestinationRule, mTLS y métricas de Istio
monitoring/                        clúster kind, versiones fijadas y valores de Helm (monitoreo, metrics-server, Istio)
scripts/                           entorno local, despliegue, verificación, métricas y auditoría
docs/cumplimiento.md               matriz de cumplimiento y registro de excepciones
docs/estrategia-ramas.md           ramas, commits, Pull Requests y versionado
CONTRIBUTING.md                    resumen de las reglas de trabajo
SECURITY.md                        política de seguridad
.snyk · .trivyignore.yaml          excepciones documentadas con vencimiento
```

### 10. Justificación técnica de las decisiones
Para esta tercera evaluación decidí llevar el microservicio de películas de un entorno local con Docker Compose a un entorno orquestado con Kubernetes (`kind`) y observabilidad completa, manteniendo la misma base de Java 21, Spring Boot y MySQL.

Elegí `kind` junto con Kustomize porque me permite levantar el mismo clúster de Kubernetes tanto en mi equipo como en el runner del pipeline, con configuraciones ordenadas y variables separadas para evitar tener que editar archivos a mano cada vez que cambio algo. También fijé las versiones de los charts de Helm y el digest de MySQL para que el entorno sea repetible y no cambie solo por una actualización inesperada.

En la parte de calidad y seguridad, subí la exigencia respecto a la EP2: no solo se corren las pruebas y los análisis de SonarCloud y Snyk, sino que agregué cobertura mínima del 80% con JaCoCo, escaneo de secretos con Gitleaks, revisión de configuración/imágenes con Trivy y protección de ramas en GitHub (`main` y `develop`). Si algo falla o queda bajo el umbral, el pipeline corta ahí mismo y no deja pasar el cambio.

Para el despliegue en Kubernetes configuré dos réplicas con estrategia `RollingUpdate`, sondas de salud (`/actuator/health/*`), usuario no root y `smoke-test.sh` después de desplegar. Si el despliegue falla o las verificaciones no pasan, se hace `rollback` automático a `:stable` para no dejar una versión rota activa. Y para la observabilidad, junté métricas con Prometheus y Grafana, logs estructurados con `traceId`/`spanId` enviados por Alloy hacia Loki, reglas de alerta (`PrometheusRule`) y el registro de métricas del pipeline en `Pushgateway` y `historial.csv` (en la rama `metrics-history`), ya que el clúster del pipeline se destruye al terminar cada corrida.

### 11. Conclusiones
Al unir el pipeline CI/CD, los controles de seguridad, el despliegue en Kubernetes y el stack de observabilidad, el microservicio de películas queda mucho más protegido y fácil de revisar cuando ocurre algún problema. Ya no depende solo de que la compilación o las pruebas pasen en un momento puntual, sino que existen filtros automáticos antes de construir y publicar la imagen, y verificaciones después de desplegar.

Contar con métricas de HTTP, JVM, base de datos, alertas y logs centralizados en Grafana y Loki permite ver cómo se comporta el servicio y qué pasa cuando hay errores o se simula una falla de despliegue. En conjunto, el proyecto pasa de ser solo una API funcional con un pipeline básico a un flujo de trabajo más completo y cercano a lo que se exige en entornos reales de DevOps.

### 12. Reflexión individual
En lo personal, pasar de Docker Compose a Kubernetes con observabilidad completa fue lo que más me exigió en esta evaluación. Al principio me costó harto entender cómo encajaban todas las piezas juntas: el clúster en `kind`, los manifiestos de Kubernetes, Prometheus, Grafana, Alloy, Loki y el envío de métricas del pipeline.

Cuando aparecían errores en el pipeline o en los pods, tuve que ir revisando paso a paso los logs, las sondas, las reglas de protección y los scripts para cachar qué estaba fallando. Aunque al comienzo se veía gigante y enredado, ir probándolo y viendo las métricas, alertas y logs funcionando en el dashboard me ayudó a entender mucho mejor cómo se monitorea y protege un servicio en la práctica.

### 13. Declaración de uso de Inteligencia Artificial
En cumplimiento de las indicaciones de uso ético de Inteligencia Artificial de la asignatura, Claude generó el código Java y sus pruebas, el pom.xml, el Dockerfile, los manifiestos de Kubernetes, los valores de Helm, los scripts, el pipeline ci.yml y el dashboard de Grafana, y redactó la documentación técnica (secciones 1 a 9 de este README, SECURITY.md, docs/cumplimiento.md y la plantilla de PR).
También diagnosticó las fallas del pipeline a partir de los logs. Todas las configuraciones, pruebas, evidencias y decisiones del proyecto fueron revisadas y validadas por mí.

**Referencias**

Anthropic. (2026). *Claude* (versión Opus 5.5) [Modelo de lenguaje de gran tamaño]. https://claude.ai

---

## Documentación de evaluaciones anteriores (EP1 y EP2)

*** Documentacion del Microservicio - Proyecto DevOps EP1 ***

*** Descripcion del Proyecto ***
Aqui dejo el microservicio base que ocupe para la Evaluacion Parcial 1. Esta hecho en Java 21, utilizando el patron Controller-Service-Repository. Ocupe esta estructura porque me facilita harto separar las responsabilidades del codigo y mantener todo higienico y ordenado.

*** Estrategia de Ramas: Por que ocupe GitFlow?  *** 
Elegi GitFlow principalmente porque me permite trabajar de forma super ordenada y segura. Me facilito mucho la vida poder separar lo que esta listo para produccion (en la rama `main`) del codigo en el que estoy trabajando dia a dia (en la rama `develop`).
 Para cosas nuevas: Cuando tuve que agregar herramientas o configuraciones, simplemente saque ramas `feature/` desde `develop`. Esto me permitio avanzar sin miedo a romper el codigo principal.
 
 Para emergencias: Si llega a fallar algo critico en produccion, esta estrategia me permite sacar una rama `hotfix/` directamente desde `main`, arreglarlo rapido y subirlo sin enredarme con el desarrollo que esta a medias.

*** Trazabilidad y Flujo Colaborativo ***
Para mantener el repositorio limpio y sin basura, segui la convencion de mensajes de commit (usando etiquetas como feat:, fix:, docs:, chore:, ci:). Esto me permitio tener un historial clarito donde se entiende perfecto que hice en cada paso. Ademas, simule el trabajo colaborativo integrando los cambios siempre mediante Pull Requests hacia `develop`, asegurando que el codigo pase por una revision antes del merge.

*** Automatizacion Continua (CI/CD) ***
Configure GitHub Actions creando un archivo `ci.yml`. Ocupe esta herramienta porque me automatiza la verificacion del codigo. Cada vez que tiro un push a `develop` o armo un Pull Request a `main`, el pipeline de GitHub compila el microservicio en la nube por mi cuenta. Me permite estar cien por ciento seguro de que no estoy subiendo codigo roto a produccion.

*** Declaracion de uso de Inteligencia Artificial (IA) ***
Para el desarrollo de este encargo, utilice Inteligencia Artificial (Gemini) como apoyo. Especificamente, ocupe la IA para que me guiara con descripciones y el paso a paso de los comandos de Git en la terminal, ya que acordarme de la sintaxis exacta de los comandos y de como conectar el repositorio fue lo que me costo un poco mas de lo normal. Todo el analisis de la arquitectura, revision del codigo y ejecucion fue validado por mi.


*** Trazabilidad y Calidad del Pipeline ***

Para garantizar la estabilidad y fiabilidad en cada despliegue, el ciclo de vida del microservicio esta automatizado mediante GitHub Actions (`ci.yml`). El pipeline consta de las siguientes etapas:
  **Construccion, Pruebas Automatizadas y Reporte HTML:** Se compila el codigo utilizando Maven y JDK 21, ejecutando automaticamente las pruebas para asegurar que los nuevos cambios no rompan la logica de negocio y haciendo que el job falle de inmediato si alguna prueba falla. Para que los tests corran en la nube sin depender de una base de datos MySQL local, ocupe `@WebMvcTest` con `@MockitoBean` en `PeliculaControllerTest` para aislar el controlador[cite: 1], e inyecte directamente las propiedades de una base de datos en memoria **H2** en `PeliculasApplicationTests`[cite: 1]. Ademas, configure el plugin de Surefire para generar el reporte de pruebas en formato HTML y subirlo automaticamente como un artefacto descargable (`upload-artifact`) desde GitHub Actions[cite: 2].

  **Analisis de Seguridad Estatico (SAST) y Escaneo de Dependencias (SCA):** Se integra **SonarCloud** para escanear el codigo fuente en busqueda de vulnerabilidades, *security hotspots* y *code smells* pasando por el Quality Gate[cite: 5]. Ademas, integre **Snyk** dentro del pipeline para analizar el archivo `pom.xml`[cite: 1] y detectar vulnerabilidades de seguridad en las librerias del proyecto. Adicionalmente, **Dependabot** alerta sobre dependencias y acciones desactualizadas[cite: 1, 6].

  **Contenerizacion:** Se utiliza un `Dockerfile` multi-etapa (multi-stage build) para empaquetar el microservicio de manera reproducible y generar una imagen optimizada.
  **Despliegue y Registro:** Tras pasar las pruebas y los analisis de seguridad, la imagen Docker se construye y sube automaticamente al GitHub Container Registry (GHCR).

***Orquestacion***
La orquestacion local se maneja mediante un archivo `docker-compose.yml`[cite: 1], el cual levanta el microservicio y el contenedor de la base de datos MySQL funcionando en conjunto. Para dejarlo bien configurado, saque las credenciales a un archivo `.env` por seguridad[cite: 1], agregue volumenes (`volumes`) para que los datos de MySQL persistan si se apaga el contenedor, e implemente un `healthcheck` combinado con `depends_on` para asegurar que el microservicio espere a que la base de datos este cien por ciento lista antes de arrancar.

---
*** Conclusiones y Reflexiones Personales ***


**Reflexion **
En lo personal, lo que mas me hizo pensar en esta evaluacion fue configurar bien GitHub Actions y lograr que las pruebas pasaran en la nube. Al principio el pipeline no me arrancaba cuando subia cambios a la rama main, asi que tuve que meterme a editar el archivo `ci.yml` a mano para arreglar los triggers. Despues, cuando habilite las pruebas, el pipeline se caia porque seguia buscando el dialecto de MySQL, asi que aprender a inyectar H2 directo en la clase de prueba y rescatar la carpeta `target` para descargar el reporte HTML me ayudo mucho a entender como funcionan los entornos aislados. Tambien aprendi harto sobre seguridad: en vez de dejar credenciales tiradas en el codigo, entendi como usar el archivo `.env` en local[cite: 1] y los Secrets de GitHub para guardar los tokens de SonarCloud y Snyk de forma segura. Al final, me di cuenta de que manejar Git directamente desde la interfaz de Visual Studio Code es mucho mas comodo y te salva de los tipicos errores por teclear mal en la terminal[cite: 1].

** Conclusion Final **
En resumen, sacar adelante este proyecto me sirvio harto para entender como se trabaja realmente en el mundo DevOps. Al principio costo un poco armar todo el puzzle entre GitHub, las pruebas con H2, SonarCloud, Snyk y Docker Compose[cite: 1, 5], pero una vez que el pipeline quedo en verde, me di cuenta del tremendo alivio que es tener todo automatizado. Ya no hay que estar probando a mano ni adivinando si el codigo va a fallar al subirlo. Aplicar GitFlow junto con estas herramientas de integracion continua, pruebas y seguridad me deja una base super solida para no romper la produccion y trabajar de forma mucho mas profesional de aqui en adelante[cite: 3].