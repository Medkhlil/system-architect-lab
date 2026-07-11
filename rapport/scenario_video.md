# Scénario de la vidéo de démonstration (3 minutes max)

> Exigence du sujet (2.3) : « Support vidéo (3 min) illustrant le déploiement
> de la stack et l'intégrité des services ».
> Outil d'enregistrement conseillé : la barre de jeu Windows (Win+Alt+R)
> ou OBS Studio. Préparer un terminal en plein écran, police agrandie.

## Avant d'enregistrer (hors caméra)
- `docker compose down -v` dans docker/ → on part de zéro (le déploiement
  complet, images déjà téléchargées, prend ~30 s).
- Fermer les fenêtres inutiles, vider le terminal (`clear` / `cls`).

## Minutage

**0:00 – 0:20 — Introduction (voix off ou titre à l'écran)**
« Démonstration du déploiement de notre architecture distribuée :
un serveur MySQL et un serveur Apache orchestrés par docker-compose. »
Montrer rapidement l'arborescence du projet dans VS Code.

**0:20 – 1:00 — Déploiement de la stack**
```
docker compose up -d
docker compose ps
```
Commenter : MySQL passe « healthy » AVANT qu'Apache ne démarre
(healthcheck + depends_on). C'est l'« intégrité des services » demandée.

**1:00 – 1:40 — Preuve que les services fonctionnent**
- Navigateur : http://localhost:8080 → page du projet servie par Apache.
- Terminal :
```
docker compose exec mysql mysql -u etudiant -petudiant_secret etudiants -e "SELECT * FROM etudiants;"
```
Commenter : la base « etudiants » a été créée et remplie AUTOMATIQUEMENT
par init.sql au premier démarrage (montrer les effets du CRUD : l'étudiant
supprimé, la note mise à jour).

**1:40 – 2:30 — Preuve de persistance (le moment fort)**
```
docker compose down        # destruction des conteneurs
docker compose up -d       # recréation complète
docker compose exec mysql mysql -u etudiant -petudiant_secret etudiants -e "SELECT * FROM etudiants;"
```
Commenter : les conteneurs ont été détruits, mais les données ont survécu
grâce au volume Docker `donnees_mysql`.

**2:30 – 3:00 — Conclusion**
Récapituler : déploiement en une commande, initialisation automatique,
orchestration avec healthcheck, persistance par volume. Fin.

## Conseils
- Répéter une fois à blanc avant d'enregistrer.
- Parler pendant que les commandes s'exécutent (pas de silence).
- Si une commande est lente au montage, accélérer la vidéo sur ce passage.
