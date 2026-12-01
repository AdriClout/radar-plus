################################################################################
# Constellation des Objets — Génération des données
#
# Produit les sorties v2 découpées (out_r2/v2/, publiées dans R2) et
# monitor_input.json. Les anciens graph.json, timeseries.json et articles.json
# ne sont plus écrits (#59, tranche 4) : leur forme est recomposée côté client
# par site/assets/js/radar-data.js. Les assemblages en mémoire (fenêtre
# GRAPH_DAYS pour les liens, HISTORY_DAYS pour la série) restent : v2 s'en sert.
#
# Usage :
#   source("constellation/build_data.R")
#
# Adrien Cloutier
################################################################################

# ─── Paramètres ────────────────────────────────────────────────────────────────

GRAPH_DAYS       <- 14   # Fenêtre graph.json (constellation)
SERIES_START     <- "2026-07-14"  # Début FIXE de la série des objets (première journée de l'indice spec v1) ; même valeur dans fetch_data.py
HISTORY_DAYS     <- as.integer(Sys.Date() - as.Date(SERIES_START))  # Longueur de la série, en jours : elle grandit, elle ne glisse plus
TOP_N_OBJECTS    <- 30   # Nœuds max par période × pays
MIN_COOCCURRENCE <- 1    # Seuil minimum d'URLs partagées pour un lien

ALERT_MIN_ABS_SCORE    <- 20   # Plancher absolu (indice spec v1 sur 100) ; diag du 2026-10-18 : l'ancien plancher 1.0 gardait 11 % des couples objet × bloc, équivalent 21,4 sur la nouvelle échelle

# Indice publié dans `size` : salience_index (spec v1, radar-salient-index, 8 août 2026) × 100.
# L'ancien absolute_normalized_index (n × Σ pond_time_norm) reste lu mais ne sert plus.
INDEX_META <- list(
  name         = "salience_index",
  spec         = "spec-v1",
  scale        = "0-100",
  floor        = ALERT_MIN_ABS_SCORE,
  series_start = SERIES_START,
  legacy       = "absolute_normalized_index"
)

# ─── Taxonomie 3 niveaux (dérivés du pic de saillance) ───────────────────────
# Voir methodologie.html §10 pour la définition complète.
#
# Une alerte = un objet dont le pic de saillance dépasse le seuil "élevé"
# (p80 du pays). Trois niveaux selon le pic atteint dans l'épisode :
#   🟡 ÉLEVÉ       — pic ∈ [p80, p95[
#   🟠 TRÈS ÉLEVÉ  — pic ∈ [p95, p99[
#   🔴 EXTRÊME     — pic ≥ p99
#
# Pas de durée minimum (1 bloc 4h suffit). Pas de critère de streak/top_share
# /convergence dans la classification — uniquement le pic vs seuils calibrés.

# Clustering historique 130j : 2 épisodes du même pays sont considérés comme
# faisant partie du MÊME événement si (1) leur intervalle temporel se chevauche
# ≥ ALERT_CLUSTER_OVERLAP_FRAC de la durée du plus court ET (2) leurs articles
# pendant le chevauchement temporel se recoupent suffisamment.
# La passe co-occurrence évite que deux histoires distinctes (ex: élection
# fédérale + mission spatiale) soient fusionnées juste parce qu'elles
# pic le même jour. Permet de garder Iran+Israel (même date, articles
# partagés) tout en séparant Carney+Artemis II.
#
# Seuils co-occurrence (vérifiés pendant le chevauchement temporel seulement) :
#   - au moins ALERT_CLUSTER_MIN_SHARED_URLS articles partagés (plancher absolu)
#   - ET containment = shared / min(|A|, |B|) >= ALERT_CLUSTER_CONTAINMENT
#     (sinon 1-2 articles partagés entre 2 gros épisodes ne suffisent pas)
ALERT_CLUSTER_OVERLAP_FRAC      <- 0.5
ALERT_CLUSTER_MIN_SHARED_URLS   <- 2
ALERT_CLUSTER_CONTAINMENT       <- 0.15

# Absorption du contexte sous-seuil : un objet qui ne pic pas au-dessus de
# p80 peut quand même être membre "contextuel" d'un cluster si ses articles
# pendant la fenêtre du cluster sont majoritairement aussi des articles du
# pivot. Évite que des événements clairs (sabres de buffalo, iran) appa-
# raissent solitaires alors qu'ils ont du contexte journalistique évident.
ALERT_CLUSTER_CONTEXT_CONTAINMENT <- 0.5
ALERT_CLUSTER_CONTEXT_MIN_URLS    <- 2

# Objets génériques exclus par pays (même logique que radar-hot-20)
EXCLUSION_BY_COUNTRY <- list(
  QC  = c("quebec", "montreal", "canada"),
  USA = c("usa", "united states", "fox news", "cnn", "washington dc"),
  CAN = c("canada", "ottawa")
)
# Parmi ces objets, les LIEUX restent MESURÉS : leur série est publiée à part dans
# series/{pays}/{AAAA}.json (clé `hors_classement`) et leurs titres dans articles/, pour
# la fiche d'un objet et la recherche d'Évolution. Ils n'entrent toujours pas dans les
# paliers, les alertes, les regroupements, la constellation ni les palmarès (Adrien,
# 28 nov. 2026 : « on calcule leur saillance, mais on les retire du classement »).
# Le site les reconnaît par la même liste (radar-data.js, CADRE). « fox news » et « cnn »
# n'en sont pas : c'est le nom du média qui fuit dans ses propres objets, un défaut de
# collecte à corriger à la source, pas une saillance à publier.
HORS_CLASSEMENT_BY_COUNTRY <- list(
  QC  = c("quebec", "montreal", "canada"),
  USA = c("usa", "united states", "washington dc"),
  CAN = c("canada", "ottawa")
)
stopifnot(all(vapply(names(HORS_CLASSEMENT_BY_COUNTRY), function(p)
  all(HORS_CLASSEMENT_BY_COUNTRY[[p]] %in% EXCLUSION_BY_COUNTRY[[p]]), logical(1))))

OUT_DIR <- tryCatch({
  dirname(rstudioapi::getSourceEditorContext()$path)
}, error = function(e) {
  args <- commandArgs(trailingOnly = FALSE)
  file_arg <- grep("--file=", args, value = TRUE)
  if (length(file_arg) > 0) {
    dirname(normalizePath(sub("--file=", "", file_arg[1])))
  } else {
    "/Users/adrien/repo_github/radar-plus/pipeline"
  }
})

SITE_DIR <- file.path(dirname(OUT_DIR), "site")

MONITOR_INPUT_FILE <- file.path(SITE_DIR, "monitor_input.json")

# ─── Lecture des CSV produits par fetch_data.py ────────────────────────────────

history_start <- SERIES_START
graph_start   <- as.Date(Sys.Date() - GRAPH_DAYS)

cat("Lecture de salient_index...\n")
df_index <- readr::read_csv(file.path(OUT_DIR, "salient_index.csv"),
                            show_col_types = FALSE) |>
  dplyr::mutate(
    date_utc                  = as.Date(date_utc),
    n                         = as.integer(n),
    absolute_normalized_index = as.numeric(absolute_normalized_index),
    salience_index            = suppressWarnings(as.numeric(salience_index))
  ) |>
  dplyr::filter(date_utc >= as.Date(history_start))
n_total <- nrow(df_index)
# Spec v1 : lignes sans salience_index (avant le 2026-07-14) exclues ; indice publié sur 100.
df_index <- df_index |>
  dplyr::filter(!is.na(salience_index)) |>
  dplyr::mutate(indice = salience_index * 100)
cat("  →", n_total, "lignes chargées,", nrow(df_index), "avec salience_index (spec v1) ; première date :",
    as.character(min(df_index$date_utc)), "\n")
# Un bloc peut être publié deux fois par le raffineur (vu les 26-27 août 2026 :
# 2 697 objets en copie identique) : chaque objet serait compté deux fois dans
# les séries. Une ligne par (pays, date, bloc, objet), la plus forte si deux
# copies différaient — même règle que build_events.R pour les événements.
n_avant_dedup <- nrow(df_index)
df_index <- df_index |>
  dplyr::mutate(.ordre = dplyr::row_number()) |>
  dplyr::arrange(dplyr::desc(salience_index)) |>
  dplyr::distinct(country_id, date_utc, time_interval_utc, extracted_objects, .keep_all = TRUE) |>
  dplyr::arrange(.ordre) |>
  dplyr::select(-.ordre)
cat("  →", n_avant_dedup - nrow(df_index), "lignes en double retirées (même pays, bloc et objet)\n")

cat("Lecture de salient_headlines_objects (médias)...\n")
df_objects <- readr::read_csv(file.path(OUT_DIR, "salient_objects.csv"),
                              show_col_types = FALSE) |>
  dplyr::mutate(date_utc = as.Date(substr(as.character(headline_stop_utc), 1, 10))) |>
  dplyr::filter(date_utc >= as.Date(history_start))
cat("  →", nrow(df_objects), "lignes médias chargées\n")

cat("Préparation des données d'alerte (3 niveaux dérivés du pic)...\n")

# Exclure les objets génériques par pays (quebec en QC, canada en CAN, etc.).
# Ils sont filtrés du graph (constellation) et doivent l'être aussi du
# clustering historique pour ne pas polluer les pivots (ex: « quebec » qui
# dominait toujours le cluster Drainville et finissait pivot invisible).
.excl_pairs <- do.call(rbind, lapply(names(EXCLUSION_BY_COUNTRY), function(c_name) {
  data.frame(country_id = c_name,
             extracted_objects = tolower(EXCLUSION_BY_COUNTRY[[c_name]]),
             stringsAsFactors = FALSE)
}))
.hors_pairs <- do.call(rbind, lapply(names(HORS_CLASSEMENT_BY_COUNTRY), function(c_name) {
  data.frame(country_id = c_name, extracted_objects = HORS_CLASSEMENT_BY_COUNTRY[[c_name]],
             stringsAsFactors = FALSE)
}))
# Mis de côté AVANT le filtre : indice, nombre de manchettes et titres de chaque édition.
df_hors <- df_index |>
  dplyr::semi_join(.hors_pairs, by = c("country_id", "extracted_objects")) |>
  dplyr::transmute(country_id, extracted_objects, indice, n, urls, titles,
                   key = paste0(date_utc, "_", time_interval_utc))
cat("  →", nrow(df_hors), "lignes de lieux hors classement mises de côté (publiées à part)\n")
.before_n <- nrow(df_index)
df_index <- df_index |>
  dplyr::anti_join(.excl_pairs, by = c("country_id", "extracted_objects"))
cat("  →", .before_n - nrow(df_index), "lignes filtrées (objets génériques par pays)\n")

df_index <- df_index |>
  dplyr::arrange(country_id, extracted_objects, date_utc, time_interval_utc)

# ─── Paliers de saillance absolue par pays ───────────────────────────────────
# Calibrés sur les PICS par bloc 4h (max(saillance) par country×date×bloc).
# Voir methodologie.html §11 pour la justification de la calibration sur pics.
#   moderate  = p50 · high = p80 · very_high = p95 · extreme = p99
# Depuis le 8 nov. 2026 (décision d'Adrien, aws-refiners#207) : les paliers viennent d'une RÉFÉRENCE FIXE et datée
# (pipeline/reference_niveaux/ref-A1.json, copie de aws-refiners docs/reference-niveaux), calculée une fois sur une
# année complète de la série recalculée, aux mêmes définitions que ci-dessous (pics par bloc ≥ plancher, génériques
# exclus, p50/p80/p95/p99). Le calcul roulant sur la fenêtre chargée est conservé en DIAGNOSTIC (affiché, non publié).
REFERENCE_NIVEAUX <- Sys.getenv("REFERENCE_NIVEAUX", "ref-A1")   # "roulant" = ancien comportement (comparaison)
reference_niveaux <- if (REFERENCE_NIVEAUX != "roulant")
  jsonlite::fromJSON(file.path(OUT_DIR, "reference_niveaux", paste0(REFERENCE_NIVEAUX, ".json")), simplifyVector = FALSE) else NULL
cat("Calcul des paliers de saillance par pays (pics par bloc 4h, saillance >= ", ALERT_MIN_ABS_SCORE, ") — diagnostic roulant...\n", sep = "")
salience_tiers_df <- df_index |>
  dplyr::filter(indice >= ALERT_MIN_ABS_SCORE) |>
  dplyr::group_by(country_id, date_utc, time_interval_utc) |>
  dplyr::summarise(peak = max(indice, na.rm = TRUE), .groups = "drop") |>
  dplyr::group_by(country_id) |>
  dplyr::summarise(
    moderate  = stats::quantile(peak, 0.50, na.rm = TRUE),
    high      = stats::quantile(peak, 0.80, na.rm = TRUE),
    very_high = stats::quantile(peak, 0.95, na.rm = TRUE),
    extreme   = stats::quantile(peak, 0.99, na.rm = TRUE),
    .groups   = "drop"
  )
salience_tiers_roulant <- list()
for (i in seq_len(nrow(salience_tiers_df))) {
  c <- as.character(salience_tiers_df$country_id[i])
  salience_tiers_roulant[[c]] <- list(
    moderate  = round(unname(salience_tiers_df$moderate[i]),  3),
    high      = round(unname(salience_tiers_df$high[i]),      3),
    very_high = round(unname(salience_tiers_df$very_high[i]), 3),
    extreme   = round(unname(salience_tiers_df$extreme[i]),   3)
  )
  cat(sprintf("  (roulant) %s : modéré=%.2f · élevé=%.2f · très élevé=%.2f · extrême=%.2f\n",
              c, salience_tiers_roulant[[c]]$moderate, salience_tiers_roulant[[c]]$high,
              salience_tiers_roulant[[c]]$very_high, salience_tiers_roulant[[c]]$extreme))
}
if (is.null(reference_niveaux)) {
  salience_tiers <- salience_tiers_roulant
  cat("Paliers PUBLIÉS : calcul roulant (REFERENCE_NIVEAUX=roulant).\n")
} else {
  salience_tiers <- lapply(reference_niveaux$objets, function(o)
    list(moderate = o$moderate, high = o$high, very_high = o$very_high, extreme = o$extreme))
  salience_tiers <- salience_tiers[names(salience_tiers) %in% c("CAN", "QC", "USA")]
  cat(sprintf("Paliers PUBLIÉS : référence fixe %s (%s → %s) :\n", reference_niveaux$nom,
              reference_niveaux$fenetre$debut, reference_niveaux$fenetre$fin))
  for (c in names(salience_tiers)) cat(sprintf("  %s : modéré=%.2f · élevé=%.2f · très élevé=%.2f · extrême=%.2f\n",
              c, salience_tiers[[c]]$moderate, salience_tiers[[c]]$high, salience_tiers[[c]]$very_high, salience_tiers[[c]]$extreme))
}

# ─── Helper d'accès aux paliers par pays ─────────────────────────────────────
get_tier <- function(country, tier_name) {
  s <- salience_tiers[[country]]
  if (is.null(s) || is.null(s[[tier_name]])) return(NA_real_)
  s[[tier_name]]
}

# ─── Étape 3 : épisodes par (pays, objet) ────────────────────────────────────
# Un épisode = run de JOURS consécutifs où le pic quotidien >= palier_high (p80).
# Granularité jour pour le clustering, mais 1 bloc 4h suffit (pas de durée min).

cat("Détection des épisodes par (pays, objet) au seuil 'élevé' (p80)...\n")

# Agrégation jour-niveau
df_daily <- df_index |>
  dplyr::group_by(country_id, extracted_objects, date_utc) |>
  dplyr::summarise(
    day_peak = max(indice, na.rm = TRUE),
    .groups  = "drop"
  )

# Runs de jours consécutifs où peak >= palier_high (p80 du pays).
df_daily <- df_daily |>
  dplyr::group_by(country_id, extracted_objects) |>
  dplyr::arrange(date_utc) |>
  dplyr::mutate(
    .tier_high    = vapply(country_id, function(c) get_tier(c, "high"), numeric(1)),
    .in_event_day = !is.na(.tier_high) & day_peak >= .tier_high,
    .day_diff     = as.integer(date_utc - dplyr::lag(date_utc)),
    .prev_in      = dplyr::lag(.in_event_day, default = FALSE),
    .new_episode  = .in_event_day & (is.na(.day_diff) | .day_diff != 1L | !.prev_in),
    .episode_idx  = cumsum(.new_episode & .in_event_day) * as.integer(.in_event_day)
  ) |>
  dplyr::ungroup() |>
  dplyr::select(-.day_diff, -.prev_in, -.new_episode, -.tier_high)

# Agrégats par épisode (granularité jour)
df_episodes <- df_daily |>
  dplyr::filter(.in_event_day, .episode_idx > 0) |>
  dplyr::group_by(country_id, extracted_objects, .episode_idx) |>
  dplyr::summarise(
    ep_first_day = min(date_utc),
    ep_last_day  = max(date_utc),
    ep_n_days    = dplyr::n(),
    ep_peak      = max(day_peak, na.rm = TRUE),
    .groups      = "drop"
  )

# Conserve l'index avec l'attribut épisode (utilisé Étape 5)
df_index_with_ep <- df_index |>
  dplyr::left_join(
    df_daily |> dplyr::select(country_id, extracted_objects, date_utc, .in_event_day, .episode_idx),
    by = c("country_id", "extracted_objects", "date_utc")
  )

# ─── Étape 4 : classification 3 niveaux (dérivés du pic) ─────────────────────
# eleve       : ep_peak ∈ [p80, p95[
# tres_eleve  : ep_peak ∈ [p95, p99[
# extreme     : ep_peak >= p99
classify_episode <- function(country, ep_peak) {
  tier_high <- get_tier(country, "high")
  tier_vhi  <- get_tier(country, "very_high")
  tier_ext  <- get_tier(country, "extreme")
  if (is.na(ep_peak) || is.na(tier_high) || ep_peak < tier_high) return("none")
  if (!is.na(tier_ext) && ep_peak >= tier_ext) return("extreme")
  if (!is.na(tier_vhi) && ep_peak >= tier_vhi) return("tres_eleve")
  "eleve"
}

df_episodes <- df_episodes |>
  dplyr::mutate(
    ep_tier = purrr::pmap_chr(list(country_id, ep_peak), classify_episode)
  )

# Statut active/ended (active = épisode atteint le dernier jour observé du pays)
latest_day_by_country <- df_index |>
  dplyr::group_by(country_id) |>
  dplyr::summarise(.latest_day = max(date_utc), .groups = "drop")

df_episodes <- df_episodes |>
  dplyr::left_join(latest_day_by_country, by = "country_id") |>
  dplyr::mutate(
    ep_status     = ifelse(ep_last_day == .latest_day, "active", "ended"),
    ep_episode_id = paste0(country_id, "-", extracted_objects, "-", .episode_idx)
  ) |>
  dplyr::select(-.latest_day)

# ─── Étape 4b : Clustering historique 130j (regroupe les épisodes du même
#                pays qui se chevauchent temporellement) ────────────────────
# Objectif : éviter qu'Iran+Israel le 28 fév CAN soient 2 événements distincts
# sur la chronique. Ou que 12 circonscriptions le jour d'élection soient 12
# alertes au lieu d'1 événement. Heuristique : chevauchement temporel ≥ N%
# de la durée du plus court épisode + même pays.
cat("Clustering historique des épisodes par chevauchement temporel...\n")

# On ne clusterise que les épisodes "actifs" (tier ≠ none)
active_eps <- df_episodes |> dplyr::filter(ep_tier != "none") |>
  dplyr::arrange(country_id, ep_first_day)

if (nrow(active_eps) > 0) {
  active_eps$cluster_id <- NA_character_
  active_eps$cluster_pivot <- FALSE
  cluster_counter <- 0L

  for (c_name in unique(active_eps$country_id)) {
    rows_idx <- which(active_eps$country_id == c_name)
    if (length(rows_idx) < 2) {
      # Un seul épisode → cluster solo
      cluster_counter <- cluster_counter + 1L
      cid <- sprintf("%s-cl-%03d", c_name, cluster_counter)
      active_eps$cluster_id[rows_idx]    <- cid
      active_eps$cluster_pivot[rows_idx] <- TRUE
      next
    }

    # Pour chaque épisode, soit le rattacher à un cluster existant (overlap suffisant)
    # soit créer un nouveau cluster
    for (i in seq_along(rows_idx)) {
      ri <- rows_idx[i]
      ei_start <- as.Date(active_eps$ep_first_day[ri])
      ei_end   <- as.Date(active_eps$ep_last_day[ri])
      ei_dur   <- as.integer(ei_end - ei_start) + 1L

      best_cid <- NA_character_
      best_overlap_frac <- 0

      for (j in seq_len(i - 1L)) {
        rj <- rows_idx[j]
        if (is.na(active_eps$cluster_id[rj])) next
        ej_start <- as.Date(active_eps$ep_first_day[rj])
        ej_end   <- as.Date(active_eps$ep_last_day[rj])
        ej_dur   <- as.integer(ej_end - ej_start) + 1L

        # Chevauchement temporel
        ov_start <- max(ei_start, ej_start)
        ov_end   <- min(ei_end, ej_end)
        if (ov_end < ov_start) next  # pas de chevauchement
        ov_dur <- as.integer(ov_end - ov_start) + 1L
        frac <- ov_dur / min(ei_dur, ej_dur)
        if (frac >= ALERT_CLUSTER_OVERLAP_FRAC && frac > best_overlap_frac) {
          best_overlap_frac <- frac
          best_cid <- active_eps$cluster_id[rj]
        }
      }

      if (!is.na(best_cid)) {
        active_eps$cluster_id[ri] <- best_cid
      } else {
        cluster_counter <- cluster_counter + 1L
        cid <- sprintf("%s-cl-%03d", c_name, cluster_counter)
        active_eps$cluster_id[ri] <- cid
        active_eps$cluster_pivot[ri] <- TRUE  # initialement pivot — peut être ajusté plus bas
      }
    }
  }

  # ─── Étape 4b·bis : raffinement co-occurrence ────────────────────────────
  # Le clustering temporel regroupe tout ce qui pic le même jour, ce qui
  # fusionne des histoires distinctes (ex: Carney/élection + Artemis II).
  # On vérifie maintenant que les membres d'un cluster partagent réellement
  # des articles. Sinon, on scinde le cluster en composantes connexes.
  cat("Raffinement co-occurrence (split clusters non-cohérents)...\n")

  # URLs par (pays, objet, jour) à partir des articles individuels
  urls_by_obj_day <- df_objects |>
    dplyr::filter(!is.na(url) & url != "") |>
    tidyr::separate_rows(extracted_objects, sep = ",") |>
    dplyr::mutate(
      extracted_objects = tolower(trimws(extracted_objects)),
      extracted_objects = stringr::str_remove_all(extracted_objects, "[[:punct:]]")
    ) |>
    dplyr::filter(!is.na(extracted_objects) & extracted_objects != "") |>
    dplyr::group_by(country_id, extracted_objects, date_utc) |>
    dplyr::summarise(urls = list(unique(url)), .groups = "drop")

  urls_env <- new.env(hash = TRUE, parent = emptyenv())
  for (k in seq_len(nrow(urls_by_obj_day))) {
    key <- paste0(urls_by_obj_day$country_id[k], "|",
                  urls_by_obj_day$extracted_objects[k], "|",
                  as.character(urls_by_obj_day$date_utc[k]))
    assign(key, urls_by_obj_day$urls[[k]], envir = urls_env)
  }

  get_urls_range <- function(country, object, start_day, end_day) {
    days <- seq(as.Date(start_day), as.Date(end_day), by = "day")
    keys <- paste0(country, "|", object, "|", as.character(days))
    out <- character(0)
    for (kk in keys) {
      if (exists(kk, envir = urls_env, inherits = FALSE)) {
        out <- c(out, get(kk, envir = urls_env, inherits = FALSE))
      }
    }
    unique(out)
  }

  n_splits <- 0L
  n_eps_split_out <- 0L
  cluster_split_counter <- 0L
  for (cid_old in unique(active_eps$cluster_id)) {
    idx <- which(active_eps$cluster_id == cid_old)
    if (length(idx) < 2) next

    n <- length(idx)
    starts <- as.Date(active_eps$ep_first_day[idx])
    ends   <- as.Date(active_eps$ep_last_day[idx])
    countries_v <- active_eps$country_id[idx]
    objects_v   <- active_eps$extracted_objects[idx]

    # Construit le graphe pondéré : poids d'arête = containment dans
    # le chevauchement temporel. Sous le seuil → pas d'arête.
    edge_i <- integer(0); edge_j <- integer(0); edge_w <- numeric(0)
    for (i in seq_len(n - 1L)) {
      for (j in (i + 1L):n) {
        ov_start <- max(starts[i], starts[j])
        ov_end   <- min(ends[i], ends[j])
        if (ov_end < ov_start) next  # pas de chevauchement direct
        ui <- get_urls_range(countries_v[i], objects_v[i], ov_start, ov_end)
        uj <- get_urls_range(countries_v[j], objects_v[j], ov_start, ov_end)
        if (!length(ui) || !length(uj)) {
          # Données manquantes : connexion temporelle faible mais on lie quand
          # même pour éviter de scinder un cluster valide à cause d'un trou.
          edge_i <- c(edge_i, i); edge_j <- c(edge_j, j); edge_w <- c(edge_w, 0.001)
          next
        }
        shared <- length(intersect(ui, uj))
        if (shared < ALERT_CLUSTER_MIN_SHARED_URLS) next
        containment <- shared / min(length(ui), length(uj))
        if (containment < ALERT_CLUSTER_CONTAINMENT) next
        edge_i <- c(edge_i, i); edge_j <- c(edge_j, j); edge_w <- c(edge_w, containment)
      }
    }

    if (!length(edge_i)) {
      # Aucune arête : tous les épisodes sont déconnectés → chacun seul
      roots <- seq_len(n)
    } else {
      # Communautés par Louvain (modularité) sur le graphe pondéré
      g <- igraph::make_empty_graph(n = n, directed = FALSE)
      g <- igraph::add_edges(g, rbind(edge_i, edge_j), attr = list(weight = edge_w))
      comm <- igraph::cluster_louvain(g, weights = igraph::E(g)$weight)
      roots <- as.integer(igraph::membership(comm))
    }
    uroots <- unique(roots)
    if (length(uroots) == 1L) next

    n_splits <- n_splits + 1L
    n_eps_split_out <- n_eps_split_out + (length(uroots) - 1L)
    comp_sizes <- vapply(uroots, function(r) sum(roots == r), integer(1))
    ord <- order(-comp_sizes)
    uroots_ord <- uroots[ord]
    for (k in seq_along(uroots_ord)) {
      r <- uroots_ord[k]
      comp_idx <- idx[roots == r]
      if (k == 1L) next  # plus grosse composante garde cid_old
      cluster_split_counter <- cluster_split_counter + 1L
      new_cid <- sprintf("%s-s%02d", cid_old, k - 1L)
      active_eps$cluster_id[comp_idx] <- new_cid
    }
  }

  cat("  →", n_splits, "clusters scindés (", n_eps_split_out,
      "nouveaux sous-clusters créés)\n", sep = " ")
  cat("  →", length(unique(active_eps$cluster_id)), "clusters finaux\n")

  # Pour chaque cluster, élire le "pivot" : le tier le plus élevé (rang le plus
  # bas dans la priorité), à égalité le pic le plus haut.
  TIER_RANK_R <- c(extreme=1L, tres_eleve=2L, eleve=3L, none=99L)
  active_eps <- active_eps |>
    dplyr::mutate(.tier_rank = vapply(ep_tier, function(t) {
      v <- TIER_RANK_R[t]; if (is.na(v)) 99L else v
    }, integer(1))) |>
    dplyr::group_by(cluster_id) |>
    dplyr::mutate(
      .min_rank = min(.tier_rank, na.rm = TRUE),
      .max_peak_in_min_rank = max(ifelse(.tier_rank == .min_rank, ep_peak, -Inf), na.rm = TRUE),
      cluster_pivot = (.tier_rank == .min_rank) & (ep_peak == .max_peak_in_min_rank),
      cluster_size  = dplyr::n()
    ) |>
    # En cas d'égalité parfaite (deux objets pic identique), on garde le
    # premier (déterministe par ordre d'apparition dans le groupe).
    dplyr::mutate(
      cluster_pivot = cluster_pivot & (cumsum(cluster_pivot) == 1L)
    ) |>
    dplyr::ungroup() |>
    dplyr::select(-.tier_rank, -.min_rank, -.max_peak_in_min_rank)

  # Joindre cluster_id, cluster_pivot, cluster_size sur df_episodes
  df_episodes <- df_episodes |>
    dplyr::left_join(
      active_eps |> dplyr::select(country_id, extracted_objects, .episode_idx,
                                  cluster_id, cluster_pivot, cluster_size),
      by = c("country_id", "extracted_objects", ".episode_idx")
    )

  n_clusters <- length(unique(active_eps$cluster_id))
  n_eps <- nrow(active_eps)
  cat("  →", n_eps, "épisodes regroupés en", n_clusters, "événements distincts (compression",
      sprintf("%.1f", n_eps / n_clusters), "x)\n")

  # ─── Étape 4c : absorption du contexte sous-seuil ──────────────────────
  # Pour chaque cluster, identifier les objets non-cluster du même pays dont
  # les articles pendant la fenêtre temporelle se concentrent fortement sur
  # ceux du pivot. Ces objets deviennent membres "contextuels" du cluster :
  # leur alert_level reste "none" mais ils héritent du cluster_id (avec un
  # flag alert_cluster_context=TRUE) pour apparaître dans la timeline.
  cat("Absorption du contexte sous-seuil (objets liés au pivot)...\n")

  clusters_window <- active_eps |>
    dplyr::group_by(cluster_id, country_id) |>
    dplyr::summarise(
      cluster_start = min(ep_first_day),
      cluster_end   = max(ep_last_day),
      .groups = "drop"
    )

  clusters_pivot <- active_eps |>
    dplyr::filter(cluster_pivot) |>
    dplyr::select(cluster_id, pivot_object = extracted_objects)

  clusters_meta <- clusters_window |>
    dplyr::left_join(clusters_pivot, by = "cluster_id")

  # Set des (pays, objet) qui ont déjà au moins un épisode actif : on évite
  # d'absorber un objet qui est lui-même actif (il fera son propre cluster
  # ou est déjà membre de celui-ci).
  active_set <- new.env(hash = TRUE, parent = emptyenv())
  for (k in seq_len(nrow(active_eps))) {
    assign(paste0(active_eps$country_id[k], "|", active_eps$extracted_objects[k]),
           TRUE, envir = active_set)
  }

  # Index rapide : pour chaque (country, date), liste des objets disponibles
  obj_by_country_date <- urls_by_obj_day |>
    dplyr::select(country_id, extracted_objects, date_utc)

  ctx_rows <- list()

  for (cmi in seq_len(nrow(clusters_meta))) {
    cid <- clusters_meta$cluster_id[cmi]
    c_country <- clusters_meta$country_id[cmi]
    pivot_obj <- clusters_meta$pivot_object[cmi]
    if (is.na(pivot_obj) || is.null(pivot_obj)) next
    cs <- clusters_meta$cluster_start[cmi]
    ce <- clusters_meta$cluster_end[cmi]

    pivot_urls <- get_urls_range(c_country, pivot_obj, cs, ce)
    if (length(pivot_urls) < ALERT_CLUSTER_CONTEXT_MIN_URLS) next

    cand_objs <- obj_by_country_date |>
      dplyr::filter(country_id == c_country,
                    date_utc >= cs, date_utc <= ce) |>
      dplyr::pull(extracted_objects) |>
      unique()

    for (obj in cand_objs) {
      if (obj == pivot_obj) next
      if (exists(paste0(c_country, "|", obj), envir = active_set, inherits = FALSE)) next

      obj_urls <- get_urls_range(c_country, obj, cs, ce)
      if (length(obj_urls) < ALERT_CLUSTER_CONTEXT_MIN_URLS) next
      shared <- length(intersect(obj_urls, pivot_urls))
      if (shared < ALERT_CLUSTER_CONTEXT_MIN_URLS) next
      containment <- shared / length(obj_urls)
      if (containment < ALERT_CLUSTER_CONTEXT_CONTAINMENT) next

      ctx_rows[[length(ctx_rows) + 1]] <- data.frame(
        country_id            = c_country,
        extracted_objects     = obj,
        alert_cluster_id_ctx  = cid,
        ctx_start             = cs,
        ctx_end               = ce,
        ctx_containment       = containment,
        stringsAsFactors      = FALSE
      )
    }
  }

  if (length(ctx_rows)) {
    df_context <- do.call(rbind, ctx_rows)
    # Un objet peut être candidat contexte pour plusieurs clusters
    # (épisodes simultanés). On garde le meilleur containment par
    # (country, object) puis on désambiguïse par date d'apparition.
    df_context <- df_context |>
      dplyr::group_by(country_id, extracted_objects) |>
      dplyr::slice_max(ctx_containment, n = 1, with_ties = FALSE) |>
      dplyr::ungroup()
    cat("  →", nrow(df_context), "membres contextuels absorbés sur",
        length(unique(df_context$alert_cluster_id_ctx)), "clusters\n")
  } else {
    df_context <- data.frame(
      country_id = character(0), extracted_objects = character(0),
      alert_cluster_id_ctx = character(0),
      ctx_start = as.Date(character(0)), ctx_end = as.Date(character(0)),
      ctx_containment = numeric(0),
      stringsAsFactors = FALSE
    )
    cat("  → 0 membre contextuel\n")
  }
} else {
  df_episodes$cluster_id    <- NA_character_
  df_episodes$cluster_pivot <- NA
  df_episodes$cluster_size  <- NA_integer_
  df_context <- data.frame(
    country_id = character(0), extracted_objects = character(0),
    alert_cluster_id_ctx = character(0),
    ctx_start = as.Date(character(0)), ctx_end = as.Date(character(0)),
    ctx_containment = numeric(0),
    stringsAsFactors = FALSE
  )
}

# ─── Étape 5 : propagation tier + métadonnées épisode vers chaque bloc ───────
df_index <- df_index_with_ep |>
  dplyr::left_join(
    df_episodes |> dplyr::select(country_id, extracted_objects, .episode_idx,
                                 ep_tier, ep_episode_id, ep_first_day, ep_last_day,
                                 ep_n_days, ep_peak, ep_status,
                                 cluster_id, cluster_pivot, cluster_size),
    by = c("country_id", "extracted_objects", ".episode_idx")
  ) |>
  dplyr::left_join(
    df_context, by = c("country_id", "extracted_objects")
  ) |>
  dplyr::mutate(
    alert_level             = ifelse(is.na(ep_tier), "none", ep_tier),
    alert_active            = alert_level %in% c("extreme", "tres_eleve", "eleve"),
    alert_episode_id        = ep_episode_id,
    alert_episode_first_day = ep_first_day,
    alert_episode_last_day  = ep_last_day,
    alert_episode_n_days    = ep_n_days,
    alert_episode_peak      = ep_peak,
    alert_episode_status    = ep_status,
    .ctx_in_window          = !is.na(alert_cluster_id_ctx) &
                              date_utc >= ctx_start & date_utc <= ctx_end,
    alert_cluster_context   = is.na(cluster_id) & .ctx_in_window,
    alert_cluster_id        = dplyr::coalesce(cluster_id,
                                              ifelse(.ctx_in_window, alert_cluster_id_ctx, NA_character_)),
    alert_cluster_pivot     = ifelse(is.na(cluster_pivot), FALSE, cluster_pivot),
    alert_cluster_size      = cluster_size
  ) |>
  dplyr::select(-ep_tier, -ep_episode_id, -ep_first_day, -ep_last_day,
                -ep_n_days, -ep_peak, -ep_status,
                -cluster_id, -cluster_pivot, -cluster_size,
                -alert_cluster_id_ctx, -ctx_start, -ctx_end, -ctx_containment,
                -.ctx_in_window,
                -.in_event_day, -.episode_idx)

# Propage cluster_size sur les lignes contextuelles (qui n'avaient pas
# d'épisode actif pour porter cette info) via un join cluster_id → size.
if (exists("active_eps") && nrow(active_eps) > 0) {
  .cluster_sizes <- active_eps |>
    dplyr::distinct(cluster_id, cluster_size)
  df_index <- df_index |>
    dplyr::left_join(.cluster_sizes, by = c("alert_cluster_id" = "cluster_id"),
                     suffix = c("", ".ctx")) |>
    dplyr::mutate(
      alert_cluster_size = dplyr::coalesce(alert_cluster_size, cluster_size)
    ) |>
    dplyr::select(-cluster_size)
}

cat("  →", sum(df_index$alert_active, na.rm = TRUE), "blocs d'alerte sur", nrow(df_index), "lignes\n")
cat("  → Distribution par niveau (blocs):\n")
tier_counts <- table(df_index$alert_level[df_index$alert_level != "none"])
for (lvl in c("extreme", "tres_eleve", "eleve")) {
  if (!is.null(tier_counts[lvl]) && !is.na(tier_counts[lvl])) {
    cat("     ", sprintf("%-12s", lvl), tier_counts[[lvl]], "\n")
  }
}
cat("  → Épisodes distincts par niveau:\n")
ep_tier_counts <- table(df_episodes$ep_tier[df_episodes$ep_tier != "none"])
for (lvl in c("extreme", "tres_eleve", "eleve")) {
  if (!is.null(ep_tier_counts[lvl]) && !is.na(ep_tier_counts[lvl])) {
    cat("     ", sprintf("%-12s", lvl), ep_tier_counts[[lvl]], "\n")
  }
}

# ─── Nœuds : top N par période × pays (toute la fenêtre historique) ───────────

df_nodes <- df_index |>
  dplyr::group_by(country_id, date_utc, time_interval_utc) |>
  dplyr::slice_max(indice, n = TOP_N_OBJECTS, with_ties = FALSE) |>
  dplyr::ungroup()

df_obj_media <- df_objects |>
  tidyr::separate_rows(extracted_objects, sep = ",") |>
  dplyr::mutate(
    extracted_objects = tolower(trimws(extracted_objects)),
    extracted_objects = stringr::str_remove_all(extracted_objects, "[[:punct:]]")
  ) |>
  dplyr::filter(!is.na(extracted_objects) & extracted_objects != "") |>
  dplyr::group_by(country_id, date_utc, time_interval_utc, extracted_objects) |>
  dplyr::summarise(media_ids = list(sort(unique(as.character(media_id)))), .groups = "drop")

# ─── Liens : co-occurrence (fenêtre graph seulement) ──────────────────────────

df_nodes_graph   <- df_nodes   |> dplyr::filter(date_utc >= graph_start)
df_objects_graph <- df_objects |> dplyr::filter(date_utc >= graph_start)

cat("Calcul des co-occurrences (", GRAPH_DAYS, "derniers jours)...\n")

df_obj_urls <- df_nodes_graph |>
  dplyr::mutate(
    url_list = purrr::map(urls, function(u) {
      tryCatch(jsonlite::fromJSON(u), error = function(e) character(0))
    })
  ) |>
  dplyr::select(country_id, date_utc, time_interval_utc, extracted_objects, url_list) |>
  tidyr::unnest(url_list) |>
  dplyr::rename(url = url_list) |>
  dplyr::filter(!is.na(url) & url != "")

df_edges <- df_obj_urls |>
  dplyr::inner_join(
    df_obj_urls |> dplyr::rename(extracted_objects_b = extracted_objects),
    by = c("country_id", "date_utc", "time_interval_utc", "url"),
    relationship = "many-to-many"
  ) |>
  dplyr::filter(extracted_objects < extracted_objects_b) |>
  dplyr::group_by(country_id, date_utc, time_interval_utc,
                  source = extracted_objects, target = extracted_objects_b) |>
  dplyr::summarise(value = dplyr::n(), .groups = "drop") |>
  dplyr::filter(value >= MIN_COOCCURRENCE)

df_obj_urls_media <- df_objects_graph |>
  dplyr::filter(!is.na(url) & url != "") |>
  tidyr::separate_rows(extracted_objects, sep = ",") |>
  dplyr::mutate(
    extracted_objects = tolower(trimws(extracted_objects)),
    extracted_objects = stringr::str_remove_all(extracted_objects, "[[:punct:]]")
  ) |>
  dplyr::filter(!is.na(extracted_objects) & extracted_objects != "") |>
  dplyr::select(country_id, date_utc, time_interval_utc, media_id, url, extracted_objects)

df_edges_media <- df_obj_urls_media |>
  dplyr::inner_join(
    df_obj_urls_media |> dplyr::rename(extracted_objects_b = extracted_objects),
    by = c("country_id", "date_utc", "time_interval_utc", "url"),
    relationship = "many-to-many"
  ) |>
  dplyr::mutate(media_id = dplyr::coalesce(media_id.x, media_id.y)) |>
  dplyr::filter(extracted_objects < extracted_objects_b) |>
  dplyr::group_by(country_id, date_utc, time_interval_utc,
                  source = extracted_objects, target = extracted_objects_b) |>
  dplyr::summarise(media_ids = list(sort(unique(as.character(media_id)))), .groups = "drop")

cat("  →", nrow(df_edges), "liens calculés\n")

# ─── Helpers ───────────────────────────────────────────────────────────────────

countries <- c("CAN", "QC", "USA")

parse_json_chr <- function(x) {
  if (is.na(x) || !nzchar(x)) return(character(0))
  tryCatch(as.character(jsonlite::fromJSON(x)), error = function(e) character(0))
}

rows_to_records <- function(df) {
  if (nrow(df) == 0) return(list())

  df_safe <- df |>
    dplyr::mutate(
      dplyr::across(tidyselect::where(~ inherits(.x, "Date")), as.character),
      dplyr::across(tidyselect::where(~ inherits(.x, "POSIXt")), as.character)
    )

  purrr::transpose(df_safe)
}

url_to_media <- {
  lkp <- df_objects |>
    dplyr::filter(!is.na(url) & url != "") |>
    dplyr::distinct(url, .keep_all = TRUE) |>
    dplyr::select(url, media_id)
  setNames(as.character(lkp$media_id), lkp$url)
}
# Par URL : fin du passage en Une (dernière observation, UTC) et minutes en Une —
# le site affiche « en Une jusqu'à 17h20 · 3h50 » dans le panneau d'articles.
url_to_until <- {
  lkp <- df_objects |>
    dplyr::filter(!is.na(url) & url != "", !is.na(headline_stop_utc)) |>
    dplyr::arrange(dplyr::desc(headline_stop_utc)) |>
    dplyr::distinct(url, .keep_all = TRUE)
  setNames(format(as.POSIXct(as.character(lkp$headline_stop_utc), tz = "UTC"), "%Y-%m-%dT%H:%M:%SZ"), lkp$url)
}
url_to_minutes <- if ("headline_minutes" %in% names(df_objects)) {
  lkp <- df_objects |>
    dplyr::filter(!is.na(url) & url != "", !is.na(headline_minutes)) |>
    dplyr::arrange(dplyr::desc(headline_stop_utc)) |>
    dplyr::distinct(url, .keep_all = TRUE)
  setNames(as.numeric(lkp$headline_minutes), lkp$url)
} else setNames(numeric(0), character(0))

build_articles <- function(urls_json, titles_json, max_articles = 15) {
  urls <- parse_json_chr(urls_json)
  if (!length(urls)) return(list())
  titles <- parse_json_chr(titles_json)
  if (!length(titles)) titles <- rep("", length(urls))
  if (length(titles) < length(urls)) titles <- c(titles, rep("", length(urls) - length(titles)))
  seen <- character(0)
  out  <- list()
  for (i in seq_along(urls)) {
    u <- urls[i]
    if (is.na(u) || !nzchar(u) || u %in% seen) next
    seen <- c(seen, u)
    title_i <- trimws(titles[i])
    media_i <- url_to_media[u]
    until_i <- url_to_until[u]
    min_i   <- url_to_minutes[u]
    out[[length(out) + 1]] <- list(
      title    = if (nzchar(title_i)) title_i else u,
      url      = u,
      media_id = if (!is.na(media_i)) unname(media_i) else NULL,
      until    = if (!is.na(until_i)) unname(until_i) else NULL,
      minutes  = if (length(min_i) && !is.na(min_i)) unname(min_i) else NULL
    )
    if (length(out) >= max_articles) break
  }
  out
}

# ─── Clustering événementiel ─────────────────────────────────────────────────
# Une alerte signale un OBJET. Mais plusieurs objets peuvent monter ensemble
# parce qu'ils couvrent le même événement (ex: WHO + Alberta + hantavirus →
# un seul événement: la situation hantavirus). On regroupe les alertes par
# pivot d'événement = objet ALERTÉ qui CONTIENT les articles des membres du
# cluster. Métrique: containment(membre → pivot) ≥ seuil.
#
# Contrainte sémantique: le pivot doit lui-même être en alerte. Sinon on
# afficherait un objet "calme" comme tête d'événement (ex: tage thompson
# pivote rasmus dahlin parce qu'il a plus d'articles, alors qu'il n'est
# pas alerté lui-même) — confusion pédagogique.
ALERT_EVENT_CONTAINMENT <- 0.5

parse_urls_set <- function(urls_json) {
  u <- parse_json_chr(urls_json)
  unique(u[!is.na(u) & nzchar(u)])
}

build_alert_events <- function(nodes_i) {
  # nodes_i: data frame d'une (country, période), Top N filtré, avec colonnes
  # extracted_objects, urls, alert_active, alert_level, n,
  # indice. Doit déjà être ordonné par desc(saillance).
  if (nrow(nodes_i) < 2) return(list())

  alert_idx <- which(isTRUE(nodes_i$alert_active) | nodes_i$alert_active %in% TRUE)
  if (!length(alert_idx)) return(list())

  urls_sets <- lapply(nodes_i$urls, parse_urls_set)

  # Pour chaque candidat-pivot ALERTÉ, lister les alertes (autres) dont
  # containment ≥ seuil. Pivot et membres sont tous des objets en alerte
  # active sur cette période; un objet non-alerté ne peut pas piloter un
  # événement même s'il agrège plus d'articles.
  candidates <- list()
  for (p in alert_idx) {
    pivot_urls <- urls_sets[[p]]
    if (length(pivot_urls) < 2) next  # pivot doit avoir au moins 2 articles
    members <- integer(0)
    contains <- numeric(0)
    for (a in alert_idx) {
      if (a == p) next
      member_urls <- urls_sets[[a]]
      if (!length(member_urls)) next
      cc <- length(intersect(member_urls, pivot_urls)) / length(member_urls)
      if (cc >= ALERT_EVENT_CONTAINMENT) {
        members <- c(members, a)
        contains <- c(contains, cc)
      }
    }
    if (length(members) > 0) {
      # Score qualité du pivot = precision × recall.
      #   precision = part des articles DU PIVOT qui appartiennent au cluster
      #               (pénalise un pivot qui couvre trop large)
      #   recall    = avg containment des membres vers le pivot (déjà calculé)
      member_urls_union <- character(0)
      for (mm in members) member_urls_union <- union(member_urls_union, urls_sets[[mm]])
      pivot_precision <- if (length(pivot_urls) > 0) {
        length(intersect(pivot_urls, member_urls_union)) / length(pivot_urls)
      } else 0
      avg_recall <- mean(contains)
      candidates[[length(candidates) + 1]] <- list(
        pivot = p, members = members, contains = contains,
        score = pivot_precision * avg_recall,
        pivot_urls_count = length(pivot_urls)
      )
    }
  }
  if (!length(candidates)) return(list())

  # Tri: score (precision × recall) desc, puis pivot le plus ciblé (urls min)
  # en départage. Favorise hantavirus (3 articles tous sur le sujet, p=1.0)
  # plutôt qu'ontario (4 articles dont 1 hors-cluster, p=0.75) quand les deux
  # couvrent les mêmes membres.
  candidates <- candidates[order(
    -sapply(candidates, function(c) c$score),
     sapply(candidates, function(c) c$pivot_urls_count)
  )]

  used <- integer(0)  # indices déjà consommés (pivot OU membre)
  events <- list()
  for (cl in candidates) {
    if (cl$pivot %in% used) next  # pivot déjà attribué à un autre cluster
    remaining_idx <- which(!cl$members %in% used)
    if (!length(remaining_idx)) next
    members <- cl$members[remaining_idx]
    contains <- cl$contains[remaining_idx]
    used <- c(used, cl$pivot, members)

    p <- cl$pivot
    pivot_id <- nodes_i$extracted_objects[p]
    pivot_urls <- urls_sets[[p]]

    # Articles partagés = intersection union(membres) ∩ pivot
    member_url_union <- character(0)
    for (m in members) member_url_union <- union(member_url_union, urls_sets[[m]])
    shared_urls <- intersect(member_url_union, pivot_urls)

    # Récupérer les objets {title,url,media_id} pour ces shared_urls.
    # Le pivot a ses propres articles déjà parsés; on filtre par URL.
    pivot_arts_full <- build_articles(nodes_i$urls[p], nodes_i$titles[p])
    shared_articles <- Filter(function(a) a$url %in% shared_urls, pivot_arts_full)

    events[[length(events) + 1]] <- list(
      pivot = list(
        id           = pivot_id,
        size         = round(nodes_i$indice[p], 3),
        n            = nodes_i$n[p],
        alert_level  = nodes_i$alert_level[p],
        alert_active = isTRUE(nodes_i$alert_active[p])
      ),
      members = purrr::map(seq_along(members), function(k) {
        m <- members[k]
        list(
          id           = nodes_i$extracted_objects[m],
          alert_level  = nodes_i$alert_level[m],
          n            = nodes_i$n[m],
          containment  = round(contains[k], 3)
        )
      }),
      shared_articles       = shared_articles,
      shared_articles_count = length(shared_urls),
      total_members         = length(members)
    )
  }
  events
}

make_periods_df <- function(df) {
  df |>
    dplyr::distinct(date_utc, time_interval_utc) |>
    dplyr::arrange(date_utc, time_interval_utc) |>
    dplyr::mutate(
      key   = paste0(date_utc, "_", time_interval_utc),
      label = {
        parts <- strsplit(time_interval_utc, "-")
        est_start <- (as.integer(sapply(parts, `[`, 1)) - 4) %% 24
        est_end   <- (as.integer(sapply(parts, `[`, 2)) - 4) %% 24
        est_interval <- paste0(est_start, "-", est_end)
        # Adjust date if interval crosses midnight (UTC 0-3 → EDT prev day 20-23)
        est_date <- ifelse(as.integer(sapply(parts, `[`, 1)) < 4,
                           format(as.Date(date_utc) - 1, "%b %d"),
                           format(as.Date(date_utc), "%b %d"))
        paste0(est_date, " · ", est_interval, " EDT")
      }
    )
}

make_periods_list <- function(df_p) {
  purrr::map(seq_len(nrow(df_p)), function(i) list(
    key      = df_p$key[i],
    date     = as.character(df_p$date_utc[i]),
    interval = df_p$time_interval_utc[i],
    label    = df_p$label[i]
  ))
}

all_media_ids <- df_objects |>
  dplyr::filter(!is.na(media_id) & media_id != "") |>
  dplyr::distinct(media_id) |>
  dplyr::arrange(media_id) |>
  dplyr::pull(media_id) |>
  as.character()

# ─── graph.json ────────────────────────────────────────────────────────────────

cat("\nAssemblage graph.json (", GRAPH_DAYS, "jours)...\n")

periods_graph <- make_periods_df(df_nodes_graph)

graphs_graph <- purrr::map(countries, function(country) {
  purrr::map(seq_len(nrow(periods_graph)), function(i) {
    d  <- periods_graph$date_utc[i]
    ti <- periods_graph$time_interval_utc[i]

    excl <- EXCLUSION_BY_COUNTRY[[country]]  # NULL si pays inconnu → aucune exclusion

    nodes_i    <- df_nodes_graph |> dplyr::filter(country_id == country, date_utc == d, time_interval_utc == ti) |> dplyr::filter(!tolower(extracted_objects) %in% excl) |> dplyr::arrange(dplyr::desc(indice))
    node_med_i <- df_obj_media   |> dplyr::filter(country_id == country, date_utc == d, time_interval_utc == ti)
    links_i    <- df_edges       |> dplyr::filter(country_id == country, date_utc == d, time_interval_utc == ti) |> dplyr::filter(!tolower(source) %in% excl, !tolower(target) %in% excl)
    link_med_i <- df_edges_media |> dplyr::filter(country_id == country, date_utc == d, time_interval_utc == ti) |> dplyr::filter(!tolower(source) %in% excl, !tolower(target) %in% excl)

    period_events <- build_alert_events(nodes_i)

    list(
      nodes = purrr::map(seq_len(nrow(nodes_i)), function(j) list(
        id        = nodes_i$extracted_objects[j],
        size      = round(nodes_i$indice[j], 3),
        n         = nodes_i$n[j],
        alert_level = nodes_i$alert_level[j],
        alert_active = isTRUE(nodes_i$alert_active[j]),
        alert_episode_id        = if (is.na(nodes_i$alert_episode_id[j])) NULL else nodes_i$alert_episode_id[j],
        alert_episode_first_day = if (is.na(nodes_i$alert_episode_first_day[j])) NULL else as.character(nodes_i$alert_episode_first_day[j]),
        alert_episode_last_day  = if (is.na(nodes_i$alert_episode_last_day[j]))  NULL else as.character(nodes_i$alert_episode_last_day[j]),
        alert_episode_n_days    = if (is.na(nodes_i$alert_episode_n_days[j]))    NULL else as.integer(nodes_i$alert_episode_n_days[j]),
        alert_episode_peak      = if (is.na(nodes_i$alert_episode_peak[j]))      NULL else round(nodes_i$alert_episode_peak[j], 3),
        alert_episode_status    = if (is.na(nodes_i$alert_episode_status[j]))    NULL else nodes_i$alert_episode_status[j],
        alert_cluster_id        = if (is.na(nodes_i$alert_cluster_id[j]))    NULL else nodes_i$alert_cluster_id[j],
        alert_cluster_pivot     = isTRUE(nodes_i$alert_cluster_pivot[j]),
        alert_cluster_size      = if (is.na(nodes_i$alert_cluster_size[j])) NULL else as.integer(nodes_i$alert_cluster_size[j]),
        alert_cluster_context   = isTRUE(nodes_i$alert_cluster_context[j]),
        articles  = build_articles(nodes_i$urls[j], nodes_i$titles[j]),
        media_ids = {
          mm <- node_med_i |> dplyr::filter(extracted_objects == nodes_i$extracted_objects[j])
          if (nrow(mm) == 0) character(0) else mm$media_ids[[1]]
        }
      )),
      links = purrr::map(seq_len(nrow(links_i)), function(j) list(
        source    = links_i$source[j],
        target    = links_i$target[j],
        value     = links_i$value[j],
        media_ids = {
          lm <- link_med_i |> dplyr::filter(source == links_i$source[j], target == links_i$target[j])
          if (nrow(lm) == 0) character(0) else lm$media_ids[[1]]
        }
      )),
      events = period_events
    )
  }) |> setNames(periods_graph$key)
}) |> setNames(countries)

# Persistance d'événements: lier les events des périodes consécutives
# par chevauchement de membres (Jaccard sur ids ≥ 0.5). Assigne un
# event_id stable à un événement qui persiste sur plusieurs périodes
# 4h. Permet au frontend de reconnaître qu'un cruise ship sur 5
# périodes consécutives = UN événement de 5 périodes, pas 5 events.
ALERT_EVENT_LINK_THRESHOLD <- 0.5

link_events_persistence <- function(graphs_country, periods_keys_ordered, country) {
  prev_events <- list()
  counter <- 0L
  for (pk in periods_keys_ordered) {
    gd <- graphs_country[[pk]]
    if (is.null(gd) || is.null(gd$events) || !length(gd$events)) {
      prev_events <- list()
      next
    }
    new_events <- list()
    for (ev in gd$events) {
      member_ids <- if (length(ev$members)) {
        vapply(ev$members, function(m) m$id, character(1))
      } else character(0)
      ev_signature <- c(ev$pivot$id, member_ids)

      best_pe <- NULL
      best_jaccard <- 0
      for (pe in prev_events) {
        pe_member_ids <- if (length(pe$members)) {
          vapply(pe$members, function(m) m$id, character(1))
        } else character(0)
        pe_signature <- c(pe$pivot$id, pe_member_ids)
        union_size <- length(union(ev_signature, pe_signature))
        if (union_size <= 0) next
        j <- length(intersect(ev_signature, pe_signature)) / union_size
        if (j > best_jaccard) {
          best_jaccard <- j
          best_pe <- pe
        }
      }
      if (best_jaccard >= ALERT_EVENT_LINK_THRESHOLD && !is.null(best_pe)) {
        ev$event_id <- best_pe$event_id
        ev$is_continuation <- TRUE
        ev$continuation_jaccard <- round(best_jaccard, 3)
      } else {
        counter <- counter + 1L
        ev$event_id <- paste0(country, "-ev-", counter, "-", ev$pivot$id)
        ev$is_continuation <- FALSE
        ev$continuation_jaccard <- NULL
      }
      new_events[[length(new_events) + 1]] <- ev
    }
    graphs_country[[pk]]$events <- new_events
    prev_events <- new_events
  }
  graphs_country
}

graphs_graph <- purrr::imap(graphs_graph, function(graphs_country, country) {
  link_events_persistence(graphs_country, periods_graph$key, country)
})

result_graph <- list(
  meta = list(
    generated_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    mode         = "graph",
    graph_days   = GRAPH_DAYS,
    top_n        = TOP_N_OBJECTS,
    alert_thresholds = list(
      # Taxonomie 3 niveaux : pic vs paliers de saillance par pays.
      # extreme    : pic >= p99
      # tres_eleve : pic ∈ [p95, p99[
      # eleve      : pic ∈ [p80, p95[
      cluster_overlap_frac = ALERT_CLUSTER_OVERLAP_FRAC,
      block_hours          = 4,
      event_containment    = ALERT_EVENT_CONTAINMENT
    ),
    # Paliers de saillance absolue par pays (percentiles de la distribution
    # empirique sur la fenêtre HISTORY_DAYS). Frontend dérive le niveau
    # d'alerte (extreme/tres_eleve/eleve) à partir du pic vs ces seuils.
    salience_tiers = salience_tiers,
    index        = INDEX_META,
    media_ids    = all_media_ids,
    periods      = make_periods_list(periods_graph),
    countries    = countries
  ),
  graphs = graphs_graph
)


# ─── timeseries.json ───────────────────────────────────────────────────────────

cat("\nAssemblage timeseries.json (", HISTORY_DAYS, "jours, sans articles)...\n")

periods_ts <- make_periods_df(df_nodes)

# On bâtit en parallèle :
#   - graphs_ts : nœuds (id/size/n) sans articles → fichier léger pour le chart
#   - articles_ts : articles indexés par country / period / node_id → fichier lourd lazy-load
graphs_ts <- list()
articles_ts <- list()

for (country in countries) {
  excl <- EXCLUSION_BY_COUNTRY[[country]]
  graphs_country <- list()
  articles_country <- list()
  for (i in seq_len(nrow(periods_ts))) {
    d  <- periods_ts$date_utc[i]
    ti <- periods_ts$time_interval_utc[i]
    pk <- periods_ts$key[i]

    nodes_i <- df_nodes |>
      dplyr::filter(country_id == country, date_utc == d, time_interval_utc == ti) |>
      dplyr::filter(!tolower(extracted_objects) %in% excl) |>
      dplyr::arrange(dplyr::desc(indice))

    period_nodes <- list()
    period_articles <- list()
    if (nrow(nodes_i) > 0) {
      for (j in seq_len(nrow(nodes_i))) {
        nid <- nodes_i$extracted_objects[j]
        period_nodes[[length(period_nodes) + 1]] <- list(
          id             = nid,
          size           = round(nodes_i$indice[j], 3),
          n              = nodes_i$n[j],
          alert_level    = nodes_i$alert_level[j],
          alert_active   = isTRUE(nodes_i$alert_active[j]),
          alert_episode_id        = if (is.na(nodes_i$alert_episode_id[j])) NULL else nodes_i$alert_episode_id[j],
          alert_episode_first_day = if (is.na(nodes_i$alert_episode_first_day[j])) NULL else as.character(nodes_i$alert_episode_first_day[j]),
          alert_episode_last_day  = if (is.na(nodes_i$alert_episode_last_day[j]))  NULL else as.character(nodes_i$alert_episode_last_day[j]),
          alert_episode_n_days    = if (is.na(nodes_i$alert_episode_n_days[j]))    NULL else as.integer(nodes_i$alert_episode_n_days[j]),
          alert_episode_peak      = if (is.na(nodes_i$alert_episode_peak[j]))      NULL else round(nodes_i$alert_episode_peak[j], 3),
          alert_episode_status    = if (is.na(nodes_i$alert_episode_status[j]))    NULL else nodes_i$alert_episode_status[j],
          alert_cluster_id        = if (is.na(nodes_i$alert_cluster_id[j]))    NULL else nodes_i$alert_cluster_id[j],
          alert_cluster_pivot     = isTRUE(nodes_i$alert_cluster_pivot[j]),
          alert_cluster_size      = if (is.na(nodes_i$alert_cluster_size[j])) NULL else as.integer(nodes_i$alert_cluster_size[j]),
          alert_cluster_context   = isTRUE(nodes_i$alert_cluster_context[j])
        )
        arts <- build_articles(nodes_i$urls[j], nodes_i$titles[j])
        if (length(arts) > 0) period_articles[[nid]] <- arts
      }
    }

    graphs_country[[pk]] <- list(
      nodes = period_nodes,
      links = list()
    )
    articles_country[[pk]] <- period_articles
  }
  graphs_ts[[country]] <- graphs_country
  articles_ts[[country]] <- articles_country
}

result_ts <- list(
  meta = list(
    generated_at  = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    mode          = "timeseries",
    history_days  = HISTORY_DAYS,
    top_n         = TOP_N_OBJECTS,
    alert_thresholds = list(
      cluster_overlap_frac = ALERT_CLUSTER_OVERLAP_FRAC,
      block_hours          = 4
    ),
    salience_tiers = salience_tiers,
    index         = INDEX_META,
    periods       = make_periods_list(periods_ts),
    countries     = countries
  ),
  graphs = graphs_ts
)



# ─── monitor_input.json (tops entrée complets) ───────────────────────────────

cat("\nAssemblage monitor_input.json (tops entrée)...\n")

required_index_cols <- c(
  "country_id", "date_utc", "time_interval_utc", "extracted_objects",
  "absolute_normalized_index", "salience_index", "n", "urls", "titles"
)
required_objects_cols <- c(
  "country_id", "time_interval_utc", "media_id", "url",
  "headline_stop_utc", "extracted_objects"
)

missing_index_cols <- setdiff(required_index_cols, names(df_index))
missing_objects_cols <- setdiff(required_objects_cols, names(df_objects))

if (length(missing_index_cols) > 0) {
  stop("Colonnes manquantes dans df_index: ", paste(missing_index_cols, collapse = ", "))
}
if (length(missing_objects_cols) > 0) {
  stop("Colonnes manquantes dans df_objects: ", paste(missing_objects_cols, collapse = ", "))
}

latest_periods <- df_index |>
  dplyr::distinct(country_id, date_utc, time_interval_utc) |>
  dplyr::arrange(country_id, dplyr::desc(date_utc), dplyr::desc(time_interval_utc)) |>
  dplyr::group_by(country_id) |>
  dplyr::slice_head(n = 1) |>
  dplyr::ungroup() |>
  dplyr::mutate(period_key = paste0(date_utc, "_", time_interval_utc))

build_top_input_rows <- function(country) {
  p <- latest_periods |>
    dplyr::filter(country_id == country)

  if (nrow(p) == 0) {
    return(list(
      period_key = NULL,
      salient_index_top = list(),
      salient_objects_top = list()
    ))
  }

  d <- p$date_utc[[1]]
  ti <- p$time_interval_utc[[1]]
  pk <- p$period_key[[1]]

  idx_top <- df_index |>
    dplyr::filter(country_id == country, date_utc == d, time_interval_utc == ti) |>
    dplyr::arrange(dplyr::desc(indice), dplyr::desc(n)) |>
    dplyr::slice_head(n = TOP_N_OBJECTS)

  obj_top <- df_objects |>
    dplyr::mutate(period_date = as.Date(substr(as.character(headline_stop_utc), 1, 10))) |>
    dplyr::filter(country_id == country, period_date == d, time_interval_utc == ti) |>
    dplyr::arrange(dplyr::desc(headline_stop_utc)) |>
    dplyr::select(-period_date) |>
    dplyr::slice_head(n = TOP_N_OBJECTS)

  list(
    period_key = pk,
    salient_index_top = rows_to_records(idx_top),
    salient_objects_top = rows_to_records(obj_top)
  )
}

by_country <- purrr::map(countries, build_top_input_rows) |>
  stats::setNames(countries)

monitor_input <- list(
  meta = list(
    generated_at = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    top_n = TOP_N_OBJECTS,
    countries = countries,
    columns = list(
      salient_index = names(df_index),
      salient_objects = names(df_objects)
    )
  ),
  by_country = by_country
)

jsonlite::write_json(monitor_input, MONITOR_INPUT_FILE, auto_unbox = TRUE, pretty = FALSE)
cat("✓ monitor_input.json:", round(file.size(MONITOR_INPUT_FILE) / 1024, 1), "Ko\n")


# ─── Sorties v2 : données découpées pour R2 (issue #59) ───────────────────────
# Même calcul, écriture différente : au lieu de 3 gros fichiers, des petits
# fichiers que le site charge à la demande (site/assets/js/radar-data.js les
# recompose dans l'ancienne forme). Préfixe « v2/ » dans le bucket.
#   index.json                         métadonnées, fenêtre, dernière période par pays
#   latest.json                        dernière période complète par pays (menu, badges)
#   periods/{AAAA}.json                liste des blocs 4 h de l'année
#   days/{pays}/{AAAA-MM-JJ}.json      les blocs du jour : nœuds (sans articles), liens, événements
#   articles/{pays}/{AAAA-MM-JJ}.json  titres du jour par bloc et par objet
#   series/{pays}/{AAAA}.json          série compacte [idx_bloc, size, n, niveau] par objet ;
#                                      `hors_classement` : [idx_bloc, size, n] des lieux mesurés mais écartés
#   episodes/{pays}/{AAAA}.json        épisodes d'alerte, regroupements, contexte

cat("\nAssemblage des sorties v2 (données découpées)...\n")

V2_DIR <- file.path(OUT_DIR, "out_r2", "v2")
dir.create(V2_DIR, recursive = TRUE, showWarnings = FALSE)

write_v2 <- function(x, ...) {
  path <- file.path(V2_DIR, ...)
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  jsonlite::write_json(x, path, auto_unbox = TRUE, pretty = FALSE, null = "null", na = "null")
}

LEVEL_CODE <- c(none = 0L, eleve = 1L, tres_eleve = 2L, extreme = 3L)
generated_at_v2 <- format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")

periods_all <- periods_ts |>
  dplyr::mutate(year = format(as.Date(date_utc), "%Y"))

# periods/{AAAA}.json
for (yr in unique(periods_all$year)) {
  pp <- periods_all |> dplyr::filter(year == yr)
  write_v2(list(year = as.integer(yr), periods = make_periods_list(pp)), "periods", paste0(yr, ".json"))
}

latest_by_country <- list()
dates_by_country  <- list()

for (country in countries) {
  gts   <- graphs_ts[[country]]        # nœuds sans articles, toute la fenêtre
  ggr   <- graphs_graph[[country]]     # nœuds avec articles + media_ids, liens, événements (14 j)
  arts  <- articles_ts[[country]]      # articles par période et objet, toute la fenêtre
  keys  <- periods_all$key
  dates <- as.character(periods_all$date_utc)
  dates_by_country[[country]] <- sort(unique(dates))

  # media_ids par (période, objet) sur toute la fenêtre
  med_country <- df_obj_media |> dplyr::filter(country_id == country) |>
    dplyr::mutate(key = paste0(date_utc, "_", time_interval_utc))
  # Lieux hors classement de ce pays, sur les éditions publiées seulement
  hors_c <- df_hors |> dplyr::filter(country_id == country, key %in% keys)

  # days/ et articles/
  for (d in dates_by_country[[country]]) {
    keys_d <- keys[dates == d]
    day_periods <- list()
    day_articles <- list()
    for (pk in keys_d) {
      nodes_pk <- gts[[pk]]$nodes
      if (length(nodes_pk)) {
        md <- med_country |> dplyr::filter(key == pk)
        nodes_pk <- lapply(nodes_pk, function(nd) {
          mm <- md |> dplyr::filter(extracted_objects == nd$id)
          nd$media_ids <- I(if (nrow(mm) == 0) character(0) else mm$media_ids[[1]])  # I() : toujours un tableau JSON
          nd
        })
      }
      day_periods[[pk]] <- list(
        nodes  = nodes_pk,
        links  = if (!is.null(ggr[[pk]])) ggr[[pk]]$links  else list(),
        events = if (!is.null(ggr[[pk]])) ggr[[pk]]$events else list()
      )
      day_articles[[pk]] <- if (is.null(arts[[pk]])) structure(list(), names = character(0)) else arts[[pk]]
      # Titres des lieux hors classement : même forme, sous leur propre nom d'objet
      hp <- hors_c[hors_c$key == pk, , drop = FALSE]
      for (j in seq_len(nrow(hp))) {
        a_j <- build_articles(hp$urls[j], hp$titles[j])
        if (length(a_j) > 0) day_articles[[pk]][[hp$extracted_objects[j]]] <- a_j
      }
    }
    write_v2(list(country = country, date = d, periods = day_periods),
             "days", country, paste0(d, ".json"))
    write_v2(list(country = country, date = d, periods = day_articles),
             "articles", country, paste0(d, ".json"))
  }

  # series/{AAAA}.json : [idx_bloc (0-based dans l'année), size, n, niveau]
  for (yr in unique(periods_all$year)) {
    keys_y <- periods_all$key[periods_all$year == yr]
    objs <- list()
    for (i in seq_along(keys_y)) {
      pk <- keys_y[i]
      for (nd in gts[[pk]]$nodes) {
        lvl <- LEVEL_CODE[nd$alert_level]; if (is.na(lvl)) lvl <- 0L
        objs[[nd$id]] <- c(objs[[nd$id]], list(list(i - 1L, nd$size, nd$n, unname(lvl))))
      }
    }
    # hors_classement : [idx_bloc, size, n] par lieu mesuré mais écarté des palmarès
    hors <- structure(list(), names = character(0))
    hy <- hors_c |> dplyr::mutate(i = match(key, keys_y)) |> dplyr::filter(!is.na(i)) |> dplyr::arrange(extracted_objects, i)
    for (id in unique(hy$extracted_objects)) {
      r <- hy[hy$extracted_objects == id, , drop = FALSE]
      hors[[id]] <- lapply(seq_len(nrow(r)), function(j) list(r$i[j] - 1L, round(r$indice[j], 3), r$n[j]))
    }
    write_v2(list(country = country, year = as.integer(yr), periods = I(keys_y), objects = objs,
                  hors_classement = hors),
             "series", country, paste0(yr, ".json"))
  }

  # episodes/{AAAA}.json : épisodes (année du premier jour) + contexte
  eps_c <- df_episodes |> dplyr::filter(country_id == country, ep_tier != "none")
  ctx_c <- df_context  |> dplyr::filter(country_id == country)
  for (yr in unique(periods_all$year)) {
    eps_y <- eps_c |> dplyr::filter(format(as.Date(ep_first_day), "%Y") == yr)
    ctx_y <- ctx_c |> dplyr::filter(format(as.Date(ctx_start), "%Y") == yr)
    write_v2(list(
      country = country, year = as.integer(yr),
      episodes = purrr::map(seq_len(nrow(eps_y)), function(k) list(
        id        = eps_y$ep_episode_id[k],
        object    = eps_y$extracted_objects[k],
        first_day = as.character(eps_y$ep_first_day[k]),
        last_day  = as.character(eps_y$ep_last_day[k]),
        n_days    = as.integer(eps_y$ep_n_days[k]),
        peak      = round(eps_y$ep_peak[k], 3),
        status    = eps_y$ep_status[k],
        level     = eps_y$ep_tier[k],
        cluster_id    = if (is.na(eps_y$cluster_id[k])) NULL else eps_y$cluster_id[k],
        cluster_pivot = isTRUE(eps_y$cluster_pivot[k]),
        cluster_size  = if (is.na(eps_y$cluster_size[k])) NULL else as.integer(eps_y$cluster_size[k])
      )),
      context = purrr::map(seq_len(nrow(ctx_y)), function(k) list(
        object     = ctx_y$extracted_objects[k],
        cluster_id = ctx_y$alert_cluster_id_ctx[k],
        start      = as.character(ctx_y$ctx_start[k]),
        end        = as.character(ctx_y$ctx_end[k])
      ))
    ), "episodes", country, paste0(yr, ".json"))
  }

  # latest : dernière période de la fenêtre graph (nœuds avec articles + media_ids)
  last_key <- periods_graph$key[nrow(periods_graph)]
  latest_by_country[[country]] <- list(
    period = make_periods_list(periods_graph |> dplyr::slice_tail(n = 1))[[1]],
    nodes  = lapply(ggr[[last_key]]$nodes, function(nd) { nd$media_ids <- I(as.character(nd$media_ids)); nd }),
    links  = ggr[[last_key]]$links,
    events = ggr[[last_key]]$events
  )
}

write_v2(list(generated_at = generated_at_v2, countries = I(countries), by_country = latest_by_country),
         "latest.json")

write_v2(list(
  generated_at     = generated_at_v2,
  version          = 2L,
  countries        = I(countries),
  salience_tiers   = salience_tiers,
  alert_thresholds = result_graph$meta$alert_thresholds,
  index            = INDEX_META,
  media_ids        = I(all_media_ids),
  top_n            = TOP_N_OBJECTS,
  history_days     = HISTORY_DAYS,
  graph_days       = GRAPH_DAYS,
  window           = list(start = as.character(min(periods_all$date_utc)),
                          end   = as.character(max(periods_all$date_utc))),
  years            = I(as.integer(unique(periods_all$year))),
  dates            = lapply(dates_by_country, I),
  latest_period    = lapply(latest_by_country, function(x) x$period$key)
), "index.json")

n_v2 <- length(list.files(V2_DIR, recursive = TRUE))
cat("✓ out_r2/v2       :", n_v2, "fichiers,",
    round(sum(file.size(list.files(V2_DIR, recursive = TRUE, full.names = TRUE))) / 1024 / 1024, 2), "Mo\n")

cat("\nFini!\n")
