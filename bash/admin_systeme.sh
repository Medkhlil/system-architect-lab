#!/usr/bin/env bash
# =============================================================================
# admin_systeme.sh — Script d'administration système automatisée
#
# Projet   : System Architect Lab (Introduction aux Systèmes d'Exploitation)
# Étape 1  : Automatisation Shell
#
# Fonctionnalités :
#   1. Création de comptes utilisateurs (avec répertoire personnel)
#   2. Gestion des quotas disque (limites soft/hard)
#   3. Configuration des privilèges d'accès (chmod / chown)
#
# Deux modes d'utilisation :
#   - Interactif : sudo ./admin_systeme.sh          → affiche un menu
#   - Arguments  : sudo ./admin_systeme.sh --aide   → liste les options
# =============================================================================

# --- Mode strict de Bash -----------------------------------------------------
# set -e : arrête le script si une commande échoue (au lieu de continuer
#          silencieusement avec un système dans un état incohérent)
# set -u : erreur si on utilise une variable non définie (attrape les fautes
#          de frappe comme $utilsateur au lieu de $utilisateur)
# set -o pipefail : dans "cmd1 | cmd2", l'échec de cmd1 n'est plus masqué
#          par la réussite de cmd2
set -euo pipefail

# --- Couleurs pour des messages lisibles -------------------------------------
# \033[...m sont des séquences d'échappement ANSI interprétées par le terminal.
ROUGE='\033[0;31m'
VERT='\033[0;32m'
JAUNE='\033[0;33m'
BLEU='\033[0;34m'
NEUTRE='\033[0m'   # réinitialise la couleur

# --- Fonctions d'affichage ----------------------------------------------------
# Centraliser les messages garantit un format homogène dans tout le script.
# ">&2" envoie les erreurs sur la sortie d'erreur standard (stderr), ce qui
# permet de les séparer de la sortie normale (ex: ./script 2> erreurs.log).
msg_ok()    { echo -e "${VERT}[OK]${NEUTRE} $1"; }
msg_info()  { echo -e "${BLEU}[INFO]${NEUTRE} $1"; }
msg_alerte(){ echo -e "${JAUNE}[ATTENTION]${NEUTRE} $1"; }
msg_erreur(){ echo -e "${ROUGE}[ERREUR]${NEUTRE} $1" >&2; }

# =============================================================================
# VÉRIFICATIONS PRÉALABLES
# =============================================================================

# Le script manipule des comptes et des permissions : il DOIT être root.
# $EUID (Effective User ID) vaut 0 pour root. On vérifie dès le départ pour
# échouer proprement plutôt qu'au milieu d'une opération.
verifier_root() {
    if [[ $EUID -ne 0 ]]; then
        msg_erreur "Ce script doit être exécuté en root. Utilisez : sudo $0"
        exit 1
    fi
}

# Valide un nom d'utilisateur AVANT de le passer à useradd.
# Règle POSIX : commence par une lettre minuscule ou _, puis lettres/chiffres/
# tirets/underscore, 32 caractères max. Cette validation empêche aussi toute
# injection de commande via un nom malveillant (ex: "alice; rm -rf /").
valider_nom_utilisateur() {
    local nom="$1"
    if [[ ! "$nom" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]; then
        msg_erreur "Nom d'utilisateur invalide : '$nom'"
        msg_info "Règle : lettres minuscules, chiffres, - et _ (32 car. max, commence par une lettre)"
        return 1
    fi
    return 0
}

# =============================================================================
# FONCTION 1 : CRÉATION DE COMPTES UTILISATEURS
# =============================================================================
creer_utilisateur() {
    local nom="$1"

    valider_nom_utilisateur "$nom" || return 1

    # "id" retourne 0 si l'utilisateur existe déjà : on évite un doublon.
    # &>/dev/null jette la sortie : seul le code de retour nous intéresse.
    if id "$nom" &>/dev/null; then
        msg_alerte "L'utilisateur '$nom' existe déjà (UID: $(id -u "$nom"))."
        return 1
    fi

    # useradd -m : crée le répertoire personnel /home/nom
    #         -s : définit le shell de connexion
    useradd -m -s /bin/bash "$nom"
    msg_ok "Utilisateur '$nom' créé avec son répertoire /home/$nom"

    # Définition du mot de passe de façon interactive et sécurisée
    # (passwd gère lui-même la double saisie et le masquage).
    msg_info "Définissez le mot de passe de '$nom' :"
    passwd "$nom"

    # On force le changement de mot de passe à la première connexion :
    # bonne pratique quand un administrateur crée le compte pour quelqu'un.
    chage -d 0 "$nom"
    msg_ok "L'utilisateur devra changer son mot de passe à la première connexion."
}

# =============================================================================
# FONCTION 2 : GESTION DES QUOTAS DISQUE
# =============================================================================
# Principe : le quota limite l'espace disque d'un utilisateur sur un système
# de fichiers. Limite "soft" = seuil d'avertissement (dépassable pendant une
# période de grâce) ; limite "hard" = plafond absolu infranchissable.
#
# PRÉREQUIS SYSTÈME (à préparer une fois sur la machine de démo) :
#   1. apt install quota
#   2. ajouter "usrquota" aux options de la partition dans /etc/fstab
#   3. mount -o remount / ; quotacheck -cum / ; quotaon /
definir_quota() {
    local nom="$1"
    local limite="$2"   # exemple attendu : 500M ou 2G

    # L'utilisateur doit exister avant qu'on lui applique un quota.
    if ! id "$nom" &>/dev/null; then
        msg_erreur "L'utilisateur '$nom' n'existe pas."
        return 1
    fi

    # On vérifie que l'outil setquota est installé sur la machine.
    # "command -v" est la méthode POSIX pour tester la présence d'une commande.
    if ! command -v setquota &>/dev/null; then
        msg_erreur "Le paquet 'quota' n'est pas installé. Faites : apt install quota"
        return 1
    fi

    # Validation du format : un nombre suivi de M (mégaoctets) ou G (gigaoctets).
    if [[ ! "$limite" =~ ^[0-9]+[MG]$ ]]; then
        msg_erreur "Format de limite invalide : '$limite' (attendu : 500M, 2G, ...)"
        return 1
    fi

    # Conversion en kilo-octets, l'unité attendue par setquota.
    # ${limite%?} retire le dernier caractère (le M ou le G) → il reste le nombre.
    local nombre="${limite%?}"
    local unite="${limite: -1}"
    local limite_ko
    if [[ "$unite" == "M" ]]; then
        limite_ko=$(( nombre * 1024 ))
    else
        limite_ko=$(( nombre * 1024 * 1024 ))
    fi

    # La limite soft est fixée à 90% de la hard : l'utilisateur est prévenu
    # avant d'être bloqué. Les deux zéros finaux = pas de limite sur le
    # NOMBRE de fichiers (inodes), seulement sur le volume.
    local limite_soft=$(( limite_ko * 90 / 100 ))
    setquota -u "$nom" "$limite_soft" "$limite_ko" 0 0 /

    msg_ok "Quota appliqué à '$nom' : soft=$((limite_soft/1024))M, hard=$limite"
    msg_info "Vérification : quota -u $nom"
}

# =============================================================================
# FONCTION 3 : CONFIGURATION DES PRIVILÈGES (chmod / chown)
# =============================================================================
configurer_permissions() {
    local chemin="$1"
    local proprietaire="$2"
    local mode="$3"     # notation octale, ex: 750

    # Le fichier ou dossier cible doit exister.
    if [[ ! -e "$chemin" ]]; then
        msg_erreur "Le chemin '$chemin' n'existe pas."
        return 1
    fi

    # Le futur propriétaire doit être un utilisateur réel du système.
    if ! id "$proprietaire" &>/dev/null; then
        msg_erreur "L'utilisateur '$proprietaire' n'existe pas."
        return 1
    fi

    # Validation du mode octal : 3 ou 4 chiffres entre 0 et 7.
    # (le 4e chiffre optionnel = bits spéciaux setuid/setgid/sticky)
    if [[ ! "$mode" =~ ^[0-7]{3,4}$ ]]; then
        msg_erreur "Mode invalide : '$mode' (attendu : notation octale, ex: 750)"
        return 1
    fi

    # chown user:groupe — on utilise le groupe principal de l'utilisateur.
    # -R appliquerait récursivement ; ici on ne touche que la cible exacte
    # pour rester prévisible (principe de moindre surprise).
    chown "$proprietaire:$(id -gn "$proprietaire")" "$chemin"
    chmod "$mode" "$chemin"

    msg_ok "Permissions appliquées sur '$chemin' :"
    # ls -ld affiche les permissions effectives : preuve visuelle du résultat.
    ls -ld "$chemin"
}

# =============================================================================
# AIDE (mode arguments)
# =============================================================================
afficher_aide() {
    cat <<AIDE
Utilisation : sudo $0 [OPTION] [ARGUMENTS]

Sans option : lance le menu interactif.

Options :
  --creer-utilisateur NOM          Crée un compte avec /home et mot de passe
  --quota NOM LIMITE               Applique un quota disque (ex: 500M, 2G)
  --permissions CHEMIN USER MODE   chown + chmod (ex: /srv/partage alice 750)
  --aide                           Affiche cette aide

Exemples :
  sudo $0 --creer-utilisateur alice
  sudo $0 --quota alice 500M
  sudo $0 --permissions /srv/partage alice 750
AIDE
}

# =============================================================================
# MENU INTERACTIF
# =============================================================================
menu_interactif() {
    # Boucle infinie : on revient au menu après chaque action,
    # jusqu'à ce que l'utilisateur choisisse "Quitter".
    while true; do
        echo ""
        echo "=========================================="
        echo "   ADMINISTRATION SYSTÈME AUTOMATISÉE"
        echo "=========================================="
        echo "  1) Créer un compte utilisateur"
        echo "  2) Définir un quota disque"
        echo "  3) Configurer des permissions"
        echo "  4) Quitter"
        echo "------------------------------------------"
        # read -r : ne pas interpréter les antislash (lecture "brute")
        # -p : affiche le message sans saut de ligne (prompt)
        read -rp "Votre choix [1-4] : " choix

        case "$choix" in
            1)
                read -rp "Nom du nouvel utilisateur : " nom
                # "|| true" : une erreur de saisie ne doit pas tuer le menu
                # (set -e arrêterait le script sinon) ; on retourne au menu.
                creer_utilisateur "$nom" || true
                ;;
            2)
                read -rp "Utilisateur concerné : " nom
                read -rp "Limite disque (ex: 500M, 2G) : " limite
                definir_quota "$nom" "$limite" || true
                ;;
            3)
                read -rp "Chemin du fichier/dossier : " chemin
                read -rp "Propriétaire : " proprietaire
                read -rp "Mode octal (ex: 750) : " mode
                configurer_permissions "$chemin" "$proprietaire" "$mode" || true
                ;;
            4)
                msg_info "Au revoir."
                exit 0
                ;;
            *)
                msg_alerte "Choix invalide : '$choix'. Entrez un chiffre entre 1 et 4."
                ;;
        esac
    done
}

# =============================================================================
# POINT D'ENTRÉE
# =============================================================================
main() {
    verifier_root

    # $# = nombre d'arguments reçus. Zéro argument → mode interactif.
    if [[ $# -eq 0 ]]; then
        menu_interactif
        return
    fi

    # Mode ligne de commande : on aiguille selon le premier argument.
    # ${2:-} signifie "le 2e argument, ou chaîne vide s'il n'existe pas" :
    # indispensable avec set -u pour tester des arguments optionnels.
    case "$1" in
        --creer-utilisateur)
            [[ -n "${2:-}" ]] || { msg_erreur "Nom manquant. Voir --aide"; exit 1; }
            creer_utilisateur "$2"
            ;;
        --quota)
            [[ -n "${2:-}" && -n "${3:-}" ]] || { msg_erreur "Arguments manquants. Voir --aide"; exit 1; }
            definir_quota "$2" "$3"
            ;;
        --permissions)
            [[ -n "${2:-}" && -n "${3:-}" && -n "${4:-}" ]] || { msg_erreur "Arguments manquants. Voir --aide"; exit 1; }
            configurer_permissions "$2" "$3" "$4"
            ;;
        --aide|-h|--help)
            afficher_aide
            ;;
        *)
            msg_erreur "Option inconnue : '$1'"
            afficher_aide
            exit 1
            ;;
    esac
}

# "$@" transmet tous les arguments du script à la fonction main
# en préservant les espaces éventuels dans chaque argument.
main "$@"
