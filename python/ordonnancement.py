# -*- coding: utf-8 -*-
"""
ordonnancement.py — Comparaison de deux algorithmes d'ordonnancement CPU

Projet  : System Architect Lab (Introduction aux Systèmes d'Exploitation)
Étape 2 : Modélisation d'ordonnancement

Algorithmes comparés :
  - SRTF (Shortest Remaining Time First) : PRÉEMPTIF. À chaque instant, le CPU
    est donné au processus dont le temps d'exécution RESTANT est le plus court.
    Un nouveau processus plus court peut donc interrompre le processus courant.
  - Round Robin : chaque processus reçoit le CPU pendant un QUANTUM de temps
    fixe, puis retourne en fin de file d'attente. Équitable, mais provoque
    davantage de changements de contexte.

Sorties :
  - Tableaux des métriques (temps d'attente et de rotation) dans le terminal
  - Deux diagrammes de Gantt : gantt_srtf.png et gantt_rr.png

Usage : python3 ordonnancement.py
"""

import sys
from collections import deque
from dataclasses import dataclass

# Portabilité Windows : la console Windows utilise par défaut un encodage
# historique (cp1252) incapable d'afficher certains caractères Unicode (→, é...).
# On force la sortie standard en UTF-8, comme sur Linux. Sans cette ligne,
# le script planterait avec UnicodeEncodeError sous Windows.
sys.stdout.reconfigure(encoding="utf-8")

# "Agg" = moteur de rendu SANS interface graphique : matplotlib écrit
# directement les fichiers PNG. Indispensable sur un serveur sans écran
# (et cohérent avec l'esprit "administration système" du projet).
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt


# =============================================================================
# MODÈLE DE DONNÉES
# =============================================================================

@dataclass
class Processus:
    """Un processus tel que vu par l'ordonnanceur.

    pid     : identifiant (ex: "P1")
    arrivee : instant où le processus devient prêt à s'exécuter
    burst   : temps CPU total dont il a besoin (durée d'exécution)
    """
    pid: str
    arrivee: int
    burst: int


# Jeu de données d'exemple : 5 processus aux profils variés
# (courts et longs, arrivées échelonnées) pour que les différences
# entre les deux algorithmes soient bien visibles sur le Gantt.
JEU_DE_DONNEES = [
    Processus("P1", arrivee=0, burst=8),
    Processus("P2", arrivee=1, burst=4),
    Processus("P3", arrivee=2, burst=9),
    Processus("P4", arrivee=3, burst=5),
    Processus("P5", arrivee=5, burst=2),
]

QUANTUM = 2  # quantum du Round Robin (en unités de temps)


# =============================================================================
# ALGORITHME 1 : SRTF (préemptif)
# =============================================================================

def simuler_srtf(processus):
    """Simule SRTF tick par tick.

    Pourquoi tick par tick ? Parce que SRTF est préemptif : l'arrivée d'un
    processus plus court peut interrompre le processus courant À TOUT MOMENT.
    Avancer d'une seule unité de temps à la fois est la façon la plus simple
    et la plus sûre de capturer toutes les préemptions possibles.

    Retourne :
      segments : liste de tuples (pid, debut, duree) pour le Gantt
      fins     : dictionnaire {pid: instant de terminaison}
    """
    # Temps restant de chaque processus (copie : on ne modifie pas l'entrée).
    restant = {p.pid: p.burst for p in processus}
    fins = {}
    segments = []
    t = 0

    while restant:  # tant qu'il reste des processus non terminés
        # Processus déjà arrivés (arrivee <= t) et non terminés.
        prets = [p for p in processus if p.arrivee <= t and p.pid in restant]

        # CPU inactif : aucun processus prêt → on saute directement
        # à la prochaine arrivée (inutile de boucler dans le vide).
        if not prets:
            t = min(p.arrivee for p in processus if p.pid in restant)
            continue

        # LE CŒUR DE SRTF : on choisit le temps RESTANT minimal.
        # En cas d'égalité, on départage par l'arrivée la plus ancienne
        # (règle déterministe : la simulation donne toujours le même résultat).
        elu = min(prets, key=lambda p: (restant[p.pid], p.arrivee))

        # Exécution pendant UNE unité de temps.
        # Pour le Gantt : si le même processus tournait déjà juste avant,
        # on prolonge son segment au lieu d'en créer un nouveau (lisibilité).
        if segments and segments[-1][0] == elu.pid \
                and segments[-1][1] + segments[-1][2] == t:
            pid, debut, duree = segments[-1]
            segments[-1] = (pid, debut, duree + 1)
        else:
            segments.append((elu.pid, t, 1))

        restant[elu.pid] -= 1
        t += 1

        if restant[elu.pid] == 0:       # processus terminé
            del restant[elu.pid]
            fins[elu.pid] = t

    return segments, fins


# =============================================================================
# ALGORITHME 2 : ROUND ROBIN
# =============================================================================

def simuler_round_robin(processus, quantum):
    """Simule Round Robin avec une file d'attente FIFO.

    Contrairement à SRTF, pas besoin d'avancer tick par tick : le processus
    en tête de file s'exécute d'un bloc pendant min(quantum, temps restant),
    puis (s'il n'a pas fini) retourne en FIN de file.

    Subtilité importante (voir commentaire dans le code) : les processus qui
    arrivent PENDANT l'exécution d'un quantum entrent dans la file AVANT le
    processus préempté. C'est la convention standard des manuels de SE.
    """
    # Tri par arrivée : permet d'insérer les arrivées dans l'ordre chronologique.
    par_arrivee = sorted(processus, key=lambda p: p.arrivee)
    restant = {p.pid: p.burst for p in processus}
    fins = {}
    segments = []
    file_attente = deque()
    i = 0            # index du prochain processus à faire "arriver"
    t = 0

    while len(fins) < len(processus):
        # On fait entrer dans la file tous les processus arrivés à l'instant t.
        while i < len(par_arrivee) and par_arrivee[i].arrivee <= t:
            file_attente.append(par_arrivee[i])
            i += 1

        # File vide → CPU inactif → on saute à la prochaine arrivée.
        if not file_attente:
            t = par_arrivee[i].arrivee
            continue

        # Le processus en tête de file obtient le CPU.
        courant = file_attente.popleft()
        duree = min(quantum, restant[courant.pid])
        segments.append((courant.pid, t, duree))
        t += duree
        restant[courant.pid] -= duree

        # SUBTILITÉ : les processus arrivés pendant ce quantum entrent dans
        # la file MAINTENANT, c'est-à-dire avant la réinsertion du processus
        # préempté. Inverser ces deux étapes donnerait un ordonnancement
        # différent (et faux par rapport à la convention des manuels).
        while i < len(par_arrivee) and par_arrivee[i].arrivee <= t:
            file_attente.append(par_arrivee[i])
            i += 1

        if restant[courant.pid] > 0:
            file_attente.append(courant)    # pas fini → fin de file
        else:
            fins[courant.pid] = t           # fini → on note l'instant

    return segments, fins


# =============================================================================
# MÉTRIQUES D'ÉVALUATION
# =============================================================================

def calculer_metriques(processus, fins):
    """Calcule, pour chaque processus, les deux métriques classiques.

    Temps de rotation (turnaround) = fin - arrivée
        → durée totale passée dans le système.
    Temps d'attente = rotation - burst
        → temps passé à ATTENDRE le CPU (dans la file, prêt mais pas élu).

    Retourne (liste de lignes par processus, attente moyenne, rotation moyenne).
    """
    lignes = []
    for p in processus:
        rotation = fins[p.pid] - p.arrivee
        attente = rotation - p.burst
        lignes.append((p.pid, p.arrivee, p.burst, fins[p.pid], rotation, attente))

    attente_moy = sum(l[5] for l in lignes) / len(lignes)
    rotation_moy = sum(l[4] for l in lignes) / len(lignes)
    return lignes, attente_moy, rotation_moy


def afficher_tableau(nom_algo, lignes, attente_moy, rotation_moy):
    """Affiche les métriques sous forme de tableau texte aligné."""
    print(f"\n=== {nom_algo} ===")
    print(f"{'PID':<5}{'Arrivée':<9}{'Burst':<7}{'Fin':<6}{'Rotation':<10}{'Attente':<8}")
    print("-" * 45)
    for pid, arrivee, burst, fin, rotation, attente in lignes:
        print(f"{pid:<5}{arrivee:<9}{burst:<7}{fin:<6}{rotation:<10}{attente:<8}")
    print("-" * 45)
    print(f"Temps d'attente moyen  : {attente_moy:.2f}")
    print(f"Temps de rotation moyen : {rotation_moy:.2f}")


# =============================================================================
# DIAGRAMME DE GANTT (matplotlib)
# =============================================================================

def tracer_gantt(nom_algo, segments, processus, fichier):
    """Génère un diagramme de Gantt et l'enregistre en PNG.

    Chaque processus occupe une ligne horizontale ; chaque segment
    d'exécution est un rectangle (broken_barh). Les trous entre les
    rectangles d'une même ligne matérialisent les préemptions et attentes.
    """
    fig, ax = plt.subplots(figsize=(10, 4))

    # Une couleur stable par processus (palette qualitative de matplotlib).
    pids = [p.pid for p in processus]
    palette = plt.cm.tab10.colors
    couleurs = {pid: palette[i % len(palette)] for i, pid in enumerate(pids)}

    # Une ligne du Gantt par processus (P1 en haut).
    for rang, pid in enumerate(pids):
        barres = [(debut, duree) for (p, debut, duree) in segments if p == pid]
        ax.broken_barh(barres, (rang * 10 + 2, 6),
                       facecolors=couleurs[pid], edgecolor="black")
        # Durée écrite au centre de chaque rectangle (lisibilité du rapport).
        for debut, duree in barres:
            ax.text(debut + duree / 2, rang * 10 + 5, str(duree),
                    ha="center", va="center", fontsize=8, color="white")

    fin_totale = max(debut + duree for (_, debut, duree) in segments)
    ax.set_xlim(0, fin_totale + 1)
    ax.set_xticks(range(0, fin_totale + 1))
    ax.set_yticks([rang * 10 + 5 for rang in range(len(pids))])
    ax.set_yticklabels(pids)
    ax.invert_yaxis()                      # P1 en haut, comme dans les manuels
    ax.set_xlabel("Temps (unités)")
    ax.set_title(f"Diagramme de Gantt — {nom_algo}")
    ax.grid(axis="x", linestyle=":", alpha=0.6)

    fig.tight_layout()
    fig.savefig(fichier, dpi=150)
    plt.close(fig)
    print(f"[OK] Diagramme enregistré : {fichier}")


# =============================================================================
# PROGRAMME PRINCIPAL
# =============================================================================

def main():
    print("Comparaison SRTF vs Round Robin")
    print(f"Jeu de données : {len(JEU_DE_DONNEES)} processus, quantum RR = {QUANTUM}")

    # --- SRTF ---
    seg_srtf, fins_srtf = simuler_srtf(JEU_DE_DONNEES)
    lignes, attente_srtf, rotation_srtf = calculer_metriques(JEU_DE_DONNEES, fins_srtf)
    afficher_tableau("SRTF (préemptif)", lignes, attente_srtf, rotation_srtf)
    tracer_gantt("SRTF (préemptif)", seg_srtf, JEU_DE_DONNEES, "gantt_srtf.png")

    # --- Round Robin ---
    seg_rr, fins_rr = simuler_round_robin(JEU_DE_DONNEES, QUANTUM)
    lignes, attente_rr, rotation_rr = calculer_metriques(JEU_DE_DONNEES, fins_rr)
    afficher_tableau(f"Round Robin (quantum={QUANTUM})", lignes, attente_rr, rotation_rr)
    tracer_gantt(f"Round Robin (quantum={QUANTUM})", seg_rr, JEU_DE_DONNEES, "gantt_rr.png")

    # --- Verdict ---
    print("\n=== Comparaison finale ===")
    print(f"Attente moyenne SRTF        : {attente_srtf:.2f}")
    print(f"Attente moyenne Round Robin : {attente_rr:.2f}")
    ecart = attente_rr - attente_srtf
    print(f"→ SRTF fait mieux de {ecart:.2f} unités en moyenne : il est OPTIMAL "
          "pour ce critère,\n  mais risque d'affamer les processus longs, "
          "là où Round Robin garantit l'équité.")


if __name__ == "__main__":
    main()
