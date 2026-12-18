## Jour 4 – DAST, non-régression, performance du pipeline

### Étape 1 · DAST (ZAP baseline)
Workflow `.github/workflows/dast.yml` : déclenché après `CD` (si succès) et manuellement ; build de l'image, démarrage, création d'une tâche, scan baseline, rapports archivés (artefact `rapport-zap`).

Décisions sur les alertes (à compléter avec TON rapport HTML, une ligne par alerte) :

| ID ZAP | Alerte | Décision | Justification (lien PSSI R9) |
|---|---|---|---|
| 10021 | X-Content-Type-Options manquant | FAIL | Permet le MIME sniffing ; correctif trivial, donc bloquant |
| 10038 | CSP non définie | FAIL | Défense en profondeur contre l'injection de contenu ; correctif trivial |
| 10049 | Contenu non stockable | IGNORE | Informatif ; `no-store` est voulu pour une API JSON |
| … | (autres alertes du rapport) | | |

Capture : rapport HTML avant correction : `docs/zap-avant.png`

### Étape 2 · Correction et non-régression
- `@app.after_request` dans `app/__init__.py` : `X-Content-Type-Options: nosniff`, `Content-Security-Policy: default-src 'none'`, `Cache-Control: no-store`.
- `tests/test_en_tetes.py` : vérifie les 3 en-têtes sur 7 requêtes (succès, 400, 404, route inconnue).
- Scan relancé : passe. Capture : `docs/zap-apres.png`

### Étape 3 · IAST pédagogique
**Fonctionnement (5 lignes)** : le test remplace `routes.get_db` par une sonde qui enveloppe la connexion SQLite et intercepte chaque `execute()` (le puits, sink). Il envoie une valeur marqueur `ZZTAINTZZ` par les trois points d'entrée (source) : corps JSON, paramètre `q`, corps d'import. Si le marqueur se retrouve dans le texte SQL, et non dans les paramètres liés, la donnée a atteint la requête par concaténation (flux source → puits sans assainissement) : injection possible. Contrairement au SAST, il observe l'exécution réelle ; contrairement au DAST, il voit l'intérieur de l'appel.

**Échec sur le code de départ** : `git switch -c iast-depart <premier-commit>` (ou `git stash`), puis `pytest tests/test_iast.py` → échec sur `/tasks/search` (concaténation dans `search_tasks`). Capture : `docs/iast-echec.png`
**Succès sur le code corrigé (jour 3)** : requête paramétrée `LIKE ?` → 3/3 verts. Capture : `docs/iast-succes.png`

**Limites : ce que le test ne peut pas détecter**
- `yaml.load` avec `yaml.Loader` (désérialisation dangereuse) : aucune requête SQL en cause ; le test ne regarde que le puits SQL.
- Secrets en dur dans `config.py` : pas un flux d'exécution.
- Dépendances vulnérables (SCA), image Docker, configuration (debug=True).
- Entrées non exercées par le test : seules 3 routes avec un marqueur sont couvertes ; un marqueur transformé (hash, encodage, troncature) ou une injection de second ordre échappe à la détection.
- Autres puits (commandes, fichiers, HTTP sortant) : seuls les `execute()` sont instrumentés.

### Étape 4 · Performance du pipeline
| Workflow | Durée avant | Optimisation | Durée après |
|---|---|---|---|
| CI | … | paths-ignore (docs, *.md), cache pip, concurrency, timeout-minutes | … |
| Sécurité | … | concurrency, timeout-minutes | … |
| CD | … | cache Docker gha (déjà en place, vérifier le hit) | … |
| DAST | … | cache gha de l'image, timeout-minutes | … |

Relevé : `gh run list --workflow ci.yml --limit 10` ou onglet Actions (durée de chaque run).

### Étape 5 · DORA et SLO
Sortie de `python scripts/dora.py --jours 7` :
```
(coller la sortie)
```
Critique des hypothèses du script :
- Déploiement = exécution CD réussie, production incluse : un run réussi peut ne déployer que la recette ou être un simple rerun ; ici la « production » est simulée sur le runner.
- Échec = CD en échec ou rollback : un CD en échec n'est pas forcément un incident en production (il échoue avant), et un incident peut survenir sans rollback.
- Délai = date du commit → fin du CD : prend `headSha`, donc le dernier commit d'un merge, pas le plus ancien de la PR ; le temps d'approbation humaine est inclus.
- Restauration = durée du workflow de rollback, et non de l'incident réel (détection et décision exclues).
- Fenêtre de 7 jours et 200 runs : trop petit pour être statistiquement fiable.
Pour une vraie équipe : relier les déploiements aux incidents (outil de tickets/monitoring), compter par environnement, mesurer depuis le premier commit de la PR, sur 30 à 90 jours, et suivre la tendance plutôt qu'une valeur ponctuelle.

### Étape 6 · Analyse de cause d'un échec
(Choisir un échec réel de ta semaine : voir plan ci-dessous)
1. Symptôme : workflow / job / étape / message (capture)
2. Composant défaillant : code | dépendance | outil | configuration | infrastructure
3. Cinq pourquoi : 1) … 2) … 3) … 4) … 5) … → cause principale
4. Correction appliquée + contrôle ajouté
