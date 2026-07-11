# Plan du rapport technique (10 pages max)

> Squelette à remplir au fur et à mesure du projet.
> Objectif : chaque section doit répondre à « qu'avons-nous fait, pourquoi, et
> qu'avons-nous appris ? » — pas seulement décrire le code.

## Page de garde (non comptée)
- Titre du projet, noms des membres, cours (Introduction aux SE — LIU), date.

## 1. Introduction (≈ 0,5 page)
- Contexte : pourquoi l'automatisation, l'ordonnancement et la conteneurisation
  sont les trois compétences clés d'un administrateur système.
- Objectifs du projet et répartition des rôles (renvoyer à la matrice).

## 2. Étape 1 — Automatisation Shell (≈ 2 pages)
- Architecture du script `admin_systeme.sh` (menu interactif vs arguments).
- Choix techniques : gestion d'erreurs (`set -euo pipefail`), vérification root,
  validation des entrées utilisateur.
- Captures d'écran : création d'un compte, application d'un quota, chmod/chown.
- Difficultés rencontrées et solutions.

## 3. Étape 2 — Modélisation d'ordonnancement (≈ 2,5 pages)
- Rappel théorique court : SRTF (préemptif) vs Round Robin (quantum).
- Jeu de données choisi (tableau : PID, arrivée, burst).
- Diagrammes de Gantt générés (insérer gantt_srtf.png et gantt_rr.png).
- Tableau comparatif : temps d'attente moyen, temps de rotation moyen.
- Analyse : quel algorithme gagne, dans quel contexte, et pourquoi
  (famine possible en SRTF, équité du RR, impact du quantum).

## 4. Étape 3 — Infrastructure et conteneurisation (≈ 2,5 pages)
- Schéma de l'architecture (MySQL + Apache + réseau Docker + volume).
- Explication du docker-compose.yml service par service.
- Initialisation automatique de la base "etudiants" et démonstration CRUD.
- Preuve de persistance : `docker compose down` puis `up` → les données restent.

## 5. Protocoles de tests (≈ 1 page) — EXIGÉ EXPLICITEMENT PAR LE SUJET
Pour chaque étape, décrire : QUOI on teste, COMMENT, et le RÉSULTAT obtenu.
- Étape 1 : test nominal (création d'un compte), test d'erreur (nom invalide
  rejeté par la regex → preuve de robustesse), test des permissions (ls -ld).
- Étape 2 : vérification manuelle du Gantt SRTF (les processus courts P2/P5
  ont 0 attente), cohérence somme des bursts = fin du dernier processus (28).
- Étape 3 : healthcheck "healthy", HTTP 200 sur :8080, SELECT après init,
  test de persistance (down/up → les données survivent au conteneur).

## 6. Bilan et matrice de contribution (≈ 1 page)
- Ce que chaque membre a appris.
- Matrice de contribution (reprise du README, éventuellement détaillée).

## 7. Conclusion (≈ 0,5 page)
- Synthèse : le lien entre les trois étapes (du système isolé au système distribué).
- Ouvertures possibles (ex : Ansible pour l'étape 1, MLFQ pour l'étape 2,
  Kubernetes pour l'étape 3).

## Annexes (si la place le permet)
- Extraits de code commentés jugés importants pour la soutenance.
