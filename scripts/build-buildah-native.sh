#!/usr/bin/env bash
# =============================================================================
# build-buildah-native.sh
# =============================================================================
# Construction d'une image OCI en mode NATIF Buildah, c'est-à-dire
# SANS Containerfile : chaque layer est créé par une commande explicite
# (buildah from, buildah run, buildah copy, buildah config, buildah commit).
#
# Objectif pédagogique : démontrer l'approche "scriptable" de Buildah,
# qui n'a pas d'équivalent direct côté Docker (Docker exige un Dockerfile).
#
# Le résultat doit être strictement équivalent au build via Containerfile.
# On le vérifie en comparant les deux images avec `buildah images` et `dive`.
#
# Service par défaut : api-gateway. Adapter les variables en tête pour
# builder un autre service.
#
# Usage :
#   ./build-buildah-native.sh                  # build api-gateway
#   SERVICE=client-service PORT=10001 ./build-buildah-native.sh
# =============================================================================

set -euo pipefail

# -------- Paramètres (modifiables via env vars) --------
SERVICE="${SERVICE:-api-gateway}"
PORT="${PORT:-8080}"
IMAGE_NAME="${IMAGE_NAME:-miagebank/${SERVICE}}"
IMAGE_TAG="${IMAGE_TAG:-native}"
BUILDER_BASE="${BUILDER_BASE:-docker.io/library/maven:3.9.9-eclipse-temurin-17-alpine}"
RUNTIME_BASE="${RUNTIME_BASE:-docker.io/library/eclipse-temurin:17-jre-alpine}"
SERVICE_DIR="${SERVICE_DIR:-./${SERVICE}}"

# -------- Pré-requis --------
command -v buildah >/dev/null 2>&1 || { echo "❌ buildah introuvable. Installer : sudo apt install buildah"; exit 1; }
[ -d "$SERVICE_DIR" ] || { echo "❌ Dossier service introuvable : $SERVICE_DIR"; exit 1; }
[ -f "$SERVICE_DIR/pom.xml" ] || { echo "❌ pom.xml introuvable dans $SERVICE_DIR"; exit 1; }

echo "▶️  Build natif Buildah pour : $SERVICE (port $PORT)"
echo "    Image cible : $IMAGE_NAME:$IMAGE_TAG"
echo ""

# =============================================================================
# STAGE 1 — Build du JAR avec Maven (équivalent du stage "builder")
# =============================================================================
echo "📦 Stage 1 : compilation Maven"

# `buildah from` crée un working container à partir d'une image de base.
# Renvoie un nom de container (ex: maven-working-container) qu'on capture.
builder=$(buildah from "$BUILDER_BASE")
echo "    → builder container : $builder"

# `buildah config` permet de configurer le container (équivalent des
# instructions WORKDIR, ENV, USER, LABEL, etc. d'un Dockerfile).
buildah config --workingdir /build "$builder"

# `buildah copy` : équivalent COPY. On copie d'abord juste le pom pour
# bénéficier du cache si les sources changent mais pas les dépendances.
buildah copy "$builder" "$SERVICE_DIR/pom.xml" /build/pom.xml

# `buildah run` : équivalent RUN. Exécute la commande dans le container.
buildah run "$builder" -- mvn -B dependency:go-offline

# Maintenant on copie les sources et on compile
buildah copy "$builder" "$SERVICE_DIR/src" /build/src
buildah run "$builder" -- sh -c "mvn -B clean package -DskipTests && mv target/*.jar target/app.jar"

# Récupération du JAR compilé sur le host pour le passer au stage runtime.
# Buildah n'a pas de "COPY --from=builder" natif en mode scripté ; on passe
# par un fichier temporaire monté.
mount_point=$(buildah mount "$builder")
mkdir -p /tmp/buildah-artifact
cp "$mount_point/build/target/app.jar" /tmp/buildah-artifact/app.jar
buildah unmount "$builder"
echo "    ✓ JAR récupéré ($(du -h /tmp/buildah-artifact/app.jar | cut -f1))"

# =============================================================================
# STAGE 2 — Image de runtime (JRE minimal + JAR)
# =============================================================================
echo ""
echo "🏗️  Stage 2 : assemblage de l'image runtime"

# Nouveau container à partir de l'image runtime
runtime=$(buildah from "$RUNTIME_BASE")
echo "    → runtime container : $runtime"

# Création de l'utilisateur non-root via `buildah run`
buildah run "$runtime" -- addgroup -S -g 1000 spring
buildah run "$runtime" -- adduser  -S -u 1000 -G spring spring

# Configuration : workdir, user, port, env, labels
buildah config --workingdir /app "$runtime"

# Copie du JAR construit au stage 1 (avec ownership)
buildah copy --chown spring:spring "$runtime" /tmp/buildah-artifact/app.jar /app/app.jar

# Labels OCI
buildah config \
  --label "org.opencontainers.image.title=miagebank-${SERVICE}" \
  --label "org.opencontainers.image.description=MIAGE-Bank ${SERVICE} (built with Buildah native)" \
  --label "org.opencontainers.image.source=https://github.com/<your-org>/miagebank-ams" \
  --label "build.method=buildah-native" \
  "$runtime"

# Variables d'environnement
buildah config \
  --env "JAVA_OPTS=-XX:+UseContainerSupport -XX:MaxRAMPercentage=75.0" \
  --env "SERVER_PORT=${PORT}" \
  "$runtime"

# Port exposé
buildah config --port "$PORT" "$runtime"

# User non-root pour le runtime
buildah config --user spring:spring "$runtime"

# Entrypoint
buildah config --entrypoint '["sh","-c","exec java $JAVA_OPTS -jar /app/app.jar"]' "$runtime"

# Healthcheck (équivalent HEALTHCHECK Dockerfile)
buildah config \
  --healthcheck "CMD wget -qO- http://localhost:${PORT}/actuator/health | grep -q '\"status\":\"UP\"' || exit 1" \
  --healthcheck-interval 30s \
  --healthcheck-timeout 5s \
  --healthcheck-start-period 60s \
  --healthcheck-retries 3 \
  "$runtime"

# =============================================================================
# COMMIT — Transformation du working container en image OCI
# =============================================================================
echo ""
echo "📌 Commit de l'image"
buildah commit --format oci "$runtime" "${IMAGE_NAME}:${IMAGE_TAG}"

# =============================================================================
# NETTOYAGE
# =============================================================================
echo ""
echo "🧹 Nettoyage des working containers"
buildah rm "$builder" "$runtime" >/dev/null
rm -rf /tmp/buildah-artifact

# =============================================================================
# RÉSULTAT
# =============================================================================
echo ""
echo "✅ Image construite : ${IMAGE_NAME}:${IMAGE_TAG}"
buildah images "${IMAGE_NAME}"
echo ""
echo "💡 Pour comparer avec la version Containerfile :"
echo "    buildah bud -f ${SERVICE_DIR}/Containerfile -t ${IMAGE_NAME}:containerfile ${SERVICE_DIR}"
echo "    buildah images ${IMAGE_NAME}"
