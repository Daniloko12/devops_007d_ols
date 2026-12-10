# =============================================================================
# Imagen del microservicio peliculas (multi-stage)
#
#   dependencias ─┬─ pruebas ── reportes-pruebas   (docker build --target reportes-pruebas)
#                 └─ builder ── imagen final        (docker build, etapa por defecto)
#
# - "pruebas" ejecuta las pruebas unitarias y de integración (H2) y la verificación
#   de cobertura de JaCoCo DENTRO de un contenedor, con el mismo JDK y Maven que
#   compilan la imagen. El pipeline la usa en el gate 1 (gate-tests-cobertura).
# - La imagen final no depende de "pruebas": un "docker build" normal no las ejecuta
#   y en la imagen solo queda el JRE y el .jar (sin Maven, sin código fuente).
# =============================================================================

# ---------- Etapa 1: dependencias y código fuente ----------
FROM maven:3.9.6-eclipse-temurin-21 AS dependencias
WORKDIR /app
COPY pom.xml .
# Descarga dependencias en una capa propia (se reutiliza si el pom.xml no cambia)
RUN mvn -B -q dependency:go-offline
COPY lombok.config .
COPY src ./src

# ---------- Etapa 2: pruebas dentro del contenedor ----------
# mvn verify = compilar + pruebas + reporte y verificación de cobertura (mínimo 80 %).
# El código de salida se guarda en target/estado-pruebas en vez de cortar el build:
# así los reportes se exportan siempre (también cuando una prueba falla) y el
# pipeline decide con ese código si el gate pasa o falla.
FROM dependencias AS pruebas
RUN mkdir -p target/surefire-reports target/site \
    && { mvn -B -ntp verify; echo $? > target/estado-pruebas; }

# ---------- Etapa 3: solo los reportes (se exportan con --output) ----------
FROM scratch AS reportes-pruebas
COPY --from=pruebas /app/target/estado-pruebas /
COPY --from=pruebas /app/target/surefire-reports/ /surefire-reports/
COPY --from=pruebas /app/target/site/ /site/

# ---------- Etapa 4: compilación del .jar ----------
FROM dependencias AS builder
# Las pruebas ya se ejecutaron en la etapa "pruebas" (gate 1 del pipeline)
RUN mvn -B -q package -DskipTests -Djacoco.skip=true

# ---------- Etapa 5: imagen final (solo JRE) ----------
FROM eclipse-temurin:21-jre-alpine

# SHA del commit, entregado por el pipeline con --build-arg GIT_COMMIT=<sha>
ARG GIT_COMMIT=local
LABEL org.opencontainers.image.title="peliculas" \
      org.opencontainers.image.source="https://github.com/Daniloko12/devops_007d_ols" \
      org.opencontainers.image.revision="${GIT_COMMIT}"

# Parches de seguridad del sistema base: instala las versiones corregidas de los paquetes
# de Alpine (OpenSSL, BusyBox, SQLite, ...) aunque la imagen eclipse-temurin todavía no se
# haya reconstruido con ellas. Va después de ARG GIT_COMMIT: Docker usa el ARG como variable
# de entorno de este RUN, así que se vuelve a ejecutar en cada commit (no queda en caché).
# Usuario sin privilegios con UID numérico (Kubernetes puede verificar runAsNonRoot)
RUN apk upgrade --no-cache \
    && addgroup -S -g 10001 app && adduser -S -u 10001 -G app app
WORKDIR /app
COPY --from=builder --chown=10001:10001 /app/target/*.jar app.jar
USER 10001

# APP_COMMIT se publica en /actuator/info y en la métrica app_build_version.
# MaxRAMPercentage: la JVM usa como máximo el 75 % del límite de memoria del contenedor.
ENV APP_COMMIT=${GIT_COMMIT} \
    JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75.0 -XX:+ExitOnOutOfMemoryError"

EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
