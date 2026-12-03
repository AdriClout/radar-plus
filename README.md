# RADAR+

RADAR+ est un projet web public de suivi de saillance médiatique au Québec et au Canada.

## Français

### Site en ligne

- Principal: https://radarplus.org/
- Développement : https://dev.radarplus.org/ (`develop`, non indexé). L'ancien secours GitHub Pages est retiré depuis le 24 oct. 2026.

Pages principales:
- Accueil: /index.html
- Evolution: /evolution.html
- Constellation: /constellation.html
- Sonar: /sonar.html
- Unes: /unes.html
- Accès aux données: /acces-donnees.html

### Périmètre

- Dépôt de code open source.
- Contenu web public et visualisations.
- Politique d'accès contrôlé aux données brutes.

### Stack technique

- Frontend: HTML, CSS, JavaScript statiques
- Artefacts de données: JSON publics dans un bucket Cloudflare R2 (adresse dans site/assets/js/config.js), hors git
- Automatisation: GitHub Actions
- Hébergement: Cloudflare Pages (dev: dev.radarplus.org; prod: radarplus.org)

### Démarrage rapide

1. Cloner le dépôt.
2. Ouvrir site/index.html directement, ou lancer un serveur local:

```bash
python3 -m http.server 8000
```

Puis ouvrir http://localhost:8000/site/

### Structure du dépôt

- site/: pages web de production (les JSON générés sont lus depuis R2, pas versionnés)
- pipeline/: scripts ETL temporaires de rafraîchissement
- radarplus_textes/: textes éditoriaux du site
- docs/: documentation
- _archives/: versions archivées
- .github/workflows/: workflows CI, refresh et déploiement

### Gouvernance et protection des données

- La branche main est protégée par des règles de branche.
- Les contributions passent par Pull Request.
- Le check quality-gate est obligatoire sur PR.
- quality-gate bloque les données brutes/export et les fichiers de secret local.
- Déploiements automatisés : `develop` → dev, `main` → prod (PR de promotion avec vérification sur dev).

### Documentation

- Contribution: CONTRIBUTING.md
- Sécurité: SECURITY.md
- Politique d'accès: site/acces-donnees.html

## English

RADAR+ is a public media-salience web project for Quebec and Canada.

### Live site

- Primary: https://radarplus.org/
- Development: https://dev.radarplus.org/ (`develop`, not indexed). The former GitHub Pages backup was retired on 2026-10-24.

Main pages:
- Home: /index.html
- Evolution: /evolution.html
- Constellation: /constellation.html
- Sonar: /sonar.html
- Front pages: /unes.html
- Data access: /acces-donnees.html

### Scope

- Open source code repository.
- Public website content and visualizations.
- Controlled access policy for underlying raw data.

### Tech stack

- Frontend: static HTML, CSS, JavaScript
- Data artifacts: public JSON files in a Cloudflare R2 bucket (address in site/assets/js/config.js), outside git
- Automation: GitHub Actions
- Hosting: Cloudflare Pages (dev: dev.radarplus.org; prod: radarplus.org)

### Quick start

1. Clone the repository.
2. Open site/index.html directly, or run a local static server:

```bash
python3 -m http.server 8000
```

Then open http://localhost:8000/site/

### Repository layout

- site/: production web pages (generated JSON files are read from R2, not versioned)
- pipeline/: temporary ETL refresh scripts
- radarplus_textes/: site editorial texts
- docs/: documentation
- _archives/: archived versions
- .github/workflows/: CI, refresh, and deploy workflows

### Governance and data protection

- main is protected by branch rules.
- Pull requests are required for normal contributions.
- quality-gate is required on PRs.
- quality-gate blocks raw/export datasets and local secret files.
- Automated deploys: `develop` → dev, `main` → prod (promotion PR with a dev check).

### Documentation

- Contribution: CONTRIBUTING.md
- Security: SECURITY.md
- Data access policy: site/acces-donnees.html

## Maintainer

- Adrien (GitHub: AdriClout)
