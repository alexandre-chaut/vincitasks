# Rapport – Travaux réalisés sur les TP CI/CD

**Projet :** VinciTasks  
**Module :** CI/CD – M1 Mastère DevOps  
**Période :** TP des jours 1, 2 et 3

---

## Introduction

L’objectif des trois TP était de construire progressivement une chaîne CI/CD pour l’application **VinciTasks**, une API de gestion de tâches développée avec Python et Flask.

Le travail a porté sur trois axes :
- contrôler les changements apportés au code et automatiser les tests ;
- construire et sécuriser une image Docker, puis préparer son déploiement ;
- intégrer des contrôles de sécurité dans le pipeline et corriger les vulnérabilités détectées.

Ce rapport distingue les éléments effectivement réalisés et observés dans le projet des éléments dont la validation n’est pas documentée dans les échanges et les résultats disponibles.

---

# 1. TP Jour 1 – Contrôle des changements et premier pipeline CI

## 1.1 Création et initialisation du dépôt

Le projet VinciTasks a été placé dans un dépôt GitHub public nommé `vincitasks`. Le dépôt local a été initialisé avec Git, puis relié au dépôt distant.

Les commandes Git utilisées pour initialiser et publier le projet sont notamment :
- `git init -b main` pour créer la branche principale ;
- `git add .` et `git commit` pour enregistrer le code ;
- `git remote add origin ...` pour configurer le dépôt distant ;
- `git push -u origin main` pour publier le code.

Un environnement virtuel Python a été utilisé pour installer les dépendances du projet. Les tests et le contrôle de qualité du code ont été exécutés localement avec `pytest` et `ruff`.

## 1.2 Encadrement des contributions

Le dépôt a été organisé pour favoriser les contributions par Pull Request plutôt que les modifications directes de la branche principale.

Les mécanismes prévus dans le TP comprennent :
- un fichier `.github/CODEOWNERS` pour identifier les personnes responsables de la revue du code ;
- un modèle `.github/pull_request_template.md` pour structurer les demandes de fusion ;
- des règles de protection de la branche `main` ;
- l'interdiction des suppressions de branche et des push forcés ;
- l'obligation de passer par une Pull Request et de faire vérifier les changements.

Le but de ces règles est de limiter les modifications non contrôlées et de conserver une trace des validations effectuées avant intégration.

### Règles activées sur `main` et risque couvert

| Règle activée | Risque couvert |
|---|---|
| Restrict deletions | Empêche la suppression accidentelle ou malveillante de la branche de production. |
| Block force pushes | Empêche la réécriture de l'historique, donc la perte de traçabilité et d'éventuelles preuves d'audit. |
| Pull request obligatoire | Aucune modification n'atteint `main` sans passer par une revue : évite le code jamais relu ni testé (cause des deux incidents du mois dernier). |
| Dismiss stale approvals | Une approbation ne reste pas valable si de nouveaux commits non relus sont poussés après elle. |
| Require review from Code Owners | Les fichiers sensibles (workflows) sont relus par leur responsable désigné. |
| Require conversation resolution | Les remarques du relecteur ne peuvent pas être ignorées avant la fusion. |
| Bypass list vide | Personne, administrateur compris, ne peut contourner les règles. |
| Require status checks (lint et tests) | Une PR dont les tests échouent ne peut pas être fusionnée. |
| Require branches up to date | Évite de fusionner du code testé sur une base obsolète. |

**Choix du nombre d'approbations :** [À COMPLÉTER : 1 approbation en binôme, ou 0 si travail seul, car GitHub interdit à l'auteur d'approuver sa propre PR ; dans ce cas, relecture par un voisin en commentaire.]

**Preuve du refus de push direct :** `docs/Capture refus push direct.png` (erreur `GH013: Repository rule violations`).

## 1.3 Ajout de la fonctionnalité de priorité

Une fonctionnalité de priorité des tâches a été ajoutée à l’application. Les valeurs prévues sont `basse`, `normale` et `haute`, avec `normale` comme valeur par défaut.

Les changements concernent la base de données et les routes Flask :
- ajout du champ de priorité dans les tâches ;
- lecture et validation de la valeur envoyée ;
- intégration de la priorité dans les données retournées par l’API ;
- ajout de tests portant notamment sur la priorité par défaut et le rejet d’une priorité invalide.

Les commits ont été réalisés avec une convention de nommage de type Conventional Commits, par exemple `feat:` pour une nouvelle fonctionnalité et `test:` pour les tests.

## 1.4 Mise en place du pipeline d’intégration continue

Un workflow GitHub Actions a été créé dans `.github/workflows/ci.yml`.

Le pipeline automatise les principales vérifications du projet :
1. récupération du code ;
2. installation de Python et des dépendances ;
3. vérification du style et de la qualité du code avec Ruff ;
4. exécution des tests avec Pytest.

Le workflow a ensuite été organisé en plusieurs jobs :
- un job `lint` pour exécuter Ruff ;
- un job `test` dépendant du job `lint` ;
- une matrice de tests utilisant plusieurs versions de Python, notamment 3.11 et 3.12 ;
- la génération et l’archivage d’un rapport de tests au format JUnit.

Le cache des dépendances Python a également été configuré avec `actions/setup-python`, afin de réduire le temps d’installation lors des exécutions suivantes.

Les contrôles CI ont été associés aux règles de protection de `main` pour empêcher la fusion d’une Pull Request lorsque les vérifications obligatoires échouent.

### Mesures de durée (étapes 8 et 11)

| Mesure | Valeur |
|---|---|
| Durée totale du job (premier pipeline) | [À COMPLÉTER] |
| `pip install` sans cache | [À COMPLÉTER] |
| `pip install`, premier passage avec cache (cache créé) | [À COMPLÉTER] |
| `pip install`, second passage avec cache (cache utilisé) | [À COMPLÉTER] |

Analyse attendue : le second passage doit être nettement plus rapide, car les paquets sont restaurés depuis le cache au lieu d'être téléchargés. Le premier passage avec cache n'apporte pas de gain (il crée le cache) et peut même être légèrement plus long.

### Échec volontaire d'un test (étape 9)

Un test (`test_health`) a été volontairement cassé pour constater la croix rouge sur la PR, repérer la cause dans les logs, puis revenir au vert avec `git revert`.

- Délai mesuré entre le push et la connaissance de l'échec : [À COMPLÉTER].
- Pourquoi c'est important : plus le retour est rapide, plus l'auteur est encore dans le contexte de sa modification et peut la corriger vite. Un échec détecté en quelques minutes coûte peu. Détecté après la fusion ou en production, il bloque les autres développeurs et peut provoquer un incident, ce qui était le cas avant la CI.

### Bloc `concurrency` et badge

Un bloc `concurrency` (`group: ci-${{ github.ref }}`, `cancel-in-progress: true`) annule les exécutions obsolètes quand un nouveau commit est poussé sur la même branche, ce qui économise des minutes de runner. Un badge de statut CI est ajouté en tête du `README.md`.

**Captures à joindre :** PR bloquée par un test en échec (bouton Merge grisé).

## 1.5 Résultat et intérêt du TP

Ce premier TP a permis de passer d’un dépôt dans lequel le code pouvait être intégré sans vérification à un fonctionnement reposant sur les Pull Requests et les contrôles automatisés.

La CI permet de détecter plus tôt les erreurs de qualité ou de tests. Le contrôle avant fusion réduit le risque d’intégrer dans la branche principale une modification qui ne fonctionne pas.

---

# 2. TP Jour 2 – Artefacts, versionnement et déploiement continu

## 2.1 Conteneurisation de l’application

Un `Dockerfile` multi-stage a été mis en place pour construire l’image de VinciTasks.

La première étape installe les dépendances Python dans un répertoire intermédiaire. L’image finale récupère les dépendances installées, ce qui évite d’y conserver l’environnement complet de construction.

Le Dockerfile utilisé comporte notamment :
- une étape de construction `build` ;
- une image Python légère comme image de base ;
- l’installation des dépendances depuis `requirements.txt` ;
- un utilisateur non privilégié avec l’UID `10001` ;
- le serveur Gunicorn exposé sur le port `8000` ;
- la variable `APP_VERSION` pour identifier la version de l’application ;
- la variable `VINCITASKS_DB` pour placer la base SQLite dans `/tmp` ;
- un `HEALTHCHECK` qui interroge la route `/health`.

Le fichier Dockerfile utilisé dans les travaux récents s’appuie sur `python:3.15-slim`. Il contient donc une version de base Python différente de la version `python:3.12-slim` indiquée dans la consigne initiale du TP.

## 2.2 Vérification de l’image Docker

L’image a été construite et exécutée localement pour vérifier son fonctionnement.

Les contrôles réalisés ou préparés comprennent :
- l’exécution de l’application dans le conteneur ;
- la vérification de la route `/health` ;
- la vérification de la version de l’application ;
- la vérification de l’utilisateur utilisé dans le conteneur ;
- l’inspection des dépendances Python présentes dans l’image.

Le conteneur lance l’application avec Gunicorn. L’écoute sur `0.0.0.0:8000` est nécessaire dans le conteneur pour rendre le service accessible depuis l’extérieur du conteneur.

Un fichier `.dockerignore` exclut au minimum `.git`, `.venv`, `tests` et `*.db`, afin de réduire le contexte de build et de ne pas embarquer de données locales. Dans le Dockerfile, `requirements.txt` est copié et installé avant le code de l'application pour profiter du cache des couches.

### Taille des images (étape 2)

| Image de base | Taille (`docker images`) |
|---|---|
| `python:3.12-slim` (ou version utilisée) | [À COMPLÉTER] |
| `python:3.12` (image complète) | [À COMPLÉTER] |

Interprétation attendue : l'image slim est bien plus petite. Moins de paquets système signifie moins de surface d'attaque, moins de CVE à traiter, et des téléchargements plus rapides. C'est aussi ce qu'exige la règle R5 (image de base minimale).

## 2.3 Publication et déploiement continu

Le TP Jour 2 demande de mettre en place un workflow de livraison (`cd.yml`) pour construire et publier l’image sur GitHub Container Registry (GHCR), puis de la déployer en recette et en production.

Le processus attendu repose sur :
- la construction et la publication d’une image Docker ;
- l’utilisation de tags de version et de tags associés au commit ;
- l’utilisation du digest de l’image pour identifier précisément l’artefact déployé ;
- un environnement de recette ;
- un environnement de production soumis à approbation ;
- un test de fumée vérifiant que la version déployée répond correctement.

Détail de la mise en œuvre demandée dans `cd.yml` :
- déclenchement sur push dans `main` et sur les tags `v*.*.*` ;
- job `image` avec les seules permissions `contents: read` et `packages: write` ;
- Buildx et connexion à `ghcr.io` avec `GITHUB_TOKEN` (aucun secret en clair) ;
- tags calculés par `docker/metadata-action` (`type=sha` et `type=semver`) ;
- cache de build `type=gha` ;
- environnements `recette` (sans protection) et `production` (relecteurs obligatoires, branches limitées à `main` et aux tags `v*`) ;
- scripts `scripts/deploy.sh` et `scripts/smoke-test.sh` (fins de ligne LF imposées par `.gitattributes`), le déploiement se faisant par digest ;
- résumé de déploiement dans `$GITHUB_STEP_SUMMARY` (image, version, commit, auteur) pour la production.

### Tag et digest

Un **tag** (par exemple `1.0.0`) est une étiquette mobile : il peut être déplacé vers une autre image, donc rien ne garantit qu'il désigne toujours le même contenu. Un **digest** (`sha256:...`) est l'empreinte du contenu de l'image : il est immuable, donc déployer par digest garantit que l'artefact testé en recette est exactement celui déployé en production.

Digest de l'image `1.0.0` : [À COMPLÉTER : `sha256:...`]

Les documents et résultats disponibles confirment les travaux de conteneurisation et d’analyse de l’image. En revanche, les éléments disponibles ne permettent pas de confirmer ici toutes les étapes de publication GHCR, d’approbation en production, de release et de rollback. Ces étapes doivent être complétées avec les captures et résultats du dépôt si elles ont été réalisées.

## 2.4 Versionnement et retour arrière

Le TP prévoit une première version `v1.0.0`, puis une version `v1.1.0` intégrant la fonctionnalité de priorité.

Il prévoit également un workflow manuel de retour arrière permettant de redéployer une version antérieure, par exemple `1.0.0`, dans l’environnement de production.

Le principe est de pouvoir restaurer rapidement une version connue comme fonctionnelle en cas d’incident. Le temps de restauration doit être mesuré entre la décision de rollback et la réussite du test de fumée.

Les valeurs de digest, les tailles comparées des images et le temps de restauration ne sont pas renseignés dans les éléments disponibles ; ils sont à ajouter à partir des résultats réels.

### Justification de `v1.1.0`

La version `1.1.0` est un incrément **mineur** selon le versionnement sémantique (MAJOR.MINOR.PATCH) : elle ajoute une fonctionnalité (le champ `priorite`) de façon rétrocompatible. Les clients existants qui n'envoient pas ce champ continuent de fonctionner, la valeur par défaut étant `normale`. Il n'y a ni rupture d'API (qui exigerait un incrément majeur), ni simple correction de bug (incrément de patch).

La release est créée automatiquement par un job `release`, exécuté uniquement sur les tags (`if: startsWith(github.ref, 'refs/tags/v')`), avec la permission `contents: write`.

### Exercice d'incident (étape 10)

Scénario : la `1.1.0` est déclarée défectueuse, retour à la `1.0.0` via le workflow `rollback.yml` (`workflow_dispatch`, entrée `version`, environnement `production` avec approbation).

| Mesure | Valeur |
|---|---|
| Heure de la décision | [À COMPLÉTER] |
| Heure du test de fumée réussi | [À COMPLÉTER] |
| Temps de restauration | [À COMPLÉTER] |

Deux idées pour réduire ce temps :
1. Préparer et tester régulièrement le rollback, avec une image précédente déjà présente sur la cible (pré-tirée), pour éviter le temps de téléchargement.
2. Raccourcir ou automatiser l'approbation : relecteur d'astreinte clairement désigné, ou retour automatique lorsque le test de fumée de la nouvelle version échoue (rollback automatique).

**Captures à joindre :** écran d'attente d'approbation en production, résumé de déploiement.

---

# 3. TP Jour 3 – Sécurisation du pipeline (Shift Left)

## 3.1 Inventaire et gestion des secrets

Le travail de sécurisation a commencé par l’analyse du dépôt avec Gitleaks et Bandit.

Gitleaks a détecté deux éléments dans `app/config.py` dans un ancien commit :
- une détection correspondant à la règle `aws-access-token` ;
- une détection correspondant à la règle `generic-api-key`.

Ces résultats ont été pris en compte dans le diagnostic. Une détection d’outil ne suffit toutefois pas, à elle seule, à prouver qu’un secret est réellement exploitable : il faut déterminer s’il s’agit d’un vrai secret ou d’un faux positif.

### Tableau d'inventaire (étape 1)

Les valeurs sont volontairement masquées dans ce rapport.

| Fichier et ligne | Règle gitleaks | Vrai secret ou faux positif ? | Justification |
|---|---|---|---|
| `app/config.py:9` (`STORAGE_ACCESS_KEY_ID`) | `aws-access-token` | Vrai secret (à traiter comme tel) | Valeur au format d'un identifiant d'accès AWS (préfixe `AKIA`), associée à un secret de stockage. [À CONFIRMER : la correspondance ligne / règle dans la sortie de gitleaks.] |
| `app/config.py:10` (`STORAGE_SECRET_ACCESS_KEY`) ou `:8` (`SECRET_KEY`) | `generic-api-key` | Vrai secret (à traiter comme tel) | Chaîne à forte entropie affectée à une variable nommée « secret » ou « key ». [À CONFIRMER : ligne exacte.] |

Dans le cadre du TP, les valeurs sont fictives, mais elles doivent être traitées comme réelles : on ne peut pas prouver depuis le dépôt qu'un secret n'est pas valide.

**Gitleaks et Bandit trouvent-ils la même chose ?** Non, pas exactement. Gitleaks cherche des secrets par motifs et entropie, dans tout l'historique Git (y compris les anciens commits et les fichiers autres que Python). Bandit analyse l'arbre de travail actuel de code Python et signale les chaînes codées en dur affectées à des noms évocateurs (`B105`, par exemple `SECRET_KEY`), sans savoir si la valeur est un vrai secret. Les deux se recoupent donc en partie : gitleaks voit l'identifiant AWS que Bandit ignore (nom sans « secret » ni « password »), tandis que Bandit signale d'autres problèmes de code que gitleaks ne cherche pas (voir 3.4).

### Procédure de remédiation si les secrets étaient réels (étape 2)

Ordre d'exécution :
1. **Révoquer immédiatement** les secrets exposés (clé d'accès AWS : désactiver puis supprimer ; `SECRET_KEY` : en générer une nouvelle). C'est la première action, avant toute modification du code : tant que la clé est valide, elle est exploitable. La règle R1 impose la révocation sous 24 heures.
2. **Prévenir** : le RSSI et l'équipe sécurité, le responsable du service concerné (propriétaire du compte de stockage), et le DPO si des données personnelles ont pu être touchées.
3. **Vérifier l'absence d'usage frauduleux** : consulter les journaux d'audit du fournisseur (par exemple CloudTrail pour AWS) sur la période d'exposition, rechercher les accès inhabituels (IP, régions, appels non prévus), vérifier la facturation et les ressources créées. Pour la `SECRET_KEY`, les sessions ou jetons signés avec l'ancienne valeur sont à invalider.
4. **Remplacer** par de nouveaux secrets stockés hors du code (variables d'environnement, secrets GitHub Environments, idéalement un coffre).
5. **Corriger le code**, puis ajouter les contrôles de prévention (gitleaks en CI et pre-commit, Push protection).
6. **Documenter** l'incident (chronologie, périmètre, décisions).

**Faut-il réécrire l'historique Git ?**
- Avantages : les valeurs disparaissent de l'historique visible, ce qui réduit l'exposition future et fait passer les analyses sur tout l'historique.
- Risques : opération destructrice (push forcé, interdit sur `main` par nos règles), qui casse les clones, les forks et les PR ouvertes et nécessite une coordination de toute l'équipe ; risque d'erreur.
- Ce que cela ne résout pas : le dépôt étant public, les secrets ont pu être copiés (forks, caches, clones, archives) dès leur publication. Seule la **révocation** neutralise le risque. La réécriture est donc secondaire, utile pour l'hygiène du dépôt, jamais suffisante seule.

Décision retenue : révoquer d'abord, ne pas réécrire l'historique (secrets déjà révoqués, empreintes listées dans `.gitleaksignore`). [À ADAPTER si vous avez fait un autre choix.]

### Externalisation des secrets (étape 3)

Dans `app/config.py`, chaque valeur en dur est remplacée par `os.environ.get("NOM", "")`. Un secret d'environnement `SECRET_KEY` a été ajouté à l'environnement `production` (Settings › Environments) et transmis au conteneur par `scripts/deploy.sh` (`-e SECRET_KEY`) via `env:` dans le job. Les tests ont été relancés pour vérifier qu'ils passent toujours.

### gitleaks en CI et en pre-commit (étape 4)

- Job `secrets` dans `security.yml` avec `fetch-depth: 0` pour analyser **tout l'historique**.
- **Pourquoi le job échoue encore après avoir retiré les secrets ?** Parce que gitleaks analyse l'historique complet, pas seulement le dernier commit : les anciennes valeurs restent présentes dans les commits passés. Le job ne passe au vert que si ces détections sont explicitement ignorées.
- `.gitleaksignore` liste les empreintes (`Fingerprint`) des secrets révoqués, avec un commentaire indiquant la date de révocation. Ce fichier est acceptable uniquement parce que les secrets sont révoqués.
- `.pre-commit-config.yaml` avec le hook gitleaks, activé par `pre-commit install`. Un faux jeton `ghp_` suivi de 36 caractères a été refusé au commit : [À JOINDRE : capture].
- Secret Protection et Push protection activés dans Settings › Code security : [À CONFIRMER].

La bonne procédure en cas de secret réellement exposé consiste d’abord à le révoquer ou le renouveler, puis à vérifier les éventuelles utilisations non autorisées. La suppression de la valeur dans le dernier commit ne suffit pas nécessairement, car l’ancienne valeur peut rester présente dans l’historique Git.

## 3.2 Intégration des contrôles de sécurité dans GitHub Actions

Un workflow de sécurité a été mis en place dans `.github/workflows/security.yml`.

Les contrôles configurés couvrent plusieurs catégories :
- **Gitleaks** pour rechercher les secrets ;
- **Semgrep** pour l’analyse statique du code ;
- **Bandit** pour détecter des problèmes de sécurité dans le code Python ;
- **pip-audit** pour analyser les dépendances Python ;
- **Trivy** pour analyser les dépendances et l’image Docker ;
- la génération d’un SBOM au format CycloneDX, destiné à être archivé comme artefact.

Déclencheurs : push et pull request sur `main`, planification hebdomadaire (`cron: "0 6 * * 1"`) et `workflow_dispatch`. Les jobs s'exécutent en parallèle.

| Job | Outil | Bloquant ? |
|---|---|---|
| `secrets` | gitleaks | Oui |
| `sast` | Semgrep, résultat SARIF envoyé à Code scanning | Non (rapport) |
| `bandit` | Bandit, `--severity-level medium` | Oui |
| `sca` | pip-audit et Trivy (fs, HIGH et CRITICAL, `ignore-unfixed`) | Oui |
| `image` | Trivy sur l'image, puis SBOM CycloneDX archivé 90 jours | Oui |

Les contrôles `secrets`, `bandit`, `sca` et `image` ont été ajoutés aux vérifications requises de la branche `main`.

Cette organisation permet d’exécuter des contrôles de sécurité automatiquement et de bloquer l’intégration lorsque certains contrôles obligatoires échouent.

## 3.3 Durcissement des workflows

Les workflows GitHub Actions ont été renforcés en appliquant plusieurs principes :
- limiter les permissions accordées aux workflows et aux jobs ;
- désactiver la persistance des identifiants Git lorsque le job n’a pas besoin de modifier le dépôt ;
- épingler certaines actions sur un SHA de commit complet plutôt que d’utiliser uniquement un tag mutable ;
- éviter d’injecter directement des données d’événements GitHub non fiables dans des commandes shell.

Dependabot a également été configuré pour suivre les dépendances Python, les GitHub Actions et l’image Docker.

Détail : `permissions: {}` au niveau du workflow puis droits par job, `persist-credentials: false` sur `actions/checkout` pour les jobs qui ne poussent pas, `actions/checkout` et `actions/setup-python` épinglées par SHA de commit complet (version en commentaire), et aucune commande `run:` n'utilise directement `${{ github.event... }}` (risque d'injection de commande). Dependabot est configuré avec une fréquence hebdomadaire ; ses PR ont été observées sans être fusionnées.

## 3.4 Vulnérabilités détectées pendant l’analyse

Les premiers contrôles ont mis en évidence plusieurs points à corriger.

### Détections Gitleaks

Deux détections ont été remontées dans `app/config.py` :
- `aws-access-token` ;
- `generic-api-key`.

Elles ont conduit à examiner les valeurs concernées et la manière de gérer les secrets dans l’application.

### Problèmes détectés dans le code initial

| Outil | Règle | Fichier | Sévérité | Problème |
|---|---|---|---|---|
| gitleaks | `aws-access-token` | `app/config.py` | Élevée | Identifiant d'accès AWS en dur |
| gitleaks | `generic-api-key` | `app/config.py` | Élevée | Clé secrète en dur |
| Bandit | B105 (chaîne de mot de passe codée en dur) | `app/config.py` | Basse à moyenne selon l'outil | `SECRET_KEY` et clé secrète de stockage en dur |
| Bandit / Semgrep | injection SQL (B608) | `app/routes.py` (recherche) | Moyenne | Requête construite par concaténation avec le paramètre `q` |
| Bandit / Semgrep | désérialisation non sûre (B506) | `app/routes.py` (import YAML) | Moyenne à haute | `yaml.load` avec `yaml.Loader` permet l'exécution de code |
| Bandit / Semgrep | Flask en mode debug (B201), écoute sur toutes les interfaces (B104) | `wsgi.py` | Haute (debug), moyenne (écoute) | Console de debug exposée |
| pip-audit / Trivy | CVE sur dépendances | `requirements.txt` | Hautes et critiques selon le paquet | Flask 3.0.3, Werkzeug 3.0.3, Jinja2 3.1.4, requests 2.31.0 (au total 25 alertes pip-audit) |

[À VÉRIFIER : les sévérités et identifiants exacts dans les sorties réelles des outils et dans Security › Code scanning.]

### Alerte Trivy sur setuptools

L’analyse de l’image Docker a détecté la vulnérabilité **CVE-2025-47273**, associée à `setuptools`.

Le rapport Trivy indique :
- sévérité : `HIGH` ;
- version détectée comme installée : `70.3.0` ;
- version corrigée indiquée : `78.1.1` ;
- composant : `setuptools`.

Un point de diagnostic particulier a été identifié : dans le conteneur, Python et `pip show setuptools` indiquent pourtant la version `84.2.1`, située dans `/usr/local/lib/python3.15/site-packages`. Le rapport Trivy mentionne également le fichier de métadonnées `setuptools-84.2.1.dist-info/METADATA`, sans vulnérabilité associée à cette entrée.

Le rapport JSON de Trivy identifie toutefois un paquet `setuptools@70.3.0` et associe la détection à une couche précise de l’image. Les sorties de l’inspection des couches Docker (`docker image inspect` et `docker history`) doivent permettre de poursuivre l’analyse de cette différence. À ce stade, l’origine exacte de la version `70.3.0` détectée par Trivy n’est pas établie.

## 3.5 Correction des failles dans le code

Les corrections ont été réalisées sur une branche de sécurité.

### Recherche de tâches et injection SQL

La requête de recherche utilise un paramètre SQL :
```python
query = "SELECT * FROM tasks WHERE title LIKE ?"
rows = get_db().execute(query, (f"%{q}%",)).fetchall()
```

La valeur fournie par l’utilisateur est donc transmise comme paramètre et non concaténée directement dans la requête SQL.

Un test de non-régression a été ajouté pour vérifier qu’une entrée conçue pour modifier la logique de la requête ne renvoie pas toutes les tâches.

### Import YAML

La route d’import utilise `yaml.safe_load` au lieu d’un chargement YAML non sécurisé.

La fonction a également été renforcée pour :
- intercepter les erreurs YAML et retourner une réponse HTTP `400` ;
- convertir un contenu vide en liste vide ;
- refuser un contenu dont la structure principale n’est pas une liste ;
- insérer les éléments après validation de la structure.

Un test vérifie le rejet d’un contenu YAML utilisant une construction Python non autorisée.

### Méthode appliquée (échec puis succès)

Pour chaque faille, le test de non-régression a été écrit d'abord et a **échoué sur l'ancien code**, puis a **réussi après la correction** : [À COMPLÉTER : sortie `pytest` en échec, puis en succès].

### Configuration du serveur Flask

Le fichier `wsgi.py` a été modifié afin que le serveur de développement Flask n’écoute plus sur toutes les interfaces. Le mode debug reste désactivé.

Le conteneur continue d’utiliser Gunicorn pour servir l’application sur `0.0.0.0:8000`, ce qui est distinct du serveur de développement Flask.

## 3.6 Tests de non-régression

Un fichier `tests/test_security.py` a été ajouté avec trois tests :
1. test de protection de la recherche contre une injection SQL ;
2. test du rejet d’un contenu YAML dangereux ;
3. test de configuration du serveur WSGI.

Les résultats locaux communiqués sont :
- `pytest tests/test_security.py -v` : **3 tests réussis** ;
- `pytest -v` : **12 tests réussis** ;
- `ruff check .` : **All checks passed!** après correction d’un problème de fin de ligne dans le fichier de tests.

Ces tests permettent de vérifier que les corrections de sécurité ne régressent pas lors de modifications ultérieures.

### Mise à jour des dépendances (étape 10)

`pip-audit -r requirements.txt` signalait 25 alertes sur 4 paquets. Versions retenues, sans vulnérabilité connue à la date de la vérification :

| Paquet | Avant | Après |
|---|---|---|
| Flask | 3.0.3 | 3.1.3 |
| Werkzeug | 3.0.3 | 3.1.9 |
| Jinja2 | 3.1.4 | 3.1.6 |
| requests | 2.31.0 | 2.33.0 |
| gunicorn, PyYAML | inchangés | inchangés |

Après la mise à jour, `pip-audit` ne remonte plus rien et les tests passent.

### Exception documentée (étape 11)

Le fichier `.trivyignore` contient une exception **fictive** (`CVE-2025-00000`, avec `exp:` à 30 jours) pour démontrer le format imposé par la règle R8 : identifiant, justification, validé par, date, expiration. [Si l'alerte `CVE-2025-47273` sur `setuptools` reste sans solution, documentez-la ici à la place, avec une vraie justification, uniquement si aucun correctif n'est applicable.]

## 3.7 État de la CI après corrections

Après les corrections, les contrôles suivants ont été indiqués comme réussis dans GitHub Actions :
- Semgrep / Code scanning ;
- Bandit ;
- SAST ;
- SCA (`pip-audit` et Trivy sur le système de fichiers) ;
- Ruff.

Le contrôle de sécurité de l’image Docker reste le point bloquant identifié. Trivy continue de signaler `CVE-2025-47273` sur `setuptools@70.3.0`, malgré la présence de métadonnées de `setuptools 84.2.1` dans l’image.

L’analyse des couches Docker constitue donc le diagnostic restant pour expliquer précisément cette détection et résoudre l’échec du job `image`.

---

# 3 bis. Matrice de conformité PSSI

| Règle | Contrôle automatisé | Où dans le pipeline | Preuve produite | Limite ou risque résiduel |
|---|---|---|---|---|
| R1 Aucun secret dans le code ni l'historique, révocation sous 24 h | gitleaks (CI et pre-commit), Secret Protection et Push protection | `security.yml` job `secrets` (`fetch-depth: 0`), hook pre-commit | Logs du job, capture du commit refusé, alertes GitHub | `.gitleaksignore` masque des secrets déjà exposés : la révocation reste manuelle et le délai de 24 h n'est pas vérifié. Détection par motifs : un secret sans format reconnaissable peut passer. |
| R2 Revue par une personne distincte, approbation tracée | Protection de `main` (PR obligatoire, approbation, CODEOWNERS), approbation de l'environnement `production` | Réglages du dépôt, `cd.yml` | Historique des PR, capture d'attente d'approbation | En travail individuel, la revue par une personne distincte n'est pas garantie (0 approbation). Un contournement par un administrateur n'est pas possible si la bypass list est vide. |
| R3 Aucune vulnérabilité haute ou critique avec correctif | pip-audit, Trivy fs et image (`ignore-unfixed`, `exit-code: 1`), Dependabot | `security.yml` jobs `sca` et `image` | Logs de scan, PR Dependabot | Les CVE sans correctif sont ignorées par conception. Une CVE publiée après le dernier scan passe, d'où le scan hebdomadaire. Le job `image` est actuellement en échec (alerte `setuptools`, voir 3.7). |
| R4 Analyse de code à chaque modification, moyenne ou plus bloquante | Bandit (bloquant), Semgrep (rapport) | `security.yml` jobs `bandit` et `sast` | Logs Bandit, `semgrep.sarif` dans Code scanning | Semgrep n'est pas bloquant : une anomalie moyenne vue uniquement par Semgrep ne bloque pas (partiellement non conforme). Proposition : rendre Semgrep bloquant ou ajouter CodeQL. |
| R5 Image de base minimale, sans root, analysée avant publication | Dockerfile (`slim`, `USER` 10001), Trivy image | Dockerfile, `security.yml` job `image` | Dockerfile, log Trivy | Pas de contrôle automatisé de `USER` ni de la base (proposition : hadolint ou Trivy misconfig). Le scan de l'image est dans `security.yml` et non bloquant avant la publication de `cd.yml` : à vérifier. |
| R6 SBOM pour chaque version livrée | Trivy, format CycloneDX | `security.yml` job `image`, `upload-artifact` (90 jours) | Artefact SBOM | Produit à chaque exécution, non rattaché explicitement à une version taguée. Supprimé après 90 jours. |
| R7 Moindre privilège, secrets dans un coffre | `permissions: {}` puis droits par job, `persist-credentials: false`, actions épinglées par SHA, Dependabot (github-actions) | Tous les workflows | Fichiers YAML | Les secrets sont dans GitHub Environments et non dans un vrai coffre (Vault, gestionnaire cloud) : partiellement conforme. |
| R8 Dérogations justifiées, validées par le RSSI, 30 jours maximum | `.trivyignore` avec `exp:` | Étapes Trivy (`trivyignores`) | Fichier `.trivyignore` commenté | L'expiration est automatique, mais la validation RSSI n'est qu'un commentaire non vérifié. `.gitleaksignore` n'a pas d'expiration. |
| R9 Tests de sécurité dynamiques en recette | **Non couverte** | — | — | Proposition : job OWASP ZAP baseline contre l'environnement de recette avant la production (prévu au Jour 4). |
| R10 Journaux et preuves conservés au moins 90 jours | Rétention des artefacts (`retention-days: 90`), rétention des logs Actions | `upload-artifact`, réglages Actions | Artefacts SBOM et rapports | 90 jours est le minimum : pas d'archivage long terme. À vérifier dans Settings › Actions. |

[À VÉRIFIER avant de rendre : chaque ligne contre votre dépôt réel (en particulier R5, R10 et l'ordre des jobs dans `cd.yml`).]

---

# 4. Bilan général

Les trois TP ont permis de construire progressivement les éléments essentiels d’une chaîne CI/CD :

| Domaine | Travaux réalisés |
|---|---|
| Gestion du code | Dépôt GitHub, branches, commits et Pull Requests |
| Contrôle des changements | Protection de `main` et contrôles obligatoires |
| Intégration continue | GitHub Actions, Ruff, Pytest, matrice Python et rapport de tests |
| Application | Ajout du champ priorité et tests associés |
| Conteneurisation | Dockerfile multi-stage, utilisateur non privilégié, Gunicorn et healthcheck |
| Sécurité du code | Gitleaks, Semgrep, Bandit et tests de non-régression |
| Dépendances et image | pip-audit, Trivy et génération d’un SBOM |
| Durcissement CI/CD | Permissions limitées, actions épinglées et Dependabot |

Le principal apport de ces travaux est l’automatisation des contrôles avant intégration du code. Les erreurs fonctionnelles et les problèmes de sécurité peuvent ainsi être détectés plus tôt, tandis que les règles de protection limitent les changements non vérifiés.

Le dernier point technique à résoudre concerne l’analyse Trivy de l’image Docker : la version de `setuptools` signalée par Trivy ne correspond pas à la version visible lors de l’inspection Python dans le conteneur. Il est nécessaire de terminer l’analyse des couches de l’image avant de considérer le contrôle `image` comme validé.

---

# 5. Éléments restant à renseigner avec les preuves du dépôt

Les passages marqués **[À COMPLÉTER]** ou **[À VÉRIFIER]** ci-dessus dépendent de mesures ou de captures que seul votre dépôt contient :

- [ ] Capture d'une Pull Request et de sa revue (avec commentaire du relecteur).
- [ ] Durées du job CI et de `pip install` (sans cache, premier et second passage).
- [ ] Délai entre le push et la détection du test en échec.
- [ ] Capture du blocage d'une PR dont les tests échouent.
- [ ] Tailles des images Docker comparées (slim et complète).
- [ ] Digest SHA256 de l'image `1.0.0` publiée sur GHCR et tags publiés.
- [ ] Captures de l'approbation en production et du résumé de déploiement.
- [ ] Heures de décision et de test de fumée du rollback, temps de restauration.
- [ ] Correspondance exacte fichier, ligne et règle des détections gitleaks.
- [ ] Capture du commit refusé par le hook pre-commit (faux jeton `ghp_`).
- [ ] Sorties de `pytest` en échec puis en succès pour les tests de non-régression.
- [ ] Inventaire final des alertes de Security › Code scanning.
- [ ] Sorties de `docker image inspect` et `docker history` pour identifier la couche liée à `setuptools@70.3.0` (job `image` encore en échec).
