<!--
================================================================================
INSTRUCTIONS POUR L'IA QUI VA CONVERTIR CE FICHIER EN HTML
================================================================================

OBJECTIF
  Convertir ce markdown en NOUVELLE page HTML pour le site radarplus.org.
  Cette page n'existe pas encore sur le site. URL cible : radarplus.org/methodologie.html

EMPLACEMENT SUR LE SITE
  Ajouter un nouveau lien « Méthodologie » dans la navigation principale
  (à côté de « Radar+ », « Constellation », « Évolution », « Statistiques »,
  « Les Unes »).

AUDIENCE CIBLE
  Chercheurs, journalistes, étudiants gradués. Niveau de précision élevé
  assumé. La page doit pouvoir résister à un examen critique scientifique.

STRUCTURE ATTENDUE
  - Titre principal (h1) : « Méthodologie »
  - Sous-titre : « Comment Radar+ produit ses indices de saillance médiatique »
  - SOMMAIRE NAVIGABLE (TOC) en haut, avec ancres cliquables vers chaque
    section. Chaque entrée scrolle vers la section correspondante.
  - 10 sections principales (h2) numérotées, chacune avec sous-sections (h3)
  - Section finale « Sources » avec liste ordonnée numérotée

CONVENTIONS À RESPECTER (importantes)
  1. Citations [^N] dans le texte : <sup><a href="#ref-N">N</a></sup>
  2. Notes de bas de page : <li id="ref-N">…</li>
  3. Sommaire : ancres vers <h2 id="sec-1">…</h2> etc.
  4. CSS : html { scroll-behavior: smooth; } pour le scroll fluide
  5. Liens externes (DOI, GitHub) : target="_blank" rel="noopener noreferrer"
  6. Préserver les accents français
  7. Préserver les blocs de code inline (notation `pond_time = …`) avec <code>
  8. Le tableau des durées moyennes par média (§5.1) doit devenir un <table>
     HTML propre, avec <thead>, <tbody>, alignement à droite pour la colonne
     numérique
  9. Les blockquotes markdown (>) deviennent <blockquote>, à styliser
     visiblement (encart bordure / fond léger)
  10. Le tableau des fenêtres temporelles (§6) idem : <table> propre
  11. lang="fr", <meta charset="UTF-8">

STYLE / DESIGN
  Page longue et dense — privilégier la lisibilité :
  - Largeur maximale ~720px pour le corps de texte
  - Sommaire (TOC) éventuellement en sticky ou en colonne latérale sur écrans
    larges (optionnel)
  - Bouton « Retour en haut » à la fin (optionnel)
  - Reprendre la palette et la typographie du reste du site

NE PAS CONVERTIR
  Ce bloc « INSTRUCTIONS POUR L'IA » (commentaire HTML, à supprimer)

================================================================================
-->

# Méthodologie

## Comment Radar+ produit ses indices de saillance médiatique

---

## Sommaire

1. Cadre conceptuel
2. Architecture de collecte
3. Identification des objets médiatiques
4. Mesure de la saillance : la Une, puis trois facettes
5. Calcul des indices
6. Fenêtres temporelles
7. Validation et fiabilité
8. Limites méthodologiques
9. Reproductibilité et accès aux données
10. Sources

---

## 1. Cadre conceptuel

### 1.1 Saillance médiatique : définition opérationnelle

La **saillance** est définie dans la littérature scientifique comme la **prépondérance d'un enjeu ou d'une question dans une sphère donnée** [^1] [^2]. Appliquée aux médias, elle permet de comprendre l'importance accordée par les groupes médiatiques à une nouvelle, un événement, un enjeu, une personne ou un groupe. La saillance médiatique est utilisée dans la littérature comme proxy de l'opinion publique [^3] [^4] [^5], proxy de la sphère politique [^2] [^6], ou comme un mécanisme de sélection et de cadrage de l'information [^6].

### 1.2 Deux types de saillance

Radar+ articule sa mesure autour de **deux axes complémentaires** :

- **Saillance verticale** — le **positionnement des nouvelles** sur la page d'accueil d'un média. Une nouvelle « à la Une », définie comme la première en importance sur la page, est plus saillante que celle située en dessous, qui elle-même est plus saillante que la suivante. C'est cette saillance que les indices calculent en continu.

- **Saillance horizontale** — l'**importance relative des médias entre eux** dans un écosystème médiatique donné. Tous les médias d'un territoire ne pèsent pas le même poids : certains structurent l'agenda public davantage que d'autres. Cette saillance se reflète dans le **choix même des médias** suivis (voir §2 Architecture de collecte).

L'objectif central de Radar+ n'est donc pas de collecter l'ensemble des données de tous les médias d'un territoire, mais bien d'**entreposer les nouvelles les plus saillantes (saillance verticale) des médias les plus saillants (saillance horizontale)**.

### 1.3 Pourquoi la page d'accueil

La page d'accueil constitue la **vitrine éditoriale** d'un média : c'est le lieu où la rédaction décide, en continu, ce qui mérite d'être vu en premier, en plus gros, et le plus longtemps. Elle reflète donc explicitement les priorités éditoriales — bien plus directement que le simple décompte des articles publiés. Cette approche s'inscrit dans la lignée des travaux fondateurs en *agenda-setting* [^6] [^7], qui établissent que les médias structurent les priorités du public moins par ce qu'ils disent que par ce qu'ils mettent en avant [^8].

### 1.4 Articulation théorique

Trois littératures encadrent la démarche :

- **L'agenda-setting** [^6] [^7] : les médias dictent à quoi penser plus qu'ils ne dictent quoi penser.
- **La fragmentation médiatique** [^9] : dans un environnement saturé et hybride [^10], les choix éditoriaux divergent et alimentent des publics aux référents distincts.
- **La saillance comme objet mesurable** [^11] : mesurer rigoureusement ce que chaque média met en avant permet de quantifier des asymétries auparavant intuitives.

---

## 2. Architecture de collecte

### 2.1 Capture continue

Le développement de Radar+ a commencé en **septembre 2018** au sein de la CLESSN; la première collecte publique a été déployée en **septembre 2019** à l'occasion de l'élection fédérale canadienne, avec un site web dédié et des publications quotidiennes sur les réseaux sociaux. Sa collecte a connu quatre générations techniques : une capture toutes les **5 minutes** en 2019 et 2020, environ toutes les **15 minutes** de 2021 à l'automne 2022, puis toutes les **10 minutes** depuis le **17 avril 2023**. Cette date marque le début de la série continue que Radar+ exploite ; la collecte s'était arrêtée de novembre 2022 à avril 2023, et les données antérieures sont conservées à part. Pour chaque capture, le système conserve :

- la **page d'accueil complète**, telle que le média la servait;
- la **Une** de la page — l'élément éditorial le plus haut et le plus visible — : son adresse, son titre et le texte de l'article;
- l'**horodatage** précis.

Comme la page entière est archivée, la position et la taille de chaque titre restent mesurables après coup; elles ne sont pas encore calculées (voir §4.1). La granularité de 10 minutes est un compromis entre fidélité à la dynamique éditoriale (une Une peut changer plusieurs fois par heure lors d'événements vifs) et coûts de stockage. Depuis mai 2024, l'archive compte plus de **1,6 million de pages d'accueil** (au 11 juillet 2026). La collecte connaît des pannes, comme tout système de ce type : chacune, avec sa durée et son traitement, est documentée en direct sur la page [Sonar](sonar.html).

### 2.2 Médias suivis

Au moment de la mise en ligne publique du site, Radar+ collecte les pages d'accueil de **15 médias actifs** répartis comme suit :

- **Québec (6)** : Radio-Canada, La Presse, Le Devoir, TVA Nouvelles, Journal de Montréal, Montreal Gazette
- **Canada hors Québec (7)** : CBC, CTV News, Global News, Toronto Star, The Globe and Mail, National Post, Vancouver Sun
- **États-Unis (2)** : CNN, Fox News

D'autres sources américaines (*The New York Times*, *The Wall Street Journal*) ont été suivies par le passé puis débranchées, principalement pour des raisons d'accès et d'évolution de paywalls. Une expansion vers les médias britanniques, français et belges est en cours, ce qui portera la couverture à **41 médias** à terme.

### 2.3 Critères de sélection des sources

La sélection des médias respecte le postulat de la **saillance horizontale** (§1.2) : il s'agit de retenir les médias les plus structurants d'un écosystème, pas l'ensemble exhaustif. Pour chaque écosystème médiatique, **3 à 10 sources** sont retenues selon **quatre critères** approuvés par le comité scientifique de la CLESSN [^12] :

**1. Fiabilité.** Les médias doivent diffuser des nouvelles journalistiques (pas de tabloïdes). L'ajout d'une source est appuyé sur des sources fiables et académiques justifiant son professionnalisme. La fiabilité d'un média est critique pour la confiance que l'audience lui accorde, les sources fiables étant plus persuasives auprès des lecteurs [^13]. Selon Miller et Peterson, quatre dimensions caractérisent le degré d'attitude : **importance, accessibilité, ambivalence et certitude** [^2]. Les articles dans les journaux et sites de nouvelles présentent un niveau de qualité et de fiabilité supérieur à d'autres sources comme la radio, la télévision ou les réseaux sociaux [^14].

**2. Diversité.** Les médias retenus doivent ensemble représenter la diversité du public d'un écosystème : éventail de **positions idéologiques, langues, cultures et orientations politiques**. Les médias ont un pouvoir de sélection et de cadrage [^15] qui oriente la perception des débats publics; multiplier les angles évite la sélection partiale d'informations [^14]. La partialité de certains médias et leurs tendances ont un impact significatif sur l'opinion publique, surtout lorsque l'audience ne perçoit pas ces penchants.

**3. Portée.** Les médias retenus doivent avoir une **large audience** dans leur écosystème. Avec le temps, les médias sont devenus des centralisateurs d'opinions et de valeurs collectives, structurant la solidarité sociale et l'interprétation partagée du monde [^16]. Plus un média gagne en popularité, plus son audience grandit et plus sa voix gagne en importance auprès des institutions politiques, influençant d'autant sa saillance. Pour quantifier l'audience, des **sources fiables nationales** (par exemple le CRTC au Canada) sont consultées.

**4. Format.** Les médias de Radar+ visent un **équilibre entre formats** : journaux papier, radio, télévision et médias numériques. Tous doivent toutefois disposer d'une page d'accueil web active pour permettre la collecte en continu (la collecte des contenus audio est en développement). Le format médiatique influence le contenu disponible (un journal détaille plus qu'un bulletin télévisé contraint par le temps [^6]) et la mémorisation des nouvelles par le public [^2]. Médias en ligne et médias papier ont un impact comparable sur l'opinion publique mais selon des mécanismes différents et auprès de groupes distincts [^17] : balancer les formats améliore donc la représentation des réalités sociales d'un territoire.

> **À retenir** — chaque écosystème médiatique présente ses particularités. La sélection demeure flexible et conciliante, mais doit toujours servir l'objectif central : la mise en évidence de la **saillance** comme facteur déterminant.

### 2.4 Infrastructure technique

Les données sont archivées et traitées dans une infrastructure **cloud (Amazon Web Services)** depuis 2024, avec environnements de développement, d'acceptation et de production séparés. Le pipeline de traitement est orchestré sur la plateforme **Ellipse** de la CLESSN, qui mutualise les outils techniques entre les modules de la Vitrine démocratique (Polimètre+, Radar+, Agora+).

---

## 3. Identification des objets médiatiques

### 3.1 Définition d'un objet médiatique

Un **objet médiatique** est une entité nommée, identifiable et suivie dans le temps. Quatre grandes catégories sont retenues :

- **Personnes** : politiciens, dirigeants, personnalités publiques (ex. *Donald Trump*, *Mark Carney*);
- **Enjeux** : thèmes politiques et sociaux (ex. *immigration*, *climat*, *économie*);
- **Institutions et organisations** : (ex. *Cour suprême*, *Hydro-Québec*, *Hamas*);
- **Lieux** : (ex. *Ottawa*, *Kyiv*, *Gaza*).

### 3.2 Pipeline d'extraction

Toutes les 4 heures, le titre et le texte de chaque Une sont analysés par un **grand modèle de langue**, qui en extrait les objets saillants (personnes, enjeux, institutions, lieux) sans s'appuyer sur une liste fermée — ce qui permet de détecter un nouvel acteur ou une crise inattendue. Le même modèle harmonise les variantes d'un objet (*Donald J. Trump*, *Trump*, *le président américain*) et ses correspondances entre le français et l'anglais (*Cour suprême* / *Supreme Court*), une étape essentielle pour comparer des médias de langues différentes. De mai 2025 au 1er décembre 2026, ce modèle a été **GPT-4o** (OpenAI). Depuis le 1er décembre 2026 (bloc de 23 h, heure de Montréal), c'est **Claude Sonnet 5** (Anthropic), avec la même consigne. Si Claude ne répond pas, la Une est confiée à GPT-4o, et chaque réponse garde la trace du modèle qui l'a produite.

Ce changement a été mesuré avant d'être fait. Sur 382 Unes des 24 et 25 novembre 2026, analysées par les deux modèles, Claude retrouve 66 % des objets de GPT-4o; GPT-4o, relancé sur un texte identique, ne retrouve que 71 % des siens. Les deux modèles s'accordent presque toujours sur les personnes et les institutions, et diffèrent surtout dans la formulation des objets plus généraux. Claude relève davantage d'objets par Une (14,7 contre 11,6 en moyenne). L'effet sur l'indice est décrit à la section 8.3.

Depuis la même date, une Une dont le titre et le texte n'ont pas changé garde les mêmes objets d'un bloc de 4 heures au suivant, pendant sept jours, au lieu d'être analysée de nouveau à chaque bloc. Auparavant, le même texte relu par le modèle pouvait donner une liste un peu différente.

Deux règles évitent qu'un média compte comme un sujet d'actualité parce qu'il se nomme lui-même. Avant l'extraction, le texte est débarrassé des formules que chaque média colle à ses articles : signatures, lignes de crédit, promotions d'infolettres. Après l'extraction, un objet qui nomme le média qui publie l'article est écarté de l'indice : c'est la signature de la source. La règle vaut aussi pour les médias qui partagent leurs textes ou leur salle de nouvelles : CBC et Radio-Canada; TVA, Le Journal de Montréal et l'agence QMI; les journaux de Postmedia (Vancouver Sun, National Post, Montreal Gazette); Fox News et ses chaînes sœurs. Du 1er au 28 novembre 2026, 260 des 332 cas où un objet portait le nom d'un des médias suivis étaient de telles signatures (78 %).

Un média nommé dans l'article d'un *autre* média reste un objet comme les autres, mesuré et classé : s'il est cité partout, c'est qu'il a pesé sur l'actualité du jour. Cette mesure ne distingue pas le média qui fait la nouvelle de celui que l'on cite comme source, et un média qui parle de lui-même n'est pas compté. Ces deux règles s'appliquent aux objets calculés depuis le 1er décembre 2026; les éditions antérieures gardent les signatures.

Le regroupement des Unes en **événements** (les articles de plusieurs médias qui traitent de la même nouvelle) est confié à **Claude Sonnet 5** (Anthropic). Depuis le 1er décembre 2026, quand ce modèle ne répond pas à une demande de la série calculée en direct (panne, limite d'utilisation ou refus de ses filtres de sécurité devant un sujet sensible), cette demande, et elle seule, est confiée à **GPT-4o** (OpenAI). Les deux modèles ne regroupent pas les Unes tout à fait de la même façon : une édition regroupée par le modèle de relève se compare donc moins bien aux autres, et elle n'est signalée que dans nos journaux internes. L'année de référence et son prolongement ont été calculés avec Claude Sonnet 5 seul, sans relève. Sur le site, les événements du 16 octobre 2025 au 15 novembre 2026 viennent d'une série recalculée d'un seul tenant, avec ce modèle et les règles décrites ici, sauf la règle de continuation en vigueur depuis le [DATE À FIXER AU DÉPLOIEMENT] (voir § 5.5) : l'**année de référence** publiée avec l'article scientifique de Radar+ (jusqu'au 15 octobre 2026), prolongée d'un mois par le même calcul. À partir du 16 novembre 2026, ce sont ceux de la série calculée en direct.

Une seconde chaîne, **entièrement locale**, analyse les mêmes Unes en parallèle : **GLiNER**, un modèle ouvert de reconnaissance d'entités, puis **Gemma 3** (Google DeepMind), exécuté sur nos serveurs, pour la normalisation bilingue. Elle sert aujourd'hui à l'analyse de la tonalité. L'objectif de l'équipe est de lui confier aussi l'extraction des objets, pour la souveraineté des données, l'indépendance commerciale et la reproductibilité; ce n'est pas encore le cas, faute d'une validation terminée.

### 3.3 Validation humaine

L'extraction des objets est comparée à une **annotation humaine de référence** (environ 300 articles annotés par l'équipe). Ce banc sert à choisir les modèles et à mesurer leur écart au jugement humain; ses résultats et ses limites sont détaillés dans l'article scientifique associé à Radar+, en préparation.

---

## 4. Mesure de la saillance : la Une, puis trois facettes

La saillance d'un objet se mesure en deux temps : Radar+ ne regarde que la **Une** de chaque média, puis trois facettes décrivent la place que l'objet y occupe — sa **diffusion** entre les médias, son **volume** d'articles et sa **durée** en Une.

### 4.1 Proéminence : la Une seulement

Pour chaque média et chaque capture, Radar+ ne retient que la Une : l'élément éditorial le plus haut et le plus visible de la page, quel que soit l'ordre du code HTML. La proéminence est donc incluse par construction — tout objet mesuré était au sommet de la page — mais elle n'est pas graduée : un objet en deuxième position ou en bas de page n'est pas compté. Cette définition correspond au postulat de **saillance verticale** (§1.2) dans sa forme la plus stricte. Les cas particuliers sont tranchés par des règles écrites et vérifiés sur les pages archivées : un bloc thématique placé en tête (par exemple « Campagne électorale ») a pour Une sa carte de tête; un direct en tête (fil électoral, match) a pour Une son billet le plus récent au moment de la capture.

### 4.2 Diffusion et volume

La **diffusion** compte combien de médias d'une même région portent l'objet en Une pendant le même bloc de 4 heures; le **volume**, combien d'articles distincts le mentionnent, au plus trois par média, pour qu'un média qui multiplie les textes sur un sujet ne pèse pas davantage. Leur calcul exact est donné au §5.2.

### 4.3 Durée

La **durée** capte la persistance de l'objet dans le temps. Comme les captures sont effectuées toutes les 10 minutes, on peut suivre précisément combien de temps un objet reste affiché sur la page d'accueil — quelques minutes, plusieurs heures, des journées entières — et reconstituer sa **trajectoire** complète. Concrètement, chaque Une se voit attribuer un nombre de minutes en Une dans le bloc, qui sert ensuite de matière première au calcul des indices (§5). Limite connue : un article qui quitte la Une puis y revient dans le même bloc est compté en continu, ce qui surestime d'environ 1 % le temps total en Une.

### 4.4 Pour les chercheurs : les indicateurs textuels complémentaires

> En parallèle de ces mesures, les travaux de recherche associés à Radar+ développent des **indicateurs textuels** plus fins, calculés à partir du contenu des manchettes et articles : **la durée de vie** (life span — combien de temps un sujet persiste dans la couverture), **le ton** (tone — orientation positive, neutre ou négative du traitement) et **l'intensité** (intensity — densité de couverture sur une période donnée). Ces indicateurs alimentent les analyses scientifiques approfondies (voir §10) et seront progressivement intégrés à l'interface publique. Ils ne remplacent pas ces mesures, mais les complètent : les unes mesurent ce que le média **affiche**, les autres ce que la couverture **dit**.

---

## 5. Calcul des indices

L'unité de base du calcul est le **bloc de 4 heures**. Depuis le 15 juillet 2026, la journée est découpée sur l'heure de Montréal en six blocs (23 h–3 h, 3 h–7 h, 7 h–11 h, 11 h–15 h, 15 h–19 h, 19 h–23 h); avant cette date, les blocs suivaient l'heure universelle (0 h–4 h, 4 h–8 h, etc.); pour chaque bloc, pour chaque pays, pour chaque objet identifié, un indice absolu est calculé. Ce bloc de 4 heures est suffisamment fin pour suivre l'actualité en quasi-temps réel, et suffisamment large pour absorber la variabilité éditoriale entre les médias.

### 5.1 Pondération par média

Tous les médias ne traitent pas leurs manchettes de la même manière. Certains laissent une nouvelle en Une plusieurs heures, d'autres font tourner leur page d'accueil rapidement. Pour rendre les comparaisons équitables, Radar+ calcule pour chaque média sa **durée moyenne en Une** (`mean_time`, en minutes) estimée une fois sur trois mois de captures (du 1er mai au 31 juillet 2026), puis fixée (elle n'est pas recalculée en continu). C'est la moyenne des minutes qu'un article passe en Une dans une édition de 4 heures : la même base que la durée comptée pour chaque article. Cette durée additionne les séjours de l'article en Une pendant l'édition; le temps passé hors de la Une entre deux séjours n'est pas compté.

Voici la table en service :

| Média | Durée moyenne en Une (min) |
|---|---:|
| TVA Nouvelles | 59,3 |
| La Presse | 62,1 |
| Journal de Montréal | 73,3 |
| CTV News | 84,7 |
| CBC | 92,6 |
| Radio-Canada | 94,1 |
| Fox News | 94,2 |
| Le Devoir | 103,5 |
| Toronto Star | 112,8 |
| Global News | 113,6 |
| National Post | 115,3 |
| Montreal Gazette | 117,1 |
| CNN | 143,0 |
| The Globe and Mail | 145,6 |
| Vancouver Sun | 157,8 |

La série en direct utilise cette table depuis le 1er décembre 2026. Avant cette date, elle utilisait une table qui moyennait des séjours complets, de 121 minutes pour La Presse à 505 pour le Vancouver Sun, alors que la durée comptée s'arrête à 4 heures : la facette Durée avantageait un peu les médias aux Unes courtes. Les éditions en direct calculées avant cette date ne sont pas recalculées.

L'année de référence (16 octobre 2025 au 15 octobre 2026) et son prolongement jusqu'au 15 novembre 2026 ont été calculés avec la même table, sauf pour deux médias : 88,3 minutes pour Fox News et 113,4 pour Global News. Ces deux valeurs comptaient une page permanente, qui n'est pas un article : la diffusion en direct de Fox News et la page d'une émission de Global News. Dans l'année de référence, la durée des articles de Fox News est donc surévaluée d'environ 6,7 %, et celle des articles de Global News de 0,2 %. L'objectif est de la recalculer avec la table corrigée; ce n'est pas encore fait.

À partir de cette base, deux pondérations sont calculées pour chaque manchette :

- la **pondération intra-média** : `pond_time = headline_minutes / mean_time_média`, qui ramène le temps en Une à la moyenne du média;
- la **pondération inter-médias** : `pond_time_norm = headline_minutes / mean_time_global`, qui ramène ce même temps à la moyenne globale tous médias confondus (**≈ 104,6 min** sur les 15 médias actifs).

C'est la pondération **intra-média** qui entre dans l'indice (facette Durée) : une heure en Une sur une page renouvelée en continu ne vaut pas une heure sur une page qui change deux fois par jour. La pondération inter-médias reste calculée et publiée dans les données, mais elle ne sert plus au score.

### 5.2 Indice de saillance (spécification v1)
Depuis octobre 2026, Radar+ affiche l'indice de saillance de **spécification v1**, en service sur la Vitrine démocratique depuis le 12 août 2026 : même formule, calculée par objet ici et par événement là-bas (raffineur `radar-salient-index`, 8 août 2026). Pour chaque objet, chaque bloc de 4 heures et chaque région (Québec, Canada, États-Unis), trois facettes sont mesurées et ramenées entre 0 et 1 :
- **Volume** : nombre d'articles distincts qui mentionnent l'objet, au plus 3 par média (un média qui multiplie les textes sur un même sujet ne compte pas davantage), avec saturation : `s_volume = 1 − exp(−articles / 3)`.
- **Visibilité** : part des médias suivis de la région, au-delà du premier, qui portent l'objet en Une : `s_visibilité = (n_médias − 1) / (panel − 1)`. Un objet porté par un seul média vaut 0.
- **Durée** : temps cumulé en Une, rapporté au rythme de chaque média (`pond_time`), avec saturation : `s_durée = 1 − exp(−Σ pond_time / 2)`.
L'indice est la **moyenne géométrique** des trois facettes, avec un plancher de 0,05 sur chacune :
> `indice = (s_volume × s_visibilité × s_durée)^(1/3)`
La moyenne géométrique n'est pas compensatoire : une facette presque nulle plombe le score, et aucune autre ne peut la racheter. Un sujet qu'un seul média garde toute la journée en Une reste donc bas ; un sujet que plusieurs médias portent en même temps monte. L'indice vaut entre 0 et 1 ; Radar+ l'affiche **sur 100, avec une décimale**. Les cumuls par jour ou par semaine sont des sommes de ces valeurs par bloc.
La série publiée avec cet indice commence le **14 juillet 2026**, première journée complète calculée avec lui, et elle reste affichée en entier depuis cette date ; l'historique antérieur sera recalculé avec la même formule. L'ancien indice (`n × Σ pond_time_norm`, fréquence × temps inter-médias) reste dans les données sous le nom `absolute_normalized_index` ; il récompensait un sujet long sur un seul média, ce que la spécification v1 corrige.

### 5.3 Indice de saillance relatif

L'**indice relatif** d'un objet, sur une fenêtre temporelle donnée, est exprimé en **pourcentage de la saillance totale** de cette fenêtre :

> `part_de_saillance = (indice_objet / Σ indice_tous_objets) × 100`

Toutes les valeurs relatives d'une fenêtre somment donc à 100 %. Cette normalisation permet de **comparer** :

- des périodes différentes (un mois calme c. un mois électoral);
- des médias différents (la saillance du climat à Radio-Canada c. à TVA Nouvelles);
- des univers médiatiques différents (Québec c. Canada hors Québec c. États-Unis).

Les classements d'objets (Hot 10, Hot 20, page Classement) écartent les lieux du Canada, au Québec comme dans le reste du Canada : ils situent la nouvelle sans en être l'objet. Sans cette règle, cinq des vingt premiers objets du Canada hors Québec, du 14 juillet au 15 octobre 2026, seraient des lieux (Ontario, Colombie-Britannique, Toronto, Alberta et Québec). La liste compte 36 noms, les mêmes que dans l'article scientifique de Radar+ : le pays (« canada »), ses provinces et territoires (« quebec », « ontario », « british columbia », « alberta », « saskatchewan », « manitoba », « new brunswick », « nova scotia », « prince edward island », « newfoundland and labrador », « newfoundland », « labrador », « yukon », « northwest territories », « nunavut ») et vingt villes (« montreal », « ottawa », « toronto », « vancouver », « calgary », « edmonton », « winnipeg », « quebec city », « laval », « halifax », « victoria », « regina », « saskatoon », « longueuil », « gatineau », « sherbrooke », « mississauga », « surrey », « hamilton », « brampton »). Les noms d'objets sont en anglais, et la comparaison ignore les majuscules et les accents. Aux États-Unis, la même règle écarte le pays et sa capitale : « united states », sa variante « usa » et « washington dc ». Cette règle s'applique depuis novembre 2026; avant, seuls les objets nommés au paragraphe suivant étaient écartés.

Cette règle ne touche que les classements. Ces objets restent mesurés : on les trouve par la recherche de la page Évolution, et chacun garde sa fiche, qui indique « Hors classement » à la place d'un rang. Sur la fiche des autres objets, les rangs se comptent sans eux, comme au Classement. Certains de ces objets nomment le territoire même que l'on mesure : « quebec », « montreal » et « canada » au Québec, « canada » et « ottawa » dans le reste du Canada, « united states », « usa » et « washington dc » aux États-Unis. Jusqu'à la fin de novembre 2026, ils étaient retirés de toutes les pages. Ils sont maintenant mesurés et consultables comme les autres lieux écartés, mais ils restent absents de la constellation, des alertes et du calcul des paliers. Aux États-Unis, le nom des deux médias suivis (« cnn », « fox news ») reste retiré de toutes les pages du site : les éditions calculées avant la règle du § 3.2 contiennent encore leurs signatures. L'objectif est d'en refaire des objets ordinaires une fois ces éditions recalculées ou sorties de la période affichée; ce n'est pas encore le cas.

Deux limites. Un lieu peut être lui-même la nouvelle (un référendum en Alberta, par exemple) : il n'apparaît alors au classement que par ses acteurs et ses événements. Et la règle ne vise que le territoire mesuré : au Québec et dans le reste du Canada, les lieux étrangers, « united states » en tête, restent classés.

### 5.4 Pourquoi deux indices

L'indice **absolu** garde la trace de l'intensité réelle d'un événement; l'indice **relatif** rend les comparaisons rigoureuses. Les deux sont nécessaires pour répondre à des questions différentes : *À quel point ce sujet a-t-il dominé?* vs *Comparativement à quoi?*

### 5.5 Lire les points d'un événement
Le total de points d'un événement est la somme des notes (de 0 à 100) qu'il obtient à chaque édition de 4 heures où il est en Une. Pour aider à lire ce total, Radar+ reprend les cinq tranches de l'article scientifique de Radar+. Les bornes (50, 100, 500 et 1 000 points) sont des chiffres ronds, choisis pour se lire : c'est une convention, pas un seuil mesuré. Ce qui est mesuré, c'est le contenu de chaque tranche. Le tableau donne, pour l'année de référence (du 16 octobre 2025 au 15 octobre 2026; 7 560 événements au Québec, 7 053 dans le reste du Canada), la part des événements de chaque tranche et son événement médian : le plus grand nombre de médias qui le placent en Une dans une même édition, le nombre de jours où il est en Une, et les heures pendant lesquelles au moins un média l'y place.


| Tranche | Québec : part | médias à la fois | jours | heures | Canada hors Québec : part | médias à la fois | jours | heures |
|---|---|---|---|---|---|---|---|---|
| Moins de 50 points | 68,2 % | 1 | 1 | 1,5 | 66,5 % | 1 | 1 | 1,8 |
| 50 à 99 points | 19 % | 1 | 2 | 5,7 | 18,6 % | 1 | 2 | 7,5 |
| 100 à 499 points | 11,8 % | 3 | 2 | 12 | 13,6 % | 2 | 2 | 16 |
| 500 à 999 points | 0,8 % | 4 | 5 | 41 | 1,1 % | 5 | 5 | 51 |
| 1 000 points et plus | 0,3 % | 6 | 8,5 | 83 | 0,3 % | 6 | 8 | 100 |

Un événement de 1 000 points et plus est dit « majeur » : il y en a eu 20 au Québec et 19 dans le reste du Canada pendant l'année de référence. La tranche s'affiche sur la fiche de chaque événement et au survol de son total dans le Classement.

**Ce qui fait durer un événement.** D'une édition à l'autre, un événement continue seulement si les nouveaux articles portent sur le même fait ou sur sa suite directe : nouveaux détails, réactions, conséquences immédiates, enquête. Un nouveau fait de la même affaire (une autre annonce, un autre vote, une autre frappe) est un nouvel événement. Pour en juger, le modèle compare au plus ancien titre connu de l'événement dans les 14 derniers jours, et pas seulement au plus récent. Un événement absent des Unes depuis plus de 72 heures n'est pas repris : si le fait revient en Une, il compte comme un nouvel événement. À l'intérieur d'une même édition, le regroupement reste plus large : il réunit les articles d'un même dossier d'actualité. Un article qui touche à deux faits distincts ne suffit pas à les réunir.

Cette règle vaut pour les éditions calculées depuis le [DATE À FIXER AU DÉPLOIEMENT]. Avant, la définition large du dossier servait aussi d'une édition à l'autre, et un même événement pouvait passer d'un fait à un autre. Le modèle pouvait en principe reprendre un événement vu dans les 7 derniers jours, mais seulement parmi les 100 plus récents : du 18 au 28 novembre 2026, cela revenait à environ deux jours. Les éditions déjà publiées, l'année de référence et son prolongement gardent l'ancienne règle. Une longue affaire peut donc compter aujourd'hui pour plusieurs événements là où elle en formait un seul, chacun avec moins de points : les durées et les totaux de points se comparent avec prudence de part et d'autre de cette date, y compris avec le tableau ci-dessus. L'effet sur les totaux n'est pas mesuré. Avant la mise en service, la règle a été essayée sur 78 éditions de novembre 2026 avec une version simplifiée du calcul, sans codage humain : la part des événements qui en continuent un autre a peu changé (de 62 à 61 % sur la première période, de 64 à 65 % sur la seconde).

Deux précisions. La tranche décrit la taille d'un événement sur toute sa durée; elle ne dit rien de sa force à un moment donné, que donnent les niveaux de saillance (§ 10 et 11). Et elle ne vaut que pour les événements du Québec et du Canada hors Québec : les objets n'ont pas de tranches.


---

## 6. Fenêtres temporelles

Radar+ permet d'analyser les indices selon plusieurs **fenêtres temporelles**, qui correspondent à des questions différentes :

| Fenêtre | Construction | Question typique |
|---|---|---|
| **4 heures** | Bloc de base (unité de calcul) | Que se passe-t-il en ce moment? Quels objets émergent? |
| **1 jour** | 6 blocs de 4 h | Quelles sont les priorités de la journée? |
| **1 semaine** | 42 blocs de 4 h (6 × 7) | Quelle est la tendance hebdomadaire? Quel est le « gagnant de la semaine »? |
| **1 mois** | ~180 blocs | Quels sujets ont dominé le mois écoulé? |
| **1 année** | ~2 190 blocs | Quelles sont les grandes lignes annuelles de la couverture? |

La fenêtre **hebdomadaire** est calculée à partir d'un point de coupure configurable (par défaut **vendredi 16:00 UTC**), choisi pour minimiser les artefacts de fin de semaine. Le choix de fenêtre influence considérablement les interprétations : un sujet peut être premier sur 4 h sans figurer dans le top 20 hebdomadaire. Les **points** d'une période additionnent les notes d'édition (sur 100) de tous les événements de chaque édition, pas seulement des trois premiers : un événement compte dès qu'il occupe la Une d'au moins un média de la région.

---

## 7. Validation et fiabilité

### 7.1 Taux de fiabilité

L'infrastructure actuelle (en production depuis 2024) atteint un taux de fiabilité **supérieur à 95 %** sur les 15 médias actifs. Ce taux est mesuré à partir :

- de la **complétude des captures** (pourcentage de tranches de 10 minutes effectivement archivées);
- de la **qualité d'extraction** des objets médiatiques (taux d'accord avec le benchmark humain);
- de la **stabilité de la normalisation** bilingue (cohérence des regroupements d'entités à travers les langues).

### 7.2 Seuils de complétude temporelle

Les analyses hebdomadaires (Hot 20 notamment) reposent sur une attente théorique de **42 blocs de 4 heures par semaine** (6 par jour × 7 jours). Un seuil minimal configurable — par défaut **39 blocs sur 42** (≈ 93 %) — sert à valider la complétude des données avant publication. Lorsqu'une semaine présente moins de blocs que ce seuil, le système enregistre l'incomplétude dans les journaux et continue le traitement avec les données disponibles, plutôt que de bloquer la publication. Cette tolérance permet de préserver la continuité de la couverture face aux interruptions techniques mineures, tout en signalant explicitement la dégradation de qualité.

### 7.3 Maturation technique et continuité historique

Quatre refontes successives de l'infrastructure technique ont eu lieu entre 2019 et 2024, chacune visant à améliorer la robustesse, la couverture et la précision. Les données antérieures à 2024 (versions plus anciennes) sont conservées et exploitées avec les précautions méthodologiques correspondantes; le **format normalisé issu de la refonte 2024 sert de référence** pour les analyses publiques actuelles.

La série officielle est continue depuis le **17 avril 2023** pour les médias québécois et canadiens, et depuis le **1er septembre 2024** pour les médias américains. La collecte s'était interrompue de novembre 2022 à avril 2023, et trois trous sont connus depuis : du 6 au 27 juin 2023 (tous les médias), le *Toronto Star* du 19 juillet à octobre 2023 et le *Globe and Mail* du 20 septembre au 23 octobre 2023. Les données antérieures au 17 avril 2023 sont des segments historiques, conservés mais hors de la série officielle.

### 7.4 Benchmark humain

Pour chaque mise à jour majeure des modèles, un échantillon de captures fait l'objet d'une **annotation manuelle** par plusieurs membres de l'équipe. Le **taux d'accord inter-annotateur** sert à évaluer la solidité du benchmark, et les divergences sont arbitrées avant intégration dans les seuils des modèles.

### 7.5 Complétude de la collecte, mois par mois

Radar+ capte la Une de chaque média toutes les 10 minutes, soit **144 captures par jour**. Il en manque parfois : une panne de 30 minutes en fait perdre trois. Depuis le 14 décembre 2026, une règle écrite dit quand ce manque compte :

- un **jour compte** s'il a au moins la moitié de ses captures, soit 72;
- un mois est **utilisable** si au moins 90 % de ses jours comptent, **fragile** entre 50 et 90 %, **en trou** sous 50 %.

Les jours sont comptés en temps universel (UTC). La page [Sonar](sonar.html) applique cette règle aux 15 médias, mois par mois, depuis le premier jour de collecte de chacun, sans le mois en cours; le score d'un média est la part de ses mois utilisables. Un contour jaune y marque les mois où Sonar déclare au moins cinq jours de captures manquantes qui peuvent encore être rejouées depuis les pages d'accueil archivées.

Ces seuils sont des chiffres ronds. Avec la moitié des captures d'une journée, la part de temps qu'un objet occupe à la Une reste estimable, à condition que les captures manquantes ne soient pas concentrées sur quelques heures; la règle ne vérifie pas cette condition. Un mois utilisable laisse de côté au plus trois jours. La règle a été retenue après comparaison de quatre règles sur les six médias québécois, d'avril 2023 à octobre 2026 (258 mois-médias), où elle donne 88 % de mois utilisables. Une règle plus stricte, à 130 captures par jour, n'en laissait que 59 % : un média perd quelques captures même sans panne (de 5 à 8 % pour TVA Nouvelles, selon Sonar). Une règle fondée sur le total des captures du mois pénalisait la *Montreal Gazette*, qui n'a eu que 62 à 71 % de ses captures chaque mois de janvier à septembre 2025, une perte répartie sur tous les jours qui ne fausse pas la part de temps d'un objet à la Une. Les seuils seront revus si un cas réel les met en défaut.

Cette règle juge la **quantité** des captures, pas leur justesse. Une Une mal captée, par exemple après un changement de mise en page d'un média, reste une erreur même quand aucune capture ne manque : elle se juge par l'audit de concordance présenté sur Sonar. Le texte des articles se juge à part, seulement pour les mesures qui le lisent.

---

## 8. Limites méthodologiques

Aucune mesure n'est neutre. Radar+ revendique sa rigueur en exposant aussi ses limites.

### 8.1 La page d'accueil n'est pas la couverture totale

Radar+ mesure ce qu'un média **met en vitrine**, pas l'ensemble de ce qu'il publie. Un sujet peut faire l'objet de plusieurs articles relégués dans des sections internes sans jamais apparaître sur la page d'accueil. Pour cette raison, Radar+ doit être interprété comme une mesure des **priorités éditoriales mises en avant**, et non comme un recensement exhaustif de la production journalistique.

### 8.2 Biais de sélection des médias

Le corpus suivi est circonscrit (15 médias, en majorité écrits et anglophones/francophones). Les médias diffusés majoritairement à la radio ou à la télévision (sans page d'accueil journalistique active) ne sont pas couverts; les médias hyperlocaux et les nouveaux espaces (réseaux sociaux, infolettres) non plus.

### 8.3 Imperfection des modèles d'IA

La reconnaissance et la normalisation des entités, bien que validées par benchmark humain, restent perfectibles. Les **homonymes**, les **entités émergentes** et les **objets ambigus** (par exemple, un nom propre commun à plusieurs personnalités) peuvent induire des erreurs résiduelles. L'équipe documente publiquement ces cas et révise les modèles périodiquement.

Le modèle qui extrait les objets a changé le 1er décembre 2026 (section 3.2) : la série des objets n'est donc pas produite par un seul instrument. Recalculé sur les deux mêmes jours (24 et 25 novembre 2026) avec les objets de chaque modèle, l'indice classe les objets communs presque dans le même ordre : la corrélation de rang va de 0,89 à 0,93 selon la région, contre 0,94 à 0,97 entre deux passages de GPT-4o. Les scores de tête sont toutefois un peu plus élevés avec Claude : environ 3 points sur 100 de plus, au Québec et au Canada, pour la moyenne des dix premiers objets d'un bloc. Les niveaux d'alerte, calés sur la série antérieure, sont donc légèrement plus faciles à atteindre depuis cette date. L'objectif de l'équipe est de les recaler au prochain recalcul de la série; ce n'est pas encore fait. Cette comparaison ne porte que sur deux jours.

### 8.4 Comparabilité interlinguistique

Comparer la saillance d'un objet en français et en anglais suppose une normalisation parfaite des variantes — un objectif activement poursuivi mais jamais pleinement atteint. Les comparaisons interlinguistiques doivent être interprétées avec cette précaution.

### 8.5 Effet de plateforme

Chaque média structure différemment sa page d'accueil. La normalisation des positions et des tailles à travers des architectures éditoriales hétérogènes implique des choix de conception qui sont documentés mais qui restent des **conventions méthodologiques**, non des vérités absolues.

---

## 9. Reproductibilité et accès aux données

### 9.1 Code ouvert

Le code de Radar+ — pipelines de capture, raffineurs (refiners) AWS Lambda, modèles d'extraction, calculs d'indices, visualisations — est versionné et conservé sur le **GitHub de la CLESSN** ([github.com/clessn](https://github.com/clessn)) et sur **Ellipse Sciences** ([github.com/ellipse-science](https://github.com/ellipse-science)), la plateforme technique mutualisée qui accueille les outils de la Vitrine démocratique. Le package R **`tube`** ([github.com/ellipse-science/tube](https://github.com/ellipse-science/tube)) est utilisé pour interagir avec les datalakes et datamarts. La communauté scientifique est invitée à inspecter, signaler des problèmes et proposer des améliorations.

### 9.2 Accès aux données

Les chercheuses et chercheurs intéressés à exploiter le corpus à des fins d'analyse peuvent en faire la demande via le **formulaire d'accès aux données** disponible sur radarplus.org. Les modalités d'accès sont conçues pour respecter à la fois l'ouverture scientifique et les obligations contractuelles avec les médias source. Les données sont disponibles à plusieurs niveaux de traitement : captures brutes (pages d'accueil archivées), tables intermédiaires (objets extraits, indices par bloc de 4 h), et tables agrégées (Hot 20, classements hebdomadaires/mensuels/annuels).

### 9.3 Pour citer Radar+

Une référence stable est fournie pour citer l'outil dans une publication scientifique. La forme recommandée est :

> CLESSN (2026). *Radar+ : Outil de mesure de la saillance médiatique*. Université Laval. [https://radarplus.org](https://radarplus.org)

Une publication méthodologique détaillée [^11] est en préparation et viendra compléter la documentation officielle.

---

## 10. Sources

[^1]: Krosnick, J. A., Boninger, D. S., Chuang, Y. C., Berent, M. K., & Carnot, C. G. (1993). Attitude strength: One construct or many related constructs? *Journal of Personality and Social Psychology*, 65(6), 1132–1151. [https://doi.org/10.1037/0022-3514.65.6.1132](https://doi.org/10.1037/0022-3514.65.6.1132)

[^2]: Miller, J. M., & Peterson, D. A. M. (2004). Theoretical and empirical implications of attitude strength. *The Journal of Politics*, 66(3), 847–867. [https://doi.org/10.1111/j.1468-2508.2004.00282.x](https://doi.org/10.1111/j.1468-2508.2004.00282.x)

[^3]: Lewis-Beck, M. S., Jacoby, W. G., Norpoth, H., & Weisberg, H. F. (2008). *The American voter revisited*. University of Michigan Press. [https://www.press.umich.edu/206390/american_voter_revisited](https://www.press.umich.edu/206390/american_voter_revisited)

[^4]: Zaller, J. R. (1992). *The nature and origins of mass opinion*. Cambridge University Press. [https://doi.org/10.1017/CBO9780511818691](https://doi.org/10.1017/CBO9780511818691)

[^5]: Van de Wardt, M. (2014). Putting the damper on: Do parties de-emphasize issues in response to internal divisions among their supporters? *Party Politics*, 20(3), 330–340. [https://doi.org/10.1177/1354068811436045](https://doi.org/10.1177/1354068811436045)

[^6]: McCombs, M. E., & Shaw, D. L. (1972). The agenda-setting function of mass media. *Public Opinion Quarterly*, 36(2), 176–187. [https://doi.org/10.1086/267990](https://doi.org/10.1086/267990)

[^7]: Soroka, S. N. (2002). *Agenda-setting dynamics in Canada*. UBC Press. [https://www.ubcpress.ca/agenda-setting-dynamics-in-canada](https://www.ubcpress.ca/agenda-setting-dynamics-in-canada)

[^8]: Iyengar, S., & Kinder, D. R. (2010). *News that matters: Television and American opinion* (Updated ed.). University of Chicago Press. [https://doi.org/10.7208/chicago/9780226388182.001.0001](https://doi.org/10.7208/chicago/9780226388182.001.0001)

[^9]: Mancini, P. (2013). Media fragmentation, party system, and democracy. *The International Journal of Press/Politics*, 18(1), 43–60. [https://doi.org/10.1177/1940161212458200](https://doi.org/10.1177/1940161212458200)

[^10]: Chadwick, A. (2017). *The hybrid media system: Politics and power* (2nd ed.). Oxford University Press. [https://doi.org/10.1093/oso/9780190696726.001.0001](https://doi.org/10.1093/oso/9780190696726.001.0001)

[^11]: CLESSN (en préparation). Publication méthodologique sur Radar+ : indices de saillance et applications dans le contexte canadien. *À paraître*.

[^12]: CLESSN (2021). *Les médias de Radar+ : Document méthodologique de sélection des sources pour l'analyse de contenu médiatique*. Université Laval.

[^13]: Miller, J. M., & Krosnick, J. A. (2000). News media impact on the ingredients of presidential evaluations: Politically knowledgeable citizens are guided by a trusted source. *American Journal of Political Science*, 44(2), 301–315. [https://doi.org/10.2307/2669312](https://doi.org/10.2307/2669312)

[^14]: Hamborg, F., Donnay, K., & Gipp, B. (2019). Automated identification of media bias in news articles: An interdisciplinary literature review. *International Journal on Digital Libraries*, 20(4), 391–415. [https://doi.org/10.1007/s00799-018-0261-y](https://doi.org/10.1007/s00799-018-0261-y)

[^15]: Domke, D., Shah, D. V., & Wackman, D. B. (1998). Media priming effects: Accessibility, association, and activation. *International Journal of Public Opinion Research*, 10(1), 51–74. [https://doi.org/10.1093/ijpor/10.1.51](https://doi.org/10.1093/ijpor/10.1.51)

[^16]: Curran, J. (2012). *Media and power*. Routledge. [https://doi.org/10.4324/9780203077672](https://doi.org/10.4324/9780203077672)

[^17]: Schoenbach, K., De Waal, E., & Lauf, E. (2005). Online and print newspapers: Their impact on the extent of the perceived public agenda. *European Journal of Communication*, 20(2), 245–258. [https://doi.org/10.1177/0267323105052300](https://doi.org/10.1177/0267323105052300)

