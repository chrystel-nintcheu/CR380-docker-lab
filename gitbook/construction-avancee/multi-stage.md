---
description: >-
  Construire une application avec un build multi-stage /
  Building an application with a multi-stage build
---

# Lab 08 — Multi-stage builds

{% tabs %}
{% tab title="Français" %}

## Objectif

Utiliser un build **multi-stage** pour construire une application Drupal 11 avec PHP/Apache, en séparant le téléchargement (stage 1) de l'image finale (stage 2).

> ℹ️ **Pourquoi Drupal 11 ?** Drupal 10 atteint sa fin de vie le 9 décembre 2026. Drupal 11 exige **PHP 8.3 ou plus** : c'est pourquoi l'image finale est `php:8.3-apache-bookworm`.

## Pourquoi multi-stage ?

Un build classique inclut tous les outils de construction dans l'image finale. Avec multi-stage :

- **Stage 1** (`tmpbuilder`) : Ubuntu + curl → télécharge Drupal
- **Stage 2** (final) : PHP/Apache → copie uniquement Drupal

L'image finale est plus petite car elle ne contient ni les couches d'Ubuntu, ni le cache APT, ni l'archive `.tar.gz` du stage 1.

## Le Dockerfile

```dockerfile
ARG UBUNTU_VERSION=noble
ARG PHP_VERSION=8.3-apache-bookworm

FROM ubuntu:${UBUNTU_VERSION} AS tmpbuilder
# ... installe curl + ca-certificates, télécharge Drupal (HTTPS vérifié) ...

FROM php:${PHP_VERSION}
# ... installe les extensions PHP ...
COPY --from=tmpbuilder /tmp/drupal_src /var/www/html
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
EXPOSE 80
```

> 🔒 **Sécurité** : le téléchargement se fait en HTTPS **avec** vérification du certificat. Il faut donc installer `ca-certificates` (avec `--no-install-recommends`, `curl` ne l'installe pas tout seul). N'utilisez jamais `curl --insecure`.

## Étapes

### 1. Construire l'image

```bash
docker build \
  --build-arg UBUNTU_VERSION=noble \
  --build-arg PHP_VERSION=8.3-apache-bookworm \
  --build-arg DRUPAL_VERSION=11.4.14 \
  -t monimage:multi-stage \
  -f dockerfiles/dockerfile-multistage .
```

### 2. Exécuter Drupal

```bash
docker run -dp 8090:80 --name drupal11 monimage:multi-stage
```

### 3. Tester dans le navigateur

Ouvrez `http://localhost:8090` — vous devriez voir l'assistant d'installation Drupal (patientez quelques secondes le temps qu'Apache démarre). Vous pouvez aussi vérifier en ligne de commande :

```bash
curl -sL http://localhost:8090/core/install.php | grep -i drupal | head -3
docker exec drupal11 php --version | head -1     # PHP 8.3.x
docker exec drupal11 composer --version          # Composer version 2.x
```

## Concepts clés

| Concept | Description |
| ------- | ----------- |
| `FROM ... AS name` | Nomme un stage de construction |
| `COPY --from=stage` | Copie des fichiers depuis un autre stage |
| `ARG` | Variable de construction (build-time) |
| `ENV` | Variable d'environnement (runtime) |
| `VOLUME` | Déclare un point de montage |
| `EXPOSE` | Documente le port exposé |

## Test automatisé

```bash
sudo bash run-labs.sh --validate --lab 08
```

{% endtab %}
{% tab title="English" %}

## Objective

Use a **multi-stage** build to create a Drupal 11 application with PHP/Apache, separating the download (stage 1) from the final image (stage 2).

> ℹ️ **Why Drupal 11?** Drupal 10 reaches end of life on 9 December 2026. Drupal 11 requires **PHP 8.3 or later**: that is why the final image is `php:8.3-apache-bookworm`.

## Why multi-stage?

A regular build includes all build tools in the final image. With multi-stage:

- **Stage 1** (`tmpbuilder`): Ubuntu + curl → downloads Drupal
- **Stage 2** (final): PHP/Apache → copies only Drupal

The final image is smaller because it contains neither Ubuntu's layers, nor the APT cache, nor the `.tar.gz` archive from stage 1.

## The Dockerfile

```dockerfile
ARG UBUNTU_VERSION=noble
ARG PHP_VERSION=8.3-apache-bookworm

FROM ubuntu:${UBUNTU_VERSION} AS tmpbuilder
# ... installs curl + ca-certificates, downloads Drupal (verified HTTPS) ...

FROM php:${PHP_VERSION}
# ... installs PHP extensions ...
COPY --from=tmpbuilder /tmp/drupal_src /var/www/html
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer
EXPOSE 80
```

> 🔒 **Security**: the download uses HTTPS **with** certificate verification. `ca-certificates` must therefore be installed (with `--no-install-recommends`, `curl` does not install it by itself). Never use `curl --insecure`.

## Steps

### 1. Build the image

```bash
docker build \
  --build-arg UBUNTU_VERSION=noble \
  --build-arg PHP_VERSION=8.3-apache-bookworm \
  --build-arg DRUPAL_VERSION=11.4.14 \
  -t monimage:multi-stage \
  -f dockerfiles/dockerfile-multistage .
```

### 2. Run Drupal

```bash
docker run -dp 8090:80 --name drupal11 monimage:multi-stage
```

### 3. Test in browser

Open `http://localhost:8090` — you should see the Drupal installation wizard (wait a few seconds for Apache to start). You can also check from the command line:

```bash
curl -sL http://localhost:8090/core/install.php | grep -i drupal | head -3
docker exec drupal11 php --version | head -1     # PHP 8.3.x
docker exec drupal11 composer --version          # Composer version 2.x
```

## Key concepts

| Concept | Description |
| ------- | ----------- |
| `FROM ... AS name` | Names a build stage |
| `COPY --from=stage` | Copies files from another stage |
| `ARG` | Build-time variable |
| `ENV` | Runtime environment variable |
| `VOLUME` | Declares a mount point |
| `EXPOSE` | Documents the exposed port |

## Automated test

```bash
sudo bash run-labs.sh --validate --lab 08
```

{% endtab %}
{% endtabs %}
