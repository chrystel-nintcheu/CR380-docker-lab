---
description: >-
  Comprendre ENTRYPOINT et CMD et leur interaction /
  Understanding ENTRYPOINT and CMD and their interaction
---

# Lab 09 — ENTRYPOINT & CMD

{% tabs %}
{% tab title="Français" %}

## Objectif

Comprendre la différence entre `ENTRYPOINT` et `CMD`, et comment ils interagissent au démarrage d'un conteneur.

## ENTRYPOINT vs CMD

| Instruction | Rôle | Peut être remplacé ? |
| ----------- | ---- | -------------------- |
| `ENTRYPOINT` | Commande qui s'exécute **toujours** | Oui, avec `--entrypoint` |
| `CMD` | Arguments **par défaut** passés à ENTRYPOINT | Oui, via `docker run img <cmd>` |

## Le script entrypoint.sh

```bash
#!/usr/bin/env bash
set -e

echo "ServerName localhost" >> /etc/apache2/apache2.conf

if [ -n "$APACHE_DOCUMENT_ROOT" ]; then
    sed -ri -e 's!/var/www/html!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/sites-available/*.conf
    sed -ri -e 's!/var/www/!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/apache2.conf /etc/apache2/conf-available/*.conf
fi

if command -v a2enmod; then
    a2enmod rewrite
fi

exec "$@"    # ← Exécute la CMD passée en paramètre
```

## Le Dockerfile

```dockerfile
COPY entrypoint.sh /usr/bin
RUN chmod +x /usr/bin/entrypoint.sh

CMD ["apachectl", "-D", "FOREGROUND"]
ENTRYPOINT ["entrypoint.sh"]
```

## Étapes

### 1. Construire l'image

```bash
docker build --build-arg UBUNTU_VERSION=noble \
  --build-arg PHP_VERSION=8.3-apache-bookworm \
  --build-arg DRUPAL_VERSION=11.4.14 \
  -t img:entrypoint -f dockerfiles/dockerfile-entrypoint dockerfiles/
```

> ℹ️ Le dossier `dockerfiles/` est le **contexte de build** : c'est là que `COPY entrypoint.sh` va chercher le script.

### 2. Lancer avec la CMD par défaut

```bash
docker run -d --rm -p 8091:80 --name drupal11x img:entrypoint
```

→ Apache démarre (CMD = `apachectl -D FOREGROUND`). Attendez quelques secondes, puis testez :

```bash
curl -sL http://localhost:8091/core/install.php | grep -i drupal | head -3
```

→ La page d'installation de Drupal 11 répond. Si la commande n'affiche rien, Apache n'a pas fini de démarrer : patientez et recommencez.

### 2b. Voir l'ENTRYPOINT et la CMD enregistrés dans l'image

```bash
docker image inspect img:entrypoint --format '{{json .Config.Entrypoint}} {{json .Config.Cmd}}'
```

→ `["entrypoint.sh"] ["apachectl","-D","FOREGROUND"]`

### 3. Supplanter la CMD

```bash
docker run --rm img:entrypoint date
```

→ Le script entrypoint.sh s'exécute, puis `date` est passé via `exec "$@"`

### 4. Supplanter l'ENTRYPOINT

```bash
docker run --rm --entrypoint cat img:entrypoint /etc/hostname
```

→ Le script entrypoint.sh est remplacé par `cat`

## Test automatisé

```bash
sudo bash run-labs.sh --validate --lab 09
```

{% endtab %}
{% tab title="English" %}

## Objective

Understand the difference between `ENTRYPOINT` and `CMD`, and how they interact when a container starts.

## ENTRYPOINT vs CMD

| Instruction | Role | Can be overridden? |
| ----------- | ---- | ------------------ |
| `ENTRYPOINT` | Command that **always** runs | Yes, with `--entrypoint` |
| `CMD` | **Default** arguments passed to ENTRYPOINT | Yes, via `docker run img <cmd>` |

## The entrypoint.sh script

```bash
#!/usr/bin/env bash
set -e

echo "ServerName localhost" >> /etc/apache2/apache2.conf

if [ -n "$APACHE_DOCUMENT_ROOT" ]; then
    sed -ri -e 's!/var/www/html!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/sites-available/*.conf
    sed -ri -e 's!/var/www/!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/apache2.conf /etc/apache2/conf-available/*.conf
fi

if command -v a2enmod; then
    a2enmod rewrite
fi

exec "$@"    # ← Executes the CMD passed as parameter
```

## The Dockerfile

```dockerfile
COPY entrypoint.sh /usr/bin
RUN chmod +x /usr/bin/entrypoint.sh

CMD ["apachectl", "-D", "FOREGROUND"]
ENTRYPOINT ["entrypoint.sh"]
```

## Steps

### 1. Build the image

```bash
docker build --build-arg UBUNTU_VERSION=noble \
  --build-arg PHP_VERSION=8.3-apache-bookworm \
  --build-arg DRUPAL_VERSION=11.4.14 \
  -t img:entrypoint -f dockerfiles/dockerfile-entrypoint dockerfiles/
```

> ℹ️ The `dockerfiles/` folder is the **build context**: this is where `COPY entrypoint.sh` looks for the script.

### 2. Run with default CMD

```bash
docker run -d --rm -p 8091:80 --name drupal11x img:entrypoint
```

→ Apache starts (CMD = `apachectl -D FOREGROUND`). Wait a few seconds, then test:

```bash
curl -sL http://localhost:8091/core/install.php | grep -i drupal | head -3
```

→ The Drupal 11 installer page answers. If the command prints nothing, Apache has not finished starting: wait and try again.

### 2b. See the ENTRYPOINT and CMD stored in the image

```bash
docker image inspect img:entrypoint --format '{{json .Config.Entrypoint}} {{json .Config.Cmd}}'
```

→ `["entrypoint.sh"] ["apachectl","-D","FOREGROUND"]`

### 3. Override the CMD

```bash
docker run --rm img:entrypoint date
```

→ The entrypoint.sh script runs, then `date` is passed via `exec "$@"`

### 4. Override the ENTRYPOINT

```bash
docker run --rm --entrypoint cat img:entrypoint /etc/hostname
```

→ The entrypoint.sh script is replaced by `cat`

## Automated test

```bash
sudo bash run-labs.sh --validate --lab 09
```

{% endtab %}
{% endtabs %}
