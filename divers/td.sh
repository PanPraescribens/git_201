# td.sh — le moteur de l'environnement TD Git 201
#
# Ce fichier définit la commande `td`. Il n'est pas exécuté directement :
# il est *sourcé* par votre ~/.bashrc (voir td-env.sh), pour que `td` puisse
# changer de répertoire — impossible pour un simple script.
#
# Compatible Git Bash (Windows) et Linux/WSL.

# Racine du workspace exercices. Chaque TD vit ICI, jamais dans le clone du
# cours : on évite ainsi les repos-dans-le-repo.
TD_HOME="${TD_HOME:-$HOME/td-git201}"
# Racine du clone du cours, résolue par l'installateur. Sert uniquement aux
# gardes-fous : les exercices sont dans le workspace SŒUR, jamais dans ce clone.
TD_COURSE_ROOT="${TD_COURSE_ROOT:-}"

# Où l'installateur a posé les outils (listes de tâches, prompt, etc.)
TD_SHARE="${TD_SHARE:-$HOME/.local/share/td-git201}"

# Échap ANSI, pour les prompts bien visibles
TD_E=$'\033'
# Triangle du menu flèches — FE0E force la présentation TEXTE (jamais emoji)
TD_TRI=$'\u25B6\uFE0E'
# « Entrée » et « fin de ligne » tels que posés par read -n en mode brut
TD_CR=$'\r'
TD_LF=$'\n'

# Version installée : écrite par td-env.sh uniquement après succès complet.
_td_installed_version() {
  local v=""
  if [ -f "$TD_SHARE/.version" ]; then IFS= read -r v < "$TD_SHARE/.version" || true; fi
  printf '%s' "$v"
}

# Dernier commit qui touche le RUNTIME. Les changements de cours/diapositives
# ne changent pas cette révision et ne déclenchent donc aucune réinstallation.
_td_runtime_version() {
  local ref="${1:-HEAD}"
  git -C "$TD_COURSE_ROOT" log -1 --format=%H "$ref" -- \
    divers/td.sh divers/td-env.sh divers/git-config-clean.sh \
    divers/git-prompt.sh divers/git-completion.bash divers/taches 2>/dev/null
}

# Ne jamais étiqueter des fichiers modifiés avec le commit propre de HEAD.
_td_runtime_is_clean() {
  local paths=(divers/td.sh divers/td-env.sh divers/git-config-clean.sh
               divers/git-prompt.sh divers/git-completion.bash divers/taches)
  git -C "$TD_COURSE_ROOT" diff --quiet -- "${paths[@]}" &&
    git -C "$TD_COURSE_ROOT" diff --cached --quiet -- "${paths[@]}" &&
    [ -z "$(git -C "$TD_COURSE_ROOT" ls-files --others --exclude-standard -- "${paths[@]}")" ]
}

# Cache : ligne 1 = epoch du dernier fetch, ligne 2 = révision runtime distante.
# Écriture atomique pour qu'un autre shell ne lise jamais une ligne tronquée.
_td_update_cache_write() {
  local remote="$1" tmp="$TD_SHARE/.update-check.tmp.$$"
  mkdir -p "$TD_SHARE"
  {
    date +%s
    printf '%s\n' "$remote"
  } > "$tmp" && mv -f "$tmp" "$TD_SHARE/.update-check"
}

# Fetch explicite ou appelé par la sonde de démarrage. Aucun pull ici : si le
# runtime n'a pas changé, les fichiers du cours restent eux aussi inchangés.
_td_refresh_update_cache() {
  local remote previous=""
  # Même un échec compte comme une tentative : sinon chaque nouveau terminal
  # refait immédiatement un fetch qui échoue (VPN absent, machine hors ligne…).
  if [ -f "$TD_SHARE/.update-check" ]; then
    previous=$(sed -n '2p' "$TD_SHARE/.update-check")
  fi
  _td_update_cache_write "${previous:-UNKNOWN}"
  [ -n "$TD_COURSE_ROOT" ] && [ -d "$TD_COURSE_ROOT/.git" ] || return 1
  git -C "$TD_COURSE_ROOT" rev-parse --abbrev-ref '@{upstream}' >/dev/null 2>&1 || return 1
  GIT_TERMINAL_PROMPT=0 git -C "$TD_COURSE_ROOT" fetch --quiet || return 1
  remote=$(_td_runtime_version '@{upstream}')
  [ -n "$remote" ] || return 1
  _td_update_cache_write "$remote"
}

_td_version() {
  local installed available checked
  installed=$(_td_installed_version)
  if [ -n "$installed" ]; then
    printf 'Version runtime installée : %s\n' "${installed:0:12}"
  else
    printf 'Version runtime installée : inconnue (lancez td update)\n'
  fi
  printf 'Clone du cours : %s\n' "${TD_COURSE_ROOT:-inconnu}"
  printf 'Workspace : %s\n' "$TD_HOME"
  if [ -f "$TD_SHARE/.update-check" ]; then
    checked=$(sed -n '1p' "$TD_SHARE/.update-check")
    available=$(sed -n '2p' "$TD_SHARE/.update-check")
    if [ "${#available}" -eq 40 ] && [[ ! "$available" =~ [^0-9a-f] ]]; then
      if [ "$available" != "$installed" ]; then
        printf 'Mise à jour disponible : %s (vérifiée le %s)\n' \
          "${available:0:12}" "$(date -d "@$checked" '+%Y-%m-%d %H:%M' 2>/dev/null || printf '%s' "$checked")"
        printf 'Lancez : td update\n'
      else
        printf 'Le runtime est à jour (vérifié le %s).\n' \
          "$(date -d "@$checked" '+%Y-%m-%d %H:%M' 2>/dev/null || printf '%s' "$checked")"
      fi
    fi
  fi
}

td_update() {
  local installed remote
  if ! _td_runtime_is_clean; then
    echo "Mise à jour refusée : le runtime du clone contient des modifications non commitées." >&2
    return 1
  fi
  if ! _td_refresh_update_cache; then
    echo "Impossible de vérifier les mises à jour (clone, upstream ou réseau)." >&2
    return 1
  fi
  installed=$(_td_installed_version)
  remote=$(sed -n '2p' "$TD_SHARE/.update-check")
  if [ -n "$installed" ] && [ "$installed" = "$remote" ]; then
    printf 'TD runtime %s est déjà à jour. Aucune réinstallation.\n' "${installed:0:12}"
    return 0
  fi
  printf 'Mise à jour du runtime : %s -> %s\n' \
    "${installed:-inconnue}" "${remote:0:12}"
  if ! git -C "$TD_COURSE_ROOT" pull --ff-only; then
    echo "Mise à jour abandonnée : le pull doit pouvoir avancer sans fusion." >&2
    return 1
  fi
  if ! bash "$TD_COURSE_ROOT/divers/td-env.sh"; then
    echo "Mise à jour abandonnée : l'installateur a échoué." >&2
    return 1
  fi
  # Les fichiers sont neufs, mais ce shell contient encore les anciennes
  # fonctions. Recharger NOTRE environnement rend la nouvelle version immédiate.
  . "$TD_SHARE/env.sh"
  printf '✓ TD mis à jour ; le shell courant est à jour aussi.\n'
}

# Sonde de démarrage : lecture du cache à chaque shell interactif, fetch en
# tâche de fond au maximum une fois/24 h. Le prompt n'attend jamais le réseau.
_td_startup_update_check() {
  case $- in *i*) ;; *) return 0 ;; esac
  [ "${TD_DISABLE_UPDATE_CHECK:-0}" = "1" ] && return 0
  local installed available checked now
  installed=$(_td_installed_version)
  if [ -f "$TD_SHARE/.update-check" ]; then
    checked=$(sed -n '1p' "$TD_SHARE/.update-check")
    available=$(sed -n '2p' "$TD_SHARE/.update-check")
    if [ "${#available}" -eq 40 ] && [[ ! "$available" =~ [^0-9a-f] ]] \
       && [ "$available" != "$installed" ]; then
      printf 'TD Git 201 : mise à jour %s disponible — lancez td update\n' "${available:0:12}"
    fi
  fi
  now=$(date +%s)
  case "${checked:-}" in ''|*[!0-9]*) checked=0 ;; esac
  [ $((now - checked)) -lt 86400 ] && return 0
  (
    local lock="$TD_SHARE/.update-check.lock"
    if ! mkdir "$lock" 2>/dev/null; then exit 0; fi
    trap 'rmdir "$lock" 2>/dev/null || true' EXIT
    _td_refresh_update_cache
  ) </dev/null >/dev/null 2>&1 &
}

_td_usage() {
  cat << 'USAGE'
td                 — LE menu : tout est dedans (exercices par séance,
                     liste de tâches, aide…). ↑/↓ bougent, Entrée valide,
                     lettres a..z = choix direct, F1 = aide, Échap = sortie
td go <numéro>     — va dans l'exercice n°X de la whitelist (accès direct)
td todo [numéro]   — « que dois-je faire ? » (numéro = un autre exercice)
td check           — où suis-je ? (dépôt git ? branche ? modifs en cours ?)
td version         — version installée et dernière mise à jour connue
td version --check — vérifie en ligne si une nouvelle version existe
td update          — met à jour le runtime TD si nécessaire, puis le recharge
td help            — cette aide

Les exercices vivent dans $TD_HOME (à côté du clone du cours,
défini à l'installation), JAMAIS dans le clone du cours : jamais de repo dans le repo.
USAGE
}

# Liste des répertoires d'exercices existants
_td_list() {
  [ -d "$TD_HOME" ] || return 0
  for d in "$TD_HOME"/*/; do
    [ -d "$d" ] && basename "$d"
  done
}

# Nom lisible pour le menu : 01_01 → « Cours 1 - Exercice 1 »
# (les anciens noms td01ex01 s'affichent tels quels)
_td_pretty() {
  local b="$1" c e
  case "$b" in
    [0-9][0-9]_[0-9][0-9])
      c="${b%%_*}"; e="${b#*_}"
      echo "Cours $((10#$c)) - Exercice $((10#$e))"
      ;;
    *) echo "$b" ;;
  esac
}

# Exercice courant : la racine courante est UN dossier d'exercice du workspace ?
_td_current() {
  local rel
  case "$PWD" in
    "$TD_HOME"/*) ;;
    *) return 1 ;;
  esac
  rel="${PWD#"$TD_HOME"/}"
  case "$rel" in */*) return 1 ;; esac
  _td_is_exercise "$rel" || return 1
  printf '%s' "$rel"
}

# Items de menu groupés par séance : « --- Séance N --- » est émis avant le
# premier exercice de chaque groupe ; les noms hors convention vont sous
# « --- Autre --- ». Lit les noms d'exercices en arguments, écrit les items
# (une ligne chacun) sur stdout ; les lignes commençant par « - » seront
# NON sélectionnables pour td_menu_fleches.
_td_sections() {
  local ex p prev=""
  for ex in "$@"; do
    case "$ex" in
      [0-9][0-9]_*) p="${ex%%_*}" ;;
      *)            p="" ;;
    esac
    if [ "$p" != "$prev" ]; then
      case "$p" in
        [0-9][0-9]) printf -- '--- Séance %d ---\n' "$(( 10#$p ))" ;;
        *)          printf -- '--- Autre ---\n' ;;
      esac
      prev="$p"
    fi
    _td_pretty "$ex"
  done
}

# Où suis-je ? Dépôt, branche, modifs en attente, et garde-fous :
# - anti repo-dans-repo (clone du cours)
# - anti exercice-imbriqué (piège du mkdir en double)
td_check() {
  local top branch n rel depth err repo
  # Étes-vous au bon endroit ? Racine d'un exercice connu = confirmation positive
  case "$PWD" in
    "$TD_HOME"/*)
      rel="${PWD#"$TD_HOME"/}"
      depth=$(printf '%s' "$rel" | awk -F/ '{print NF}')
      if [ "$depth" -eq 1 ] && _td_is_exercise "$rel"; then
        echo "✓ Vous êtes dans le dossier de l'exercice : $(_td_pretty "$rel")"
        echo "  td todo       — la liste de tâches de cet exercice"
        echo "  (git init si ce n'est pas déjà fait, puis suivez le todo !)"
      elif [ "$depth" -ge 2 ] && _td_is_exercise "${rel##*/}"; then
        echo "⚠️  Exercice imbriqué détecté : $PWD"
        echo "   (piège classique : mkdir dans le dossier de l'exercice)."
        echo "   Remontez d'un niveau : cd .."
      fi
      ;;
  esac
  if top=$(git rev-parse --show-toplevel 2>/dev/null); then
    echo "Dépôt git       : $top"
    branch=$(git branch --show-current 2>/dev/null)
    if [ -n "$branch" ]; then
      echo "Branche         : $branch"
    else
      echo "Branche         : (HEAD détaché !)"
    fi
    n=$(git status --porcelain 2>/dev/null | wc -l)
    echo "Modifs en cours : $n fichier(s)"
    if [ -n "$TD_COURSE_ROOT" ]; then
      case "$top" in
        "$TD_COURSE_ROOT"|"$TD_COURSE_ROOT"/*)
          echo "⚠️  ATTENTION : vous êtes dans le clone du COURS, pas dans un exercice !"
          echo "   Un git init ici créerait un repo dans le repo. Faites : td go <exercice>"
          ;;
      esac
    fi
  else
    # Ne jamais contourner automatiquement cette protection. Si l'étudiant
    # connaît l'origine du dépôt, Git propose une exception pour CE dépôt.
    err=$(git rev-parse --show-toplevel 2>&1 >/dev/null || true)
    if printf '%s' "$err" | grep -Eiq 'dubious ownership|douteu'; then
      repo=$(printf '%s' "$err" | sed -n "s/.*'\(.*\)'.*/\1/p" | head -1)
      echo "⚠️  Git refuse ce dépôt : « dubious ownership » (propriétaire différent du vôtre)."
      echo "   Vérifiez d'abord qui a créé ce dépôt et pourquoi son propriétaire diffère."
      if [ -n "$repo" ]; then
        echo "   Si son origine est connue et fiable, ajoutez uniquement CE dépôt :"
        echo "     git config --global --add safe.directory \"$repo\""
      fi
      echo "   N'utilisez jamais safe.directory='*' : cela désactive la protection partout."
    else
      echo "Pas dans un dépôt git. (Répertoire courant : $PWD)"
      echo "Pour commencer un exercice : td go 1"
    fi
  fi
}

# Affiche un .md minimaliste dans le terminal :
# `code` en jaune gras (pour que personne ne tape les backticks !), titres en cyan.
# Les couleurs seulement si sortie = terminal (sinon on affiche brut).
# La ligne de métadonnées « <!-- source: ... » (exercise à copier) est masquée.
_md_ansi() {
  if [ -t 1 ]; then
    local E=$'\033'
    sed -e '/^<!-- source:/d' \
        -e "s/^#\(.*\)/${E}[1;36m#\1${E}[0m/" \
        -e "s#\(https://[^ ]*\)#${E}[36m\1${E}[0m#g" \
        -e "s/\`\([^\`]*\)\`/${E}[1;33m\1${E}[0m/g" "$1"
  else
    grep -v '^<!-- source:' "$1"
  fi
}

# Test : ce nom est-il un dossier d'exercice ?
_td_is_exercise() {
  case "$1" in
    td[0-9]*ex[0-9]*|[0-9][0-9]_[0-9][0-9]) return 0 ;;
    *) return 1 ;;
  esac
}

# La liste de tâches FAITE AUTORITÉ pour un exercice : d'abord la version
# installée (TD_SHARE, mise à jour par td-env.sh), sinon l'A_FAIRE local —
# car une copie d'exercice traîne l'A_FAIRE de l'exercice PRÉCÉDENT.
_td_taskfile() {
  local ex="$1"
  if [ -f "$TD_SHARE/taches/$ex.md" ]; then
    echo "$TD_SHARE/taches/$ex.md"
  elif [ -f "$TD_HOME/$ex/A_FAIRE.md" ]; then
    echo "$TD_HOME/$ex/A_FAIRE.md"
  fi
}

# La liste de tâches de l'exercice courant (ou d'un autre : td todo <numéro>)
td_todo() {
  if [ -n "${1:-}" ]; then
    local n="$1" known=() k i=1 ex f
    while IFS= read -r k; do known+=("$k"); done < <(_td_known)
    case "$n" in
      ''|*[!0-9]*) echo "Refusé : « $n » n'est pas un numéro." ; return 1 ;;
    esac
    ex="${known[$((n-1))]:-}"
    if [ -z "$ex" ]; then
      echo "Pas d'exercice n°$n. td todo seul = exercice courant."
      return 1
    fi
    f=$(_td_taskfile "$ex")
    if [ -n "$f" ]; then
      _md_ansi "$f"
    else
      echo "Pas de liste de tâches pour $ex."
    fi
    return
  fi
  # Exercice courant = racine d'un exercice dans le workspace ?
  local rel cur=""
  case "$PWD" in
    "$TD_HOME"/*)
      rel="${PWD#"$TD_HOME"/}"
      case "$rel" in */*) ;; *) _td_is_exercise "$rel" && cur="$rel" ;; esac
      ;;
  esac
  if [ -n "$cur" ]; then
    local f
    f=$(_td_taskfile "$cur")
    if [ -n "$f" ]; then
      _md_ansi "$f"
      return
    fi
  fi
  if [ -f "A_FAIRE.md" ]; then
    _md_ansi "A_FAIRE.md"
    return
  fi
  local dirs=()
  while IFS= read -r d; do dirs+=("$d"); done < <(_td_known)
  if [ ${#dirs[@]} -eq 0 ]; then
    echo "Aucun exercice. Créez-en un avec : td go 1"
    return
  fi
  echo "De quel exercice voulez-vous les tâches ?"
  local -a items=()
  local ex sel c j
  while IFS= read -r ex; do items+=("$ex"); done < <(_td_sections "${dirs[@]}")
  if [ -t 0 ]; then
    items+=("Annuler")
    td_menu_fleches "${items[@]}"
    sel=$TD_MENU_SEL
    if [ "$sel" -lt 0 ]; then return ; fi
    c=0
    for (( j=0; j<sel; j++ )); do
      case "${items[$j]}" in -*) ;; *) c=$((c+1)) ;; esac
    done
    if [ "$c" -eq "${#dirs[@]}" ]; then return ; fi   # « Annuler »
    ex=${dirs[$c]}
  else
    PS3="${TD_E}[1;33m👉 Tapez un numéro (q = annuler) : ${TD_E}[0m"
    select c in "${dirs[@]}" "Annuler"; do
      case "$REPLY" in
        q|Q) return ;;
      esac
      case "$c" in
        "") echo "Choix invalide." ;;
        "Annuler") return ;;
        *)  ex="$c" ; break ;;
      esac
    done
  fi
  if [ -f "$TD_SHARE/taches/$ex.md" ]; then
    _md_ansi "$TD_SHARE/taches/$ex.md"
  else
    echo "Pas de liste de tâches pour $ex."
  fi
}

# Liste des exercices connus : ceux qui ont une liste de tâches installée,
# plus ceux déjà créés dans le workspace. C'est LA whitelist de `td go`.
_td_known() {
  {
    local f b d
    for f in "$TD_SHARE"/taches/*.md; do
      [ -f "$f" ] && b=$(basename "$f" .md) && echo "$b"
    done
    for d in "$TD_HOME"/*/; do
      [ -d "$d" ] || continue
      b=$(basename "$d")
      case "$b" in td[0-9]*ex[0-9]*|[0-9][0-9]_[0-9][0-9]) echo "$b" ;; esac
    done
  } | sort -u
}

# Exercice à copier comme point de départ ? Déclaré dans la liste de tâches :
# une ligne « <!-- source: 01_01 --> » = td go copie le repo 01_01 dans le nouvel exercice.
# (Conservé pour compat, mais la méthode préférée est un script de mise en place.)
_td_seed() {
  local ex="$1" f
  f="$TD_SHARE/taches/$ex.md"   # à part : cf. piège du local une ligne (_td_open)
  [ -f "$f" ] || return 0
  sed -n 's/^<!-- source: *\([^ >]*\).*$/\1/p' "$f" | head -1
}

# Ouvre un exercice par son nom : le crée si besoin, y entre, fait le point.
_td_open() {
  # PIEGE bash : dans un « local a=x b=$a » d'une seule ligne, TOUTES les
  # valeurs se développent AVANT les affectations → d voyait ex encore vide
  # (cd tombait dans la racine du workspace, pas dans l'exercice).
  local ex="$1" setup d
  d="$TD_HOME/$ex"
  if [ ! -d "$d" ]; then
    mkdir -p "$d" && echo "Exercice créé : $d"
    # Liste de tâches d'abord : le script de mise en place peut s'en servir (git add A_FAIRE.md)
    if [ -f "$TD_SHARE/taches/$ex.md" ]; then
      grep -v '^<!-- source:' "$TD_SHARE/taches/$ex.md" > "$d/A_FAIRE.md"
      echo "Liste de tâches déposée : A_FAIRE.md (td todo pour la revoir)"
    fi
    # État de départ de l'exercice, préparé par son script dédié (s'il existe)
    setup="$TD_SHARE/taches/$ex.sh"
    if [ -f "$setup" ]; then
      if (cd "$d" && bash "$setup"); then
        echo "✓ Repo préparé dans l'état attendu par l'exercice"
      else
        echo "⚠️  Le script de préparation de $ex a échoué — repartez d'un dossier vide :"
        echo "   rm -rf \"$d\" puis relancez td go."
      fi
    fi
  fi
  cd "$d" || return 1
  td_check
  local tf
  tf=$(_td_taskfile "$ex")
  [ -n "$tf" ] && { echo; echo "— Que dois-je faire ? —"; _md_ansi "$tf"; }
}

# Va dans un exercice — par NUMÉRO dans la whitelist uniquement.
td_go() {
  local n="${1:-}" known=() k i=1 ex
  while IFS= read -r k; do known+=("$k"); done < <(_td_known)
  if [ ${#known[@]} -eq 0 ]; then
    echo "Aucun exercice connu. Installez l'environnement (divers/td-env.sh)."
    return 1
  fi
  if [ -z "$n" ]; then
    echo "Exercices disponibles :"
    for k in "${known[@]}"; do echo "  $i. $(_td_pretty "$k")"; i=$((i+1)); done
    echo "Usage : td go <numéro>"
    return 1
  fi
  case "$n" in
    ''|*[!0-9]*)
      echo "Refusé : « $n » n'est pas un numéro."
      echo "td go seul affiche la liste des exercices."
      return 1
      ;;
  esac
  ex="${known[$((n-1))]:-}"
  if [ -z "$ex" ]; then
    echo "Pas d'exercice n°$n. td go seul affiche la liste."
    return 1
  fi
  _td_open "$ex"
}

# Menu navigable aux touches (« menu flèches »).
# Items commençant par « - » = SÉPARATEURS d'affichage (têtes de séance) :
# sautés par la navigation, jamais sélectionnables.
# Chaque item sélectionnable porte une LETTRE (a..z) ; l'item ACTIF affiche
# ▶︎ à la place de sa lettre, en jaune gras. Au-delà de 26 items : navigation
# aux flèches seulement (pas de lettre directe pour ces items).
# ↑/↓ = bouger · Entrée = valider · lettre = choix direct (min/maj)
# Échap = quitter · F1 = aide (ouvre l'item « Aide », s'il existe).
# Rend via TD_MENU_SEL l'INDEX DANS ITEMS du choix (jamais un séparateur),
# ou -1 si quitter. Départ du curseur : TD_MENU_INIT (rang parmi les
# sélectionnables, base 0) ; régler td_menu avant l'appel.
td_menu_fleches() {
  local -a items=("$@") pos=()
  local ALPHA=abcdefghijklmnopqrstuvwxyz
  local i np key c2 c3 pre d w s ns
  for (( i=0; i<${#items[@]}; i++ )); do
    case "${items[$i]}" in -*) ;; *) pos+=("$i") ;; esac
  done
  ns=${#pos[@]}
  TD_MENU_SEL=-1
  (( ns == 0 )) && return 0
  s=0
  case "${TD_MENU_INIT:-}" in
    ''|*[!0-9]*) : ;;
    *) (( TD_MENU_INIT < ns )) && s=$TD_MENU_INIT ;;
  esac
  w=1                                   # colonne des lettres = 1 caractère
  printf '   %s↑/↓ : bouger · Entrée : valider · lettre : direct · Échap : quitter · F1 : aide%s%s\n' "${TD_E}[2m" "${TD_E}[0m" "${TD_E}[K"
  printf '%s' "${TD_E}[?25l"    # curseur masqué — restauré à CHAQUE sortie,
  while true; do                # JAMAIS de trap EXIT : td.sh est SOURCÉ
    np=0
    for (( i=0; i<${#items[@]}; i++ )); do
      case "${items[$i]}" in
        -*)  printf '%*s%s%s%s%s\n' "$(( w + 2 ))" "" "${TD_E}[2;36m" "${items[$i]}" "${TD_E}[0m" "${TD_E}[K" ;;
        *)
          if (( np == s )); then
            printf '%*s%s%s %s%s%s\n' "$w" "" "${TD_E}[1;33m" "$TD_TRI" "${items[$i]}" "${TD_E}[0m" "${TD_E}[K"
          elif (( np < 26 )); then
            printf '%s  %s%s\n' "${ALPHA:$np:1}" "${items[$i]}" "${TD_E}[K"
          else
            printf '    %s%s\n' "${items[$i]}" "${TD_E}[K" # au-delà de z : pas de lettre
          fi
          np=$(( np + 1 ))
          ;;
      esac
    done
    printf '%s' "${TD_E}[${i}A"           # redraw sur place (i = toutes lignes)
    # -N (pas -n) : IGNORER le délimiteur — sinon Entrée (\r→\n via ICRNL)
    # est avalée comme délimiteur, key revient vide, « Entrée ne fait rien »
    if ! IFS= read -rsN1 key; then break; fi
    case "$key" in
      $TD_E)
        # Échap : si rien ne suit (0,1 s), on quitte. Sinon séquence :
        # « [A »/« OA » = ↑, « [B »/« OB » = ↓, « OP » = F1 → item « Aide ».
        # (variante « [11~ » du Linux console non gérée — rare ici ; une touche
        # Alt+lettre est consommée sans effet : pas de sortie intempestive)
        if ! IFS= read -rsn1 -t 0.1 c2; then break ; fi
        case "$c2" in
          '['|'O')
            if IFS= read -rsn1 -t 0.1 c3; then
              case "$c3" in
                A) s=$(( (s + ns - 1) % ns )) ;;
                B) s=$(( (s + 1) % ns )) ;;
                P)
                  for (( i=0; i<${#items[@]}; i++ )); do
                    if [ "${items[$i]}" = "Aide" ]; then TD_MENU_SEL=$i ; break 2 ; fi
                  done
                  ;;
              esac
            fi
            ;;
        esac
        ;;
      ""|"$TD_CR"|"$TD_LF") TD_MENU_SEL=${pos[$s]} ; break ;;   # Entrée
      [a-zA-Z])
        pre=${ALPHA%%"${key,,}"*}         # rang de la lettre dans l'alphabet
        d=${#pre}
        if (( d < ns )); then TD_MENU_SEL=${pos[$d]} ; break ; fi
        ;;
    esac
  done
  # curseur, attributs, retour col 0, remonte la ligne d'aide et efface le menu
  printf '%s' "${TD_E}[?25h${TD_E}[0m${TD_CR}${TD_E}[1A${TD_E}[J"
}

# Menu interactif — flèches si terminal, sinon le vieux menu numéroté.
# « td » depuis n'importe où : exercices groupés par séance, liste de tâches,
# aide, quitter — tout est dans le menu. Dans un exercice, td le détecte
# (ligne d'en-tête) et présélectionne « Que dois-je faire ? » : Entrée =
# la liste de tâches de l'exercice courant s'affiche.
td_menu() {
  local cur anykey sel ex i j c
  local -a known=() labels=() items=() flat=()
  while IFS= read -r ex; do
    known+=("$ex")
    labels+=("$(_td_pretty "$ex")")
  done < <(_td_known)
  if [ ${#known[@]} -eq 0 ]; then
    echo "Aucun exercice pour l'instant."
    echo "Créez le premier avec : td go 1"
    return
  fi
  while IFS= read -r ex; do items+=("$ex"); done < <(_td_sections "${known[@]}")
  items+=("Que dois-je faire ?" "Où suis-je ?" "Aide" "Quitter")
  flat=("${labels[@]}" "Que dois-je faire ?" "Où suis-je ?" "Aide" "Quitter")

  cur=$(_td_current 2>/dev/null) || cur=""
  TD_MENU_INIT=0                  # défaut : premier exercice
  if [ -n "$cur" ]; then
    for (( i=0; i<${#items[@]}; i++ )); do
      [ "${items[$i]}" = "Que dois-je faire ?" ] || continue
      c=0
      for (( j=0; j<i; j++ )); do
        case "${items[$j]}" in -*) ;; *) c=$((c+1)) ;; esac
      done
      TD_MENU_INIT=$c             # dans un exercice : « Que dois-je faire ? »
      break
    done
  fi

  if [ ! -t 0 ]; then
    # sans terminal (pipe, redirection…) : le menu numéroté historique
    PS3="${TD_E}[1;33m👉 Tapez un numéro (q = quitter) : ${TD_E}[0m"
    select c in "${flat[@]}"; do
      case "$REPLY" in
        q|Q) echo "Au revoir !" ; return ;;
      esac
      case "$c" in
        "Où suis-je ?")        td_check ;;
        "Que dois-je faire ?") td_todo ;;
        "Aide")                _td_usage ;;
        "Quitter")             echo "Au revoir !" ; return ;;
        "")                    echo "Choix invalide." ;;
        *)                     _td_open "${known[$((REPLY-1))]}" ; return ;;
      esac
    done
    return
  fi

  while true; do
    clear
    echo "=== TD Git 201 — workspace : $TD_HOME ==="
    if [ -n "$cur" ]; then
      printf '    %svous êtes dans : %s%s\n' "${TD_E}[2m" "$(_td_pretty "$cur")" "${TD_E}[0m"
    fi
    td_menu_fleches "${items[@]}"
    sel=$TD_MENU_SEL
    if [ "$sel" -lt 0 ]; then
      echo "Au revoir !"
      return
    fi
    case "${items[$sel]}" in
      "Que dois-je faire ?") td_todo ;;
      "Où suis-je ?")        td_check ;;
      "Aide")                _td_usage ;;
      "Quitter")             echo "Au revoir !" ; return ;;
      *)
        c=0
        for (( j=0; j<sel; j++ )); do
          case "${items[$j]}" in -*) ;; *) c=$((c+1)) ;; esac
        done
        _td_open "${known[$c]}"
        return
        ;;
    esac
    printf '%s' "${TD_E}[2m… une touche pour revoir le menu ${TD_E}[0m"
    IFS= read -rsn1 anykey
  done
}

td() {
  case "${1:-}" in
    "") clear; td_menu ;;
    go)             shift; td_go "$@" ;;
    todo)           shift; td_todo "$@" ;;
    check|status)   td_check ;;
    version)
      case "${2:-}" in
        "") _td_version ;;
        --check)
          if _td_refresh_update_cache; then _td_version
          else echo "Impossible de vérifier la version distante." >&2; return 1
          fi
          ;;
        *) echo "Usage : td version [--check]"; return 1 ;;
      esac
      ;;
    update)         td_update ;;
    help|-h|--help) _td_usage ;;
    *)
      echo "Commande inconnue : $1"
      _td_usage
      return 1
      ;;
  esac
}

_td_startup_update_check
