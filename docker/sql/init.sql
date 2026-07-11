-- =============================================================================
-- init.sql — Initialisation de la base "etudiants" + démonstration CRUD
--
-- Projet  : System Architect Lab (Introduction aux Systèmes d'Exploitation)
-- Étape 3 : Infrastructure et conteneurisation
--
-- Ce script est exécuté AUTOMATIQUEMENT par le conteneur MySQL au premier
-- démarrage (mécanisme /docker-entrypoint-initdb.d). Il ne se relance PAS
-- aux démarrages suivants : les données déjà présentes dans le volume
-- Docker sont conservées — c'est la preuve de la persistance.
--
-- Vérification manuelle :
--   docker compose exec mysql mysql -u etudiant -petudiant_secret etudiants
--   mysql> SELECT * FROM etudiants;
-- =============================================================================

-- La base "etudiants" a déjà été créée par la variable MYSQL_DATABASE du
-- docker-compose.yml ; on la sélectionne comme base de travail.
USE etudiants;

-- =============================================================================
-- CRÉATION DE LA STRUCTURE
-- =============================================================================
CREATE TABLE IF NOT EXISTS etudiants (
    id          INT AUTO_INCREMENT PRIMARY KEY,   -- identifiant unique auto-généré
    matricule   VARCHAR(20)  NOT NULL UNIQUE,     -- numéro étudiant (pas de doublon)
    nom         VARCHAR(50)  NOT NULL,
    prenom      VARCHAR(50)  NOT NULL,
    filiere     VARCHAR(50)  NOT NULL,
    moyenne     DECIMAL(4,2) DEFAULT NULL,        -- ex: 14.50 (NULL = pas encore notée)
    inscrit_le  TIMESTAMP    DEFAULT CURRENT_TIMESTAMP
);

-- =============================================================================
-- C — CREATE : insertion des données initiales
-- =============================================================================
INSERT INTO etudiants (matricule, nom, prenom, filiere, moyenne) VALUES
    ('LIU-2026-001', 'Benali',   'Sara',    'Informatique',  15.50),
    ('LIU-2026-002', 'Haddad',   'Karim',   'Informatique',  12.75),
    ('LIU-2026-003', 'Mansouri', 'Lina',    'Réseaux',       17.00),
    ('LIU-2026-004', 'Trabelsi', 'Youssef', 'Réseaux',       10.25),
    ('LIU-2026-005', 'Chettibi', 'Amine',   'Informatique',  NULL);

-- =============================================================================
-- R — READ : lectures avec filtres et agrégats
-- =============================================================================
-- Lecture simple : tous les étudiants.
SELECT * FROM etudiants;

-- Lecture filtrée : les étudiants d'Informatique ayant la moyenne (>= 10).
SELECT matricule, nom, prenom, moyenne
FROM etudiants
WHERE filiere = 'Informatique' AND moyenne >= 10
ORDER BY moyenne DESC;

-- Lecture agrégée : moyenne générale par filière
-- (AVG ignore les valeurs NULL, donc Amine n'est pas compté).
SELECT filiere, COUNT(*) AS effectif, ROUND(AVG(moyenne), 2) AS moyenne_filiere
FROM etudiants
GROUP BY filiere;

-- =============================================================================
-- U — UPDATE : modification de données existantes
-- =============================================================================
-- L'étudiant sans note reçoit sa moyenne après délibération.
UPDATE etudiants
SET moyenne = 13.00
WHERE matricule = 'LIU-2026-005';

-- Rattrapage : +1 point pour les étudiants de Réseaux sous la moyenne.
UPDATE etudiants
SET moyenne = moyenne + 1
WHERE filiere = 'Réseaux' AND moyenne < 10;

-- =============================================================================
-- D — DELETE : suppression ciblée
-- =============================================================================
-- Un étudiant se désinscrit : suppression par matricule (clé UNIQUE,
-- donc on est certain de ne supprimer qu'UNE seule ligne).
DELETE FROM etudiants
WHERE matricule = 'LIU-2026-002';

-- =============================================================================
-- ÉTAT FINAL — visible dans les journaux : docker compose logs mysql
-- =============================================================================
SELECT 'État final de la table :' AS info;
SELECT * FROM etudiants;
