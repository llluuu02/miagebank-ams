#!/usr/bin/env bash
# =============================================================================
# compare-v1-v2.sh — Comparaison "avant/après" pour le rendu
# =============================================================================
# Construit les deux versions (naïve v1 et optimisée v2) d'un service,
# puis génère un rapport comparatif Trivy + Dive pour illustrer le gain
# de l'optimisation.
#
# Usage :
#   ./compare-v1-v2.sh                  # api-gateway par défaut
#   ./compare-v1-v2.sh client-service
# =============================================================================

set -euo pipefail

SERVICE="${1:-api-gateway}"
REPORTS_DIR="${REPORTS_DIR:-./build-reports/comparison-${SERVICE}}"
mkdir -p "$REPORTS_DIR"

echo "▶️  Comparaison v1 (naïve) vs v2 (optimisée) pour $SERVICE"

# -------- Build v1 (naïve) --------
echo ""
echo "📦 Build v1 (naïve)..."
buildah bud --format oci -f "./${SERVICE}/Containerfile.v1" \
  -t "miagebank/${SERVICE}:v1" "./${SERVICE}"

# -------- Build v2 (optimisée) --------
echo ""
echo "📦 Build v2 (optimisée)..."
buildah bud --format oci --layers -f "./${SERVICE}/Containerfile" \
  -t "miagebank/${SERVICE}:v2" "./${SERVICE}"

# -------- Tableau de tailles --------
echo ""
echo "📏 Comparaison des tailles d'image"
buildah images --format "table {{.Name}}:{{.Tag}}\t{{.Size}}\t{{.Created}}" \
  | grep "miagebank/${SERVICE}" | tee "$REPORTS_DIR/sizes.txt"

# -------- Trivy : nombre de CVE --------
echo ""
echo "🛡️  Comparaison Trivy"
for tag in v1 v2; do
  echo "  → miagebank/${SERVICE}:${tag}"
  trivy image --quiet --format json "miagebank/${SERVICE}:${tag}" \
    > "$REPORTS_DIR/trivy-${tag}.json"

  # Comptage par sévérité
  for sev in CRITICAL HIGH MEDIUM LOW UNKNOWN; do
    count=$(jq "[.Results[]?.Vulnerabilities[]? | select(.Severity==\"$sev\")] | length" \
             "$REPORTS_DIR/trivy-${tag}.json" 2>/dev/null || echo 0)
    printf "      %-10s : %s\n" "$sev" "$count"
  done
done

# -------- Dive : efficacité --------
echo ""
echo "📊 Comparaison Dive (efficacité)"
for tag in v1 v2; do
  echo "  → miagebank/${SERVICE}:${tag}"
  CI=true dive "miagebank/${SERVICE}:${tag}" --source podman \
    --ci-config .dive-ci.yaml > "$REPORTS_DIR/dive-${tag}.txt" 2>&1 || true
  grep -E "(efficiency|wasted)" "$REPORTS_DIR/dive-${tag}.txt" | head -5 || true
done

echo ""
echo "✅ Rapports comparatifs dans : $REPORTS_DIR/"
echo ""
echo "💡 Pour le rendu, capturer les valeurs clés :"
echo "   - Taille v1 vs v2 (réduction en %)"
echo "   - CVE CRITICAL/HIGH v1 vs v2 (réduction)"
echo "   - Image efficiency v1 vs v2"
