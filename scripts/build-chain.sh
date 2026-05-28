#!/usr/bin/env bash
# =============================================================================
# build-chain.sh — Chaîne de build OCI complète pour MIAGE-Bank
# =============================================================================
# Orchestration locale de la chaîne demandée par le sujet (Partie A) :
#
#   1. Hadolint  → lint du Containerfile (gate 1)
#   2. Buildah   → build de l'image OCI
#   3. Trivy     → scan CVE, échec si CRITICAL détecté (gate 2)
#   4. Dive      → audit des layers, échec si seuils non respectés (gate 3)
#
# Tous les rapports sont produits dans ./build-reports/<service>/
#
# Usage :
#   ./build-chain.sh                          # tous les services
#   ./build-chain.sh api-gateway              # un seul service
#   FAIL_ON=HIGH ./build-chain.sh             # plus strict (HIGH bloque aussi)
#   SKIP_DIVE=1 ./build-chain.sh              # sauter Dive
#
# Variables d'env utiles :
#   FAIL_ON          : niveau Trivy bloquant (CRITICAL par défaut)
#   SKIP_HADOLINT    : sauter le lint (=1)
#   SKIP_TRIVY       : sauter Trivy (=1)
#   SKIP_DIVE        : sauter Dive (=1)
#   VARIANT          : "v2" (défaut, optimisé) ou "v1" (naïf, pour comparaison)
# =============================================================================

set -euo pipefail

# -------- Couleurs pour la lisibilité --------
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'

# -------- Config --------
VARIANT="${VARIANT:-v2}"
FAIL_ON="${FAIL_ON:-CRITICAL}"
REPORTS_DIR="${REPORTS_DIR:-./build-reports}"

# Mapping service → port (utilisé pour le labelling)
declare -A SERVICE_PORTS=(
  [config-server]=8888
  [eureka-server]=8761
  [api-gateway]=8080
  [client-service]=10001
  [compte-service]=10002
  [client-compte-composite]=10003
  [miage-bank-frontend]=8080   # nginx unprivileged écoute sur 8080
)

# Services à builder (tous si pas d'argument)
if [ $# -gt 0 ]; then
  SERVICES=("$@")
else
  SERVICES=(config-server eureka-server api-gateway client-service compte-service client-compte-composite miage-bank-frontend)
fi

# -------- Helpers --------
log()    { echo -e "${BLUE}[$(date +%H:%M:%S)]${NC} $*"; }
ok()     { echo -e "${GREEN}✅ $*${NC}"; }
warn()   { echo -e "${YELLOW}⚠️  $*${NC}"; }
fail()   { echo -e "${RED}❌ $*${NC}"; exit 1; }

check_tool() {
  command -v "$1" >/dev/null 2>&1 || fail "Outil manquant : $1"
}

# -------- Vérification des outils --------
log "Vérification des prérequis..."
check_tool buildah
[ "${SKIP_HADOLINT:-0}" = "1" ] || check_tool hadolint
[ "${SKIP_TRIVY:-0}" = "1" ]    || check_tool trivy
[ "${SKIP_DIVE:-0}" = "1" ]     || check_tool dive
ok "Outils OK"

mkdir -p "$REPORTS_DIR"

# =============================================================================
# Boucle principale sur chaque service
# =============================================================================
GLOBAL_STATUS=0

for service in "${SERVICES[@]}"; do
  echo ""
  echo "============================================================"
  log "Traitement du service : ${YELLOW}${service}${NC}"
  echo "============================================================"

  service_dir="./${service}"
  [ -d "$service_dir" ] || { warn "Dossier $service_dir introuvable, skip"; continue; }

  containerfile="$service_dir/Containerfile"
  [ "$VARIANT" = "v1" ] && containerfile="$service_dir/Containerfile.v1"
  [ -f "$containerfile" ] || { warn "$containerfile introuvable, skip"; continue; }

  image_name="miagebank/${service}"
  image_tag="${VARIANT}"
  image_ref="${image_name}:${image_tag}"

  report_dir="$REPORTS_DIR/$service"
  mkdir -p "$report_dir"

  # ---------------------------------------------------------------------
  # 1. HADOLINT
  # ---------------------------------------------------------------------
  if [ "${SKIP_HADOLINT:-0}" != "1" ]; then
    log "[1/4] Hadolint sur $containerfile"
    if hadolint --config .hadolint.yaml --format json "$containerfile" \
         > "$report_dir/hadolint.json" 2> "$report_dir/hadolint.err"; then
      ok "Hadolint : pas de violation au-dessus du seuil"
    else
      cat "$report_dir/hadolint.err" >&2 || true
      jq '.' "$report_dir/hadolint.json" 2>/dev/null || cat "$report_dir/hadolint.json"
      warn "Hadolint a détecté des problèmes (voir $report_dir/hadolint.json)"
      # En mode pédagogique on continue même si Hadolint râle, mais on
      # marque l'échec global. Pour bloquer immédiatement : exit 1 ici.
      GLOBAL_STATUS=1
    fi
  fi

  # ---------------------------------------------------------------------
  # 2. BUILDAH
  # ---------------------------------------------------------------------
  log "[2/4] Buildah : construction de $image_ref"
  if buildah bud \
       --format oci \
       --layers \
       -f "$containerfile" \
       -t "$image_ref" \
       "$service_dir" 2>&1 | tee "$report_dir/buildah.log"; then
    ok "Build OK : $image_ref"
  else
    fail "Échec du build Buildah pour $service"
  fi

  # Récupération de la taille pour le rapport
  image_size=$(buildah images --format "{{.Size}}" "$image_ref")
  echo "$image_size" > "$report_dir/image-size.txt"
  log "  Taille de l'image : $image_size"

  # ---------------------------------------------------------------------
  # 3. TRIVY
  # ---------------------------------------------------------------------
  if [ "${SKIP_TRIVY:-0}" != "1" ]; then
    log "[3/4] Trivy : scan CVE de $image_ref"

    # 3a. Rapport JSON complet (toutes sévérités, pour le rendu)
    trivy image \
      --format json \
      --output "$report_dir/trivy-full.json" \
      --quiet \
      "$image_ref" || warn "Trivy a retourné une erreur"

    # 3b. Rapport SARIF pour GitHub Security
    trivy image \
      --format sarif \
      --output "$report_dir/trivy.sarif" \
      --quiet \
      "$image_ref" || true

    # 3c. Rapport table lisible filtré HIGH/CRITICAL
    trivy image \
      --severity HIGH,CRITICAL \
      --format table \
      --output "$report_dir/trivy-high-critical.txt" \
      --quiet \
      "$image_ref" || true

    # 3d. Gate : exit code non-zéro si CVE >= FAIL_ON
    if trivy image \
         --severity "$FAIL_ON" \
         --exit-code 1 \
         --quiet \
         --format table \
         "$image_ref" > "$report_dir/trivy-gate.txt" 2>&1; then
      ok "Trivy gate : aucune CVE $FAIL_ON"
    else
      cat "$report_dir/trivy-gate.txt"
      warn "Trivy gate : CVE $FAIL_ON détectées dans $image_ref"
      GLOBAL_STATUS=1
      # Pour stopper net au lieu de poursuivre les autres services :
      # fail "Build interrompu (CVE $FAIL_ON)"
    fi
  fi

  # ---------------------------------------------------------------------
  # 4. DIVE
  # ---------------------------------------------------------------------
  if [ "${SKIP_DIVE:-0}" != "1" ]; then
    log "[4/4] Dive : audit des layers de $image_ref"

    # Dive en mode CI lit les règles depuis .dive-ci.yaml et renvoie
    # un exit code non-zéro si les seuils ne sont pas respectés.
    # On capture la sortie pour le rapport.
    if CI=true dive "$image_ref" \
         --ci-config .dive-ci.yaml \
         --source podman 2>&1 | tee "$report_dir/dive.txt"; then
      ok "Dive : seuils respectés"
    else
      warn "Dive : seuils non respectés (voir $report_dir/dive.txt)"
      GLOBAL_STATUS=1
    fi
  fi
done

# =============================================================================
# RÉCAPITULATIF
# =============================================================================
echo ""
echo "============================================================"
log "Récapitulatif"
echo "============================================================"
log "Rapports générés dans : $REPORTS_DIR/"
find "$REPORTS_DIR" -type f -name "*.json" -o -name "*.sarif" -o -name "*.txt" 2>/dev/null | sort

if [ $GLOBAL_STATUS -eq 0 ]; then
  ok "Toutes les gates sont passées 🎉"
else
  warn "Au moins une gate a échoué — voir les rapports."
fi

exit $GLOBAL_STATUS
