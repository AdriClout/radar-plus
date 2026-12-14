#!/usr/bin/env python3
"""
Complétude de la collecte, mois par mois, pour la page Sonar (règle D).

Radar+ enregistre la Une de chaque média toutes les dix minutes : 144 captures
par jour. La règle D (décidée le 14 décembre 2026, d'abord
pour le projet crise-climatique-qc, décision 0012) dit quand un manque compte :

  1. un jour compte s'il a au moins la moitié de ses 144 captures (72) ;
  2. un mois est « utilisable » si au moins 90 % de ses jours comptent,
     « fragile » entre 50 et 90 %, « trou » sous 50 % ;
  3. le texte des articles se juge à part (pas ici) ;
  4. une Une fausse se juge par l'audit de concordance de Sonar (pas ici).

Le score d'un média est la part de ses mois utilisables depuis le premier jour
où il a une capture. Le mois en cours n'est pas compté : la mesure s'arrête au
dernier jour du mois précédent.

Lecture seule : un seul `count(*)` par média et par jour dans la table brute de
production. Aucun titre ni texte d'article ne sort de l'entrepôt. Les mois que
Sonar déclare rejouables ne sont pas calculés ici : ce sont des verdicts écrits
à la main dans site/qualite.json (`rejeu_prevu`).

Usage (en local, connexion SSO active) :
  AWS_PROFILE=ellipse-prod python3 pipeline/completude_regle_d.py
  AWS_PROFILE=ellipse-prod python3 pipeline/completude_regle_d.py --jusqu-au 2026-11-30

Écrit site/completude.json (versionné : une mesure datée, comme qualite.json).
"""

import argparse
import json
import re
import sys
import time
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

import boto3

REGION = "ca-central-1"
WORKGROUP = "ellipse-athena-workgroup"
ENTREPOT = "gluestackdatawarehousedbe64d5725"   # brut de production
TABLE = "r-media-headlines"

CAPTURES_JOUR = 144       # une capture toutes les dix minutes
SEUIL_JOUR = 72           # règle D, 1 : la moitié des captures du jour
PART_UTILISABLE = 0.90    # règle D, 2
PART_FRAGILE = 0.50       # règle D, 2

RACINE = Path(__file__).resolve().parents[1]
QUALITE = RACINE / "site" / "qualite.json"
SORTIE = RACINE / "site" / "completude.json"


def requete(athena, sql):
    """Lance la requête, attend, rend toutes les lignes (en-tête retiré)."""
    qid = athena.start_query_execution(QueryString=sql, WorkGroup=WORKGROUP)["QueryExecutionId"]
    while True:
        info = athena.get_query_execution(QueryExecutionId=qid)["QueryExecution"]
        etat = info["Status"]["State"]
        if etat in ("SUCCEEDED", "FAILED", "CANCELLED"):
            break
        time.sleep(3)
    if etat != "SUCCEEDED":
        sys.exit(f"Requête {etat} : {info['Status'].get('StateChangeReason')}")
    go = info["Statistics"]["DataScannedInBytes"] / 1e9
    print(f"  {go:.2f} Go lus", file=sys.stderr)
    lignes = []
    for page in athena.get_paginator("get_query_results").paginate(QueryExecutionId=qid):
        for r in page["ResultSet"]["Rows"]:
            lignes.append([c.get("VarCharValue") for c in r["Data"]])
    return lignes[1:]


def mois_suivant(m):
    return (m.replace(day=1) + timedelta(days=32)).replace(day=1)


def etat_du_mois(comptent, jours):
    part = comptent / jours
    if part >= PART_UTILISABLE:
        return "utilisable"
    if part >= PART_FRAGILE:
        return "fragile"
    return "trou"


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--jusqu-au", help="dernier jour mesuré (AAAA-MM-JJ) ; "
                    "défaut : dernier jour du mois précédent")
    args = ap.parse_args()

    aujourdhui = datetime.now(timezone.utc).date()
    fin = (date.fromisoformat(args.jusqu_au) if args.jusqu_au
           else aujourdhui.replace(day=1) - timedelta(days=1))

    # Les quinze médias de Sonar, dans l'ordre de la page.
    qualite = json.loads(QUALITE.read_text(encoding="utf-8"))
    medias = [m["id"] for m in qualite["medias"]]
    liste = ", ".join(f"'{m}'" for m in medias)

    sql = f"""
SELECT media_id, cast(extraction_date AS varchar) AS jour, count(*) AS captures
FROM "{ENTREPOT}"."{TABLE}"
WHERE media_id IN ({liste})
  AND extraction_year BETWEEN 2019 AND {fin.year}
  AND extraction_date <= date '{fin.isoformat()}'
GROUP BY 1, 2
""".strip()
    print(f"Complétude (règle D) jusqu'au {fin}, {len(medias)} médias", file=sys.stderr)
    athena = boto3.client("athena", region_name=REGION)
    par_jour = {}
    for media, jour, n in requete(athena, sql):
        par_jour[(media, date.fromisoformat(jour))] = int(n)

    sortie = {
        "genere_le": datetime.now(timezone.utc).replace(microsecond=0).isoformat(),
        "jusqu_au": fin.isoformat(),
        "regle": {
            "captures_par_jour": CAPTURES_JOUR,
            "seuil_jour": SEUIL_JOUR,
            "part_utilisable": PART_UTILISABLE,
            "part_fragile": PART_FRAGILE,
        },
        "note": ("Captures de la Une enregistrées par jour (jour UTC) dans la table brute "
                 "de production. Un jour compte s'il a au moins 72 captures sur 144 ; un mois "
                 "est utilisable si au moins 90 % de ses jours comptent, fragile entre 50 et "
                 "90 %, en trou sous 50 %. Le score est la part des mois utilisables depuis "
                 "le premier jour de collecte du média."),
        "medias": {},
    }
    for media in medias:
        jours_media = sorted(j for (m, j) in par_jour if m == media)
        if not jours_media:
            print(f"  {media} : aucune capture", file=sys.stderr)
            continue
        debut = jours_media[0]
        mois = []
        m = debut.replace(day=1)
        while m <= fin:
            j, n_jours, comptent, captures = max(m, debut), 0, 0, 0
            while j < mois_suivant(m) and j <= fin:
                n = par_jour.get((media, j), 0)
                n_jours += 1
                captures += n
                comptent += n >= SEUIL_JOUR
                j += timedelta(days=1)
            mois.append({
                "mois": m.strftime("%Y-%m"),
                "jours": n_jours,
                "jours_comptent": comptent,
                "captures": captures,
                "etat": etat_du_mois(comptent, n_jours),
            })
            m = mois_suivant(m)
        utilisables = sum(x["etat"] == "utilisable" for x in mois)
        sortie["medias"][media] = {
            "debut": debut.isoformat(),
            "mois_utilisables": utilisables,
            "mois_mesures": len(mois),
            "score_pct": round(100 * utilisables / len(mois)),
            "mois": mois,
        }
        print(f"  {media} : {utilisables}/{len(mois)} mois utilisables "
              f"({sortie['medias'][media]['score_pct']} %)", file=sys.stderr)

    # Un mois par ligne : le fichier reste court et ses différences se lisent.
    texte = json.dumps(sortie, ensure_ascii=False, indent=1)
    texte = re.sub(r'\{\n\s+("mois": "[^{}]*?)\n\s+\}',
                   lambda m: "{" + re.sub(r"\n\s+", " ", m.group(1)) + "}", texte)
    SORTIE.write_text(texte + "\n", encoding="utf-8")
    print(f"→ {SORTIE.relative_to(RACINE)}", file=sys.stderr)


if __name__ == "__main__":
    main()
