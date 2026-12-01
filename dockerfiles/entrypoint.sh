#!/usr/bin/env bash
# =============================================================================
# entrypoint.sh — Script d'entrée du conteneur Drupal (lab 09)
# entrypoint.sh — Container entry script for Drupal (lab 09)
# =============================================================================
# FR: Lancé par l'ENTRYPOINT à CHAQUE démarrage du conteneur. Il prépare Apache
#     puis passe la main à la CMD (par défaut : apachectl -D FOREGROUND).
# EN: Run by the ENTRYPOINT at EVERY container start. It prepares Apache then
#     hands over to the CMD (default: apachectl -D FOREGROUND).
# =============================================================================

## FR: en cas d'erreur, met fin au script immédiatement
## EN: stop the script immediately on error
set -e

## FR: supprime le warning au démarrage d'apache (ServerName manquant)
## EN: removes Apache's startup warning (missing ServerName)
echo "ServerName localhost" >> /etc/apache2/apache2.conf

## FR: recherche l'expression puis remplace par le DocumentRoot choisi
##     (variable APACHE_DOCUMENT_ROOT définie par le Dockerfile).
##     Les apostrophes simples sont VOLONTAIRES : on écrit le texte littéral
##     ${APACHE_DOCUMENT_ROOT} dans la config, et c'est Apache qui lit la
##     variable d'environnement (le shell ne doit pas la développer ici).
## EN: search for the expression then replace it with the chosen DocumentRoot
##     (APACHE_DOCUMENT_ROOT variable set by the Dockerfile).
##     The single quotes are INTENTIONAL: we write the literal text
##     ${APACHE_DOCUMENT_ROOT} into the config and Apache itself reads the
##     environment variable (the shell must not expand it here).
if [ -n "$APACHE_DOCUMENT_ROOT" ]; then
	# shellcheck disable=SC2016
	sed -ri -e 's!/var/www/html!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/sites-available/*.conf
	# shellcheck disable=SC2016
	sed -ri -e 's!/var/www/!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/apache2.conf /etc/apache2/conf-available/*.conf
fi

## FR: regarde si la commande existe avant de l'exécuter (active mod_rewrite
##     pour les URL propres de Drupal)
## EN: checks the command exists before running it (enables mod_rewrite for
##     Drupal's clean URLs)
if command -v a2enmod; then
	a2enmod rewrite
fi

## FR: pour finir, exécute la CMD passée en paramètre ("$@"). `exec` remplace
##     ce script par la CMD : Apache devient le processus principal (PID 1) et
##     reçoit correctement les signaux d'arrêt (docker stop).
## EN: finally, runs the CMD passed as arguments ("$@"). `exec` replaces this
##     script with the CMD: Apache becomes the main process (PID 1) and
##     correctly receives stop signals (docker stop).
exec "$@"
