# Guide de soutenance — System Architect Lab

> Document de révision pour la présentation orale. À relire la veille.

## 1. La démarche de réalisation (à raconter en intro)

Le projet a été construit en 5 phases, visibles dans l'historique Git :
1. **Fondation** : structure du dépôt + README (le "contrat" du projet)
2. **Étape 1** : script Bash, sécurité d'abord (validation avant action)
3. **Étape 3** : infrastructure Docker (MySQL + Apache)
4. **Étape 2** : simulateur d'ordonnancement Python
5. **Tests réels** : chaque partie exécutée et vérifiée (Python sur Windows,
   Docker en conditions réelles avec preuve de persistance, Bash dans WSL Ubuntu)

Message clé : on ne code pas tout puis on teste à la fin —
on construit et on vérifie étape par étape.

## 2. Chaque partie en une phrase

- **Bash** : automatiser l'administration (comptes, quotas, permissions),
  avec deux modes (menu / arguments) et validation de sécurité des entrées.
- **Python** : comparer deux stratégies d'ordonnancement CPU —
  SRTF (optimal mais risque de famine) vs Round Robin (équitable mais plus lent).
  Résultat : attente moyenne 6,40 vs 12,80.
- **Docker** : déployer MySQL + Apache en une commande, base initialisée
  automatiquement (CRUD), données persistantes grâce au volume.

## 3. Plan de présentation (12-15 min)

1. Introduction + répartition des rôles (1 min)
2. Démo Bash : menu, arguments, REJET d'un nom malveillant (3 min)
3. Démo Python : Gantt côte à côte, préemption, chiffres, compromis (4 min)
4. Démo Docker en direct ou vidéo : up → web → SELECT → down/up → persistance (4 min)
5. Conclusion : automatique, compris, reproductible (1 min)

Règles d'or :
- Chaque membre présente SA partie (cohérence avec la matrice de contribution)
- Ne jamais lire le code : dire ce qu'il FAIT et POURQUOI
- Démo qui plante = vidéo et captures en secours, on ne panique pas

## 4. Questions probables et réponses courtes

**SRTF vs SJF ?**
SJF choisit le plus court au départ, sans interruption. SRTF est sa version
préemptive : il réévalue à chaque instant le temps RESTANT.

**Quantum très grand / très petit ?**
Très grand → RR devient FIFO. Très petit → trop de changements de contexte,
le CPU passe son temps à commuter au lieu de travailler.

**Pourquoi set -euo pipefail ?**
-e : une commande échoue → le script s'arrête (pas d'état incohérent).
-u : variable non définie → erreur (attrape les fautes de frappe).
pipefail : l'échec au début d'un pipe n'est plus masqué.

**Injection de commande ?**
Un nom comme "a;rm -rf /" contiendrait une commande cachée. Notre regex
^[a-z_][a-z0-9_-]{0,31}$ le rejette AVANT d'atteindre useradd. Testé et prouvé.

**Quota soft vs hard ?**
Soft = seuil d'avertissement (dépassable pendant la période de grâce).
Hard = plafond absolu. Nous fixons soft à 90 % du hard.

**Pourquoi un volume Docker ?**
Le conteneur est jetable (détruit à chaque down). Le volume vit en dehors :
les données survivent. Démontré dans la vidéo (down → up → données intactes).

**Pourquoi le healthcheck ?**
depends_on garantit l'ordre de LANCEMENT, pas la DISPONIBILITÉ.
Le healthcheck (mysqladmin ping) fait attendre Apache jusqu'à ce que
MySQL accepte vraiment des connexions.

**init.sql se relance à chaque démarrage ?**
Non : uniquement au premier démarrage, quand le volume est vide.
C'est le mécanisme /docker-entrypoint-initdb.d de l'image MySQL.

**Pourquoi forcer les fins de ligne LF ?**
Un script édité sous Windows (CRLF) contient des \r invisibles → erreur
"\r: command not found" sous Linux. Notre .gitattributes force LF sur
les .sh, .sql et .yml.

**Anecdote bonus (montre la maîtrise) :**
Le print final du script Python plantait sous Windows (console cp1252,
incapable d'afficher "→"). Corrigé avec sys.stdout.reconfigure(encoding="utf-8").
Même famille de problèmes que CRLF/LF : les conventions Windows vs Unix.

## 5. Chiffres à connaître par cœur

- 5 processus de test, quantum RR = 2
- Attente moyenne : SRTF 6,40 / RR 12,80 (SRTF optimal pour ce critère)
- P3 (le plus long) attend 17 unités en SRTF → illustration de la famine
- Déploiement Docker complet depuis zéro : ~19 secondes
- Base "etudiants" : 5 INSERT, 2 UPDATE, 1 DELETE → 4 lignes finales
