# System Architect Lab : Linux, l'Ordonnancement et la Conteneurisation

> Mini-projet académique — Introduction aux Systèmes d'Exploitation (LIU)

Ce projet met en pratique trois piliers de l'administration système moderne :

1. **L'automatisation Shell (Bash)** — administrer un système Linux sans intervention
   manuelle répétitive (comptes, quotas, permissions).
2. **L'ordonnancement CPU (Python)** — comprendre comment le noyau choisit quel
   processus exécuter, en comparant deux algorithmes classiques : **SRTF** (préemptif)
   et **Round Robin**.
3. **La conteneurisation (Docker)** — déployer une architecture distribuée
   (base de données + service web) de façon reproductible avec `docker-compose`.

---

## 📁 Structure du dépôt

```
system-architect-lab/
├── README.md               ← ce fichier (documentation d'installation et d'usage)
├── bash/
│   └── admin_systeme.sh    ← script d'administration (comptes, quotas, permissions)
├── python/
│   ├── ordonnancement.py   ← simulation SRTF vs Round Robin + diagrammes de Gantt
│   └── requirements.txt    ← dépendances Python (matplotlib)
├── docker/
│   ├── docker-compose.yml  ← orchestration des services (MySQL + Apache)
│   ├── sql/
│   │   └── init.sql        ← création de la base "etudiants" + opérations CRUD
│   └── www/                ← contenu servi par le serveur HTTP
└── rapport/
    └── plan_rapport.md     ← squelette du rapport technique (10 pages max)
```

---

## 🧰 Prérequis

| Outil | Version conseillée | Utilisé pour |
|-------|--------------------|--------------|
| Linux (ou WSL2 / VM) | Ubuntu 22.04+ | Étape 1 (le script Bash nécessite `root`) |
| Bash | 5.x | Étape 1 |
| Python | 3.10+ | Étape 2 |
| matplotlib | 3.x | Étape 2 (diagrammes de Gantt) |
| Docker + Docker Compose | 24+ / v2 | Étape 3 |

---

## 🚀 Installation et utilisation

### Étape 1 — Automatisation Shell

Le script doit être exécuté **en root** (il crée des utilisateurs et modifie des
permissions système).

```bash
cd bash/
chmod +x admin_systeme.sh

# Mode interactif (menu)
sudo ./admin_systeme.sh

# Mode ligne de commande (exemples)
sudo ./admin_systeme.sh --creer-utilisateur alice
sudo ./admin_systeme.sh --quota alice 500M
sudo ./admin_systeme.sh --permissions /srv/partage alice 750
sudo ./admin_systeme.sh --aide
```

### Étape 2 — Simulation d'ordonnancement

```bash
cd python/
pip install -r requirements.txt
python3 ordonnancement.py
```

Le programme affiche le **temps d'attente moyen** de chaque algorithme dans le
terminal et génère deux diagrammes de Gantt (`gantt_srtf.png`, `gantt_rr.png`).

### Étape 3 — Infrastructure Docker

```bash
cd docker/
docker compose up -d          # démarre MySQL + le serveur HTTP
docker compose ps             # vérifie que les services sont "healthy"

# Tester la base "etudiants" (le script init.sql est exécuté automatiquement)
docker compose exec mysql mysql -u etudiant -p etudiants

# Tester le serveur HTTP
curl http://localhost:8080

docker compose down           # arrêt (les données persistent grâce au volume)
docker compose down -v        # arrêt + suppression du volume (remise à zéro)
```

---

## 👥 Matrice de contribution

*(à compléter avec les membres du groupe)*

| Membre | Rôle principal | Étape 1 (Bash) | Étape 2 (Python) | Étape 3 (Docker) | Rapport |
|--------|----------------|:--------------:|:----------------:|:----------------:|:-------:|
| Membre 1 | Scripting Shell | ✅ | | | ✅ |
| Membre 2 | Simulation CPU | | ✅ | | ✅ |
| Membre 3 | Dockerisation | | | ✅ | ✅ |

---

## 📄 Rapport

Le squelette du rapport technique (10 pages max) se trouve dans
[`rapport/plan_rapport.md`](rapport/plan_rapport.md).

## 📝 Licence

Projet académique — usage pédagogique uniquement.
