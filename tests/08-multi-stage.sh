#!/usr/bin/env bash
# =============================================================================
# CR380 - Lab 08 — Multi-stage builds
# =============================================================================
#
# FR: Construire une application Drupal avec un build multi-stage.
#     Couvre: multi-stage builds, ARG/ENV, COPY --from, VOLUME, EXPOSE,
#     Drupal 11 avec PHP/Apache.
#
# EN: Build a Drupal application with a multi-stage build.
#     Covers: multi-stage builds, ARG/ENV, COPY --from, VOLUME, EXPOSE,
#     Drupal 11 with PHP/Apache.
#
# GitBook: ${GITBOOK_BASE_URL}/docker-lab/image/multi-stage-builds
# Depends on: 07
# =============================================================================

run_test() {
    section_header "08" "Multi-stage builds" \
        "${GITBOOK_URL_08}"

    check_dependency "07" || { section_summary; return; }

    local dockerfile="${DOCKERFILES_DIR}/dockerfile-multistage"
    local container_name="${CT_DRUPAL}"

    # Cleanup from previous runs
    cleanup_container "${container_name}"
    cleanup_image "${IMG_MULTISTAGE}" 2>/dev/null

    # -------------------------------------------------------------------------
    # Step 1: Understand multi-stage builds
    # FR: Comprendre les builds multi-stage
    # -------------------------------------------------------------------------
    learn_pause \
        "Un build multi-stage utilise plusieurs FROM dans un Dockerfile.\n\nStage 1 (tmpbuilder): Ubuntu + curl → télécharge Drupal\nStage 2 (final): PHP/Apache → copie Drupal depuis stage 1\n\nL'image finale ne contient PAS les couches d'Ubuntu, le cache APT\nni l'archive .tar.gz du stage 1 — seulement ce dont Drupal a besoin." \
        "A multi-stage build uses multiple FROM in a Dockerfile.\n\nStage 1 (tmpbuilder): Ubuntu + curl → downloads Drupal\nStage 2 (final): PHP/Apache → copies Drupal from stage 1\n\nThe final image does NOT contain Ubuntu's layers, the APT cache\nor the .tar.gz archive from stage 1 — only what Drupal needs."

    if [[ -f "${dockerfile}" ]]; then
        pass "Multi-stage Dockerfile found / Dockerfile multi-stage trouvé"
    else
        fail "Multi-stage Dockerfile not found" "${dockerfile}" "not found" \
             "Le fichier dockerfile-multistage devrait être dans dockerfiles/"
        section_summary; return
    fi

    # -------------------------------------------------------------------------
    # Step 2: Build the multi-stage image
    # FR: Construire l'image multi-stage
    # -------------------------------------------------------------------------
    learn_pause \
        "Construction de l'image avec des build-args.\nCommande: docker build \\\\\n  --build-arg UBUNTU_VERSION=${UBUNTU_VERSION} \\\\\n  --build-arg PHP_VERSION=${PHP_VERSION} \\\\\n  --build-arg DRUPAL_VERSION=${DRUPAL_VERSION} \\\\\n  -t ${IMG_MULTISTAGE} -f dockerfile-multistage ." \
        "Building the image with build-args.\nCommand: docker build \\\\\n  --build-arg UBUNTU_VERSION=${UBUNTU_VERSION} \\\\\n  --build-arg PHP_VERSION=${PHP_VERSION} \\\\\n  --build-arg DRUPAL_VERSION=${DRUPAL_VERSION} \\\\\n  -t ${IMG_MULTISTAGE} -f dockerfile-multistage ."

    run_cmd "Build multi-stage image ${IMG_MULTISTAGE}" "${TIMEOUT_BUILD}" \
        docker build \
            --build-arg "UBUNTU_VERSION=${UBUNTU_VERSION}" \
            --build-arg "PHP_VERSION=${PHP_VERSION}" \
            --build-arg "DRUPAL_VERSION=${DRUPAL_VERSION}" \
            -t "${IMG_MULTISTAGE}" \
            -f "${dockerfile}" \
            "${PROJECT_DIR}" || true

    if (( CMD_EXIT_CODE == 0 )); then
        pass "Multi-stage image built: ${IMG_MULTISTAGE}"
    else
        fail "Failed to build multi-stage image" \
             "exit code 0" "exit code ${CMD_EXIT_CODE}" \
             "Vérifiez le Dockerfile et votre connexion Internet"
        section_summary; return
    fi

    assert_image_exists "${IMG_MULTISTAGE}"

    # -------------------------------------------------------------------------
    # Step 3: Run the Drupal container
    # FR: Exécuter le conteneur Drupal
    # -------------------------------------------------------------------------
    learn_pause \
        "Lançons le conteneur Drupal sur le port ${PORT_DRUPAL}.\nCommande: docker run -dp ${PORT_DRUPAL}:80 --name ${container_name} ${IMG_MULTISTAGE}" \
        "Let's run the Drupal container on port ${PORT_DRUPAL}.\nCommand: docker run -dp ${PORT_DRUPAL}:80 --name ${container_name} ${IMG_MULTISTAGE}"

    run_cmd "Run Drupal container" "${TIMEOUT_DEFAULT}" \
        docker run -dp "${PORT_DRUPAL}:80" --name "${container_name}" "${IMG_MULTISTAGE}" || true

    if (( CMD_EXIT_CODE == 0 )); then
        pass "Drupal container started on port ${PORT_DRUPAL}"
    else
        fail "Failed to start Drupal container" \
             "exit code 0" "exit code ${CMD_EXIT_CODE}" \
             "Le port ${PORT_DRUPAL} est-il déjà utilisé ?"
    fi

    wait_for_container "${container_name}" || true

    # -------------------------------------------------------------------------
    # Step 4: Verify HTTP access
    # FR: Vérifier l'accès HTTP
    # -------------------------------------------------------------------------
    learn_pause \
        "Vérifions que Drupal répond sur le port ${PORT_DRUPAL}.\nOn demande la page d'installation /core/install.php : elle doit\nrépondre HTTP 200 ET contenir le mot « Drupal ». Un simple « 200 »\nne suffirait pas : Apache pourrait répondre avec une page vide." \
        "Let's verify Drupal responds on port ${PORT_DRUPAL}.\nWe request the installer page /core/install.php: it must answer\nHTTP 200 AND contain the word \"Drupal\". A bare \"200\" would not be\nenough: Apache could answer with an empty page."

    assert_http_contains \
        "Drupal installer responds on port ${PORT_DRUPAL} / Installateur Drupal sur le port ${PORT_DRUPAL}" \
        "http://localhost:${PORT_DRUPAL}/core/install.php" \
        "Drupal"

    # -------------------------------------------------------------------------
    # Step 5: Verify multi-stage benefits
    # FR: Vérifier les avantages du multi-stage
    # -------------------------------------------------------------------------
    learn_pause \
        "Vérifions que l'image finale est bien basée sur PHP (et non sur\nUbuntu, le builder) avec la version choisie dans config.env." \
        "Let's verify the final image is really based on PHP (not on\nUbuntu, the builder) with the version chosen in config.env."

    # FR: PHP_VERSION="8.3-apache-bookworm" → on extrait "8.3" pour comparer.
    # EN: PHP_VERSION="8.3-apache-bookworm" → we extract "8.3" to compare.
    local expected_php="${PHP_VERSION%%-*}"
    assert_output_contains \
        "Final image runs PHP ${expected_php} / L'image finale exécute PHP ${expected_php}" \
        "PHP ${expected_php}" \
        "L'image finale devrait être basée sur php:${PHP_VERSION}" \
        docker exec "${container_name}" php --version

    # FR: La version de Drupal installée doit être celle demandée (build-arg).
    # EN: The installed Drupal version must be the requested one (build-arg).
    assert_output_contains \
        "Drupal ${DRUPAL_VERSION} installed in the image / Drupal ${DRUPAL_VERSION} présent dans l'image" \
        "VERSION = '${DRUPAL_VERSION}'" \
        "Vérifiez --build-arg DRUPAL_VERSION=${DRUPAL_VERSION}" \
        docker exec "${container_name}" grep "const VERSION" "${VOL_MOUNT}/core/lib/Drupal.php"

    # Composer should be available via COPY --from=composer
    assert_success \
        "Composer is available (COPY --from=composer)" \
        "composer doit être copié depuis l'image composer:2" \
        docker exec "${container_name}" composer --version

    # -------------------------------------------------------------------------
    # Cleanup
    # FR: Nettoyage
    # -------------------------------------------------------------------------
    cleanup_container "${container_name}"
    assert_container_not_exists "${container_name}"

    section_summary
}
