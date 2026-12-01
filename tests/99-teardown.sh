#!/usr/bin/env bash
# =============================================================================
# CR380 — Lab 99 : Nettoyage complet / Full teardown
# =============================================================================
#
# FR: Supprime tous les conteneurs, images, volumes et réseaux créés
#     pendant les labs. Remet l'environnement à zéro.
# EN: Removes all containers, images, volumes and networks created
#     during the labs. Resets the environment to a clean state.
# =============================================================================

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/_common.sh"
source "$SCRIPT_DIR/../config.env"

run_test() {

LAB_NUMBER=99
LAB_TITLE="Nettoyage complet / Full teardown"
section_header "$LAB_NUMBER" "$LAB_TITLE"

PASSED=0 FAILED=0 SKIPPED=0

# ── Vérification Docker disponible / Check Docker available ──────────────
if ! command -v docker &>/dev/null; then
  skip "Docker n'est pas installé — rien à nettoyer / Docker not installed — nothing to clean"
  SKIPPED=$((SKIPPED + 1))
  section_summary "$LAB_NUMBER" "$PASSED" "$FAILED" "$SKIPPED"
  return
fi

step=1

# ═══════════════════════════════════════════════════════════════════════════
# STEP 1 — Arrêter et supprimer les conteneurs / Stop and remove containers
# ═══════════════════════════════════════════════════════════════════════════
CONTAINERS=(
  "$CT_DEBIAN"
  "$CT_NGINX"
  "$CT_NGINX_SLIM"
  "$CT_DRUPAL"
  "$CT_DRUPAL_EP"
  "$CT_COPY"
)

learn_pause \
    "Étape 1 — Conteneurs.\nOn supprime les conteneurs créés pendant les labs avec :\n  docker rm -fv <nom>\n(-f arrête le conteneur s'il tourne encore, puis le supprime ;\n -v supprime aussi ses volumes anonymes, sinon ils restent sur le disque)." \
    "Step 1 — Containers.\nWe remove the containers created during the labs with:\n  docker rm -fv <name>\n(-f stops the container if it is still running, then removes it;\n -v also removes its anonymous volumes, otherwise they stay on disk)."

for ct in "${CONTAINERS[@]}"; do
  if docker ps -a --format '{{.Names}}' 2>/dev/null | grep -qx "$ct"; then
    if docker rm -fv "$ct" &>/dev/null; then
      pass "[$step] Conteneur supprimé / Container removed: $ct"
      PASSED=$((PASSED + 1))
    else
      fail "[$step] Impossible de supprimer / Cannot remove: $ct"
      FAILED=$((FAILED + 1))
    fi
  else
    pass "[$step] Conteneur déjà absent / Container already absent: $ct"
    PASSED=$((PASSED + 1))
  fi
  step=$((step + 1))
done

# ═══════════════════════════════════════════════════════════════════════════
# STEP 2 — Supprimer les images construites / Remove built images
# ═══════════════════════════════════════════════════════════════════════════
IMAGES=(
  "$IMG_STRUCTURE"
  "$IMG_SLIM"
  "$IMG_MULTISTAGE"
  "$IMG_ENTRYPOINT"
)

learn_pause \
    "Étape 2 — Images construites par vous.\nOn supprime les images créées avec « docker build » :\n  docker rmi -f <image>\nUne image ne peut être supprimée que si aucun conteneur ne l'utilise\n(d'où l'ordre : conteneurs d'abord, images ensuite)." \
    "Step 2 — Images you built.\nWe remove the images created with \"docker build\":\n  docker rmi -f <image>\nAn image can only be removed if no container uses it\n(hence the order: containers first, then images)."

for img in "${IMAGES[@]}"; do
  if docker image inspect "$img" &>/dev/null; then
    if docker rmi -f "$img" &>/dev/null; then
      pass "[$step] Image supprimée / Image removed: $img"
      PASSED=$((PASSED + 1))
    else
      fail "[$step] Impossible de supprimer / Cannot remove: $img"
      FAILED=$((FAILED + 1))
    fi
  else
    pass "[$step] Image déjà absente / Image already absent: $img"
    PASSED=$((PASSED + 1))
  fi
  step=$((step + 1))
done

# ═══════════════════════════════════════════════════════════════════════════
# STEP 3 — Supprimer les images téléchargées / Remove pulled images
# ═══════════════════════════════════════════════════════════════════════════
PULLED_IMAGES=(
  "$IMAGE_NGINX"
  "$IMAGE_NGINX_ALPINE"
  "$IMAGE_DEBIAN"
  "$IMAGE_UBUNTU"
  "$IMAGE_PHP"
  "$IMAGE_COMPOSER"
  "$IMAGE_HELLO"
)

learn_pause \
    "Étape 3 — Images téléchargées de Docker Hub.\nnginx, debian, ubuntu, php, composer, hello-world… Elles seront\ntéléchargées à nouveau si vous refaites les labs." \
    "Step 3 — Images pulled from Docker Hub.\nnginx, debian, ubuntu, php, composer, hello-world… They will be\ndownloaded again if you redo the labs."

for img in "${PULLED_IMAGES[@]}"; do
  if docker image inspect "$img" &>/dev/null; then
    if docker rmi -f "$img" &>/dev/null; then
      pass "[$step] Image supprimée / Image removed: $img"
      PASSED=$((PASSED + 1))
    else
      fail "[$step] Impossible de supprimer / Cannot remove: $img"
      FAILED=$((FAILED + 1))
    fi
  else
    pass "[$step] Image déjà absente / Image already absent: $img"
    PASSED=$((PASSED + 1))
  fi
  step=$((step + 1))
done

# ═══════════════════════════════════════════════════════════════════════════
# STEP 4 — Supprimer les volumes / Remove volumes
# ═══════════════════════════════════════════════════════════════════════════
VOLUMES=(
  "$VOL_NAME"
)

learn_pause \
    "Étape 4 — Volumes.\nUn volume survit à la suppression du conteneur : il doit être supprimé\nexplicitement avec « docker volume rm <nom> ». Les données qu'il contient\nsont PERDUES définitivement." \
    "Step 4 — Volumes.\nA volume survives container removal: it must be removed explicitly\nwith \"docker volume rm <name>\". The data it holds is PERMANENTLY lost."

for vol in "${VOLUMES[@]}"; do
  if docker volume inspect "$vol" &>/dev/null; then
    if docker volume rm "$vol" &>/dev/null; then
      pass "[$step] Volume supprimé / Volume removed: $vol"
      PASSED=$((PASSED + 1))
    else
      fail "[$step] Impossible de supprimer / Cannot remove: $vol"
      FAILED=$((FAILED + 1))
    fi
  else
    pass "[$step] Volume déjà absent / Volume already absent: $vol"
    PASSED=$((PASSED + 1))
  fi
  step=$((step + 1))
done

# ═══════════════════════════════════════════════════════════════════════════
# STEP 5 — Nettoyage final / Final prune
# ═══════════════════════════════════════════════════════════════════════════
learn_pause \
    "Étape 5 — Nettoyage final.\n« docker system prune -f » supprime les ressources orphelines :\nconteneurs arrêtés, réseaux inutilisés et images « dangling »." \
    "Step 5 — Final prune.\n\"docker system prune -f\" removes orphaned resources:\nstopped containers, unused networks and dangling images."

if docker system prune -f &>/dev/null; then
  pass "[$step] Nettoyage système réussi / System prune succeeded"
  PASSED=$((PASSED + 1))
else
  fail "[$step] Nettoyage système échoué / System prune failed"
  FAILED=$((FAILED + 1))
fi

step=$((step + 1))

# ═══════════════════════════════════════════════════════════════════════════
# STEP 6 — Vérifier qu'aucun volume orphelin ne reste / Check no orphan volume remains
# ═══════════════════════════════════════════════════════════════════════════
# FR: Un volume « dangling » n'est plus utilisé par aucun conteneur. Ils
#     proviennent surtout de l'instruction VOLUME des Dockerfiles quand on
#     supprime un conteneur sans l'option -v.
# EN: A "dangling" volume is no longer used by any container. They mostly come
#     from the Dockerfiles' VOLUME instruction when a container is removed
#     without the -v option.
dangling_volumes=$(docker volume ls -q --filter dangling=true 2>/dev/null)
if [[ -z "$dangling_volumes" ]]; then
  pass "[$step] Aucun volume orphelin / No orphan volume left"
  PASSED=$((PASSED + 1))
else
  fail "[$step] Volumes orphelins restants / Orphan volumes left: $(echo "$dangling_volumes" | head -3 | tr '\n' ' ')" \
       "aucun volume orphelin / no orphan volume" "$(echo "$dangling_volumes" | wc -l) volume(s)" \
       "Exécutez: docker volume prune -f / Run: docker volume prune -f"
  FAILED=$((FAILED + 1))
fi

# ── Résumé / Summary ────────────────────────────────────────────────────
section_summary "$LAB_NUMBER" "$PASSED" "$FAILED" "$SKIPPED"

} # end run_test
