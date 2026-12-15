#!/usr/bin/env bash
# td-env.sh — installe l'environnement TD Git 201
#
# À lancer UNE FOIS depuis le clone du cours :
#     cd divers && bash td-env.sh
#
# Ce que fait l'installateur :
#   0. place le workspace exercices À CÔTÉ du clone du cours :
#      <dossier parent>/git_201_student_repo → <dossier parent>/td-git201.
#      La relation est donc toujours ../td-git201 depuis le clone, jamais
#      un chemin propre à une machine. Recalculé à chaque installation.
#   1. copie les outils et env.sh dans ~/.local/share/td-git201
#   2. git config init.defaultBranch main   (plus de warnings "master")
#   3. ajoute dans ~/.bashrc uniquement un petit bloc qui source env.sh
#   4. sous Git Bash seulement : ajoute le même chargeur dans ~/.profile si Bash
#      le lit, sans créer ~/.bash_profile ni modifier un fichier login prioritaire
#
# Réinstallable sans risque : toute la logique vit dans NOTRE env.sh ; les
# profils de l'utilisateur ne contiennent qu'un chargeur entre marqueurs.

set -e

SRC="$(cd "$(dirname "$0")" && pwd)"
COURSE_ROOT="$(cd "$SRC/.." && pwd)"
WORKSPACE_PARENT="$(cd "$COURSE_ROOT/.." && pwd)"
DEST="$HOME/.local/share/td-git201"
BASHRC="$HOME/.bashrc"
PROFILE="$HOME/.profile"
BASH_PROFILE="$HOME/.bash_profile"
BASH_LOGIN="$HOME/.bash_login"
MARK_START="# >>> td-git201 >>>"
MARK_END="# <<< td-git201 <<<"
PROFILE_MARK_START="# >>> td-git201 Git Bash >>>"
PROFILE_MARK_END="# <<< td-git201 Git Bash <<<"

echo "=== Installation de l'environnement TD Git 201 ==="

# 0. Workspace exercices À CÔTÉ du clone : ../td-git201. Les chemins sont
#    résolus au moment de l'installation pour que `td` marche depuis n'importe
#    quel répertoire ; aucun chemin absolu n'est codé en dur dans le script.
TD_HOME_DEF="$WORKSPACE_PARENT/td-git201"

# Si le clone s'appelle lui-même td-git201, la cible serait le clone lui-même.
# Ne surtout pas continuer : chaque exercice deviendrait un repo imbriqué.
if [ "$TD_HOME_DEF" = "$COURSE_ROOT" ]; then
  echo "ERREUR : le clone du cours s'appelle déjà td-git201." >&2
  echo "Renommez son dossier (par exemple en git_201_student_repo), puis relancez." >&2
  echo "Le workspace ../td-git201 doit être un dossier SÉPARÉ et À CÔTÉ du clone." >&2
  exit 1
fi

# Workspace posé par une installation PRÉCÉDENTE ? Son chemin, figé dans le
# bloc ~/.bashrc (TD_HOME), dit où il vit aujourd'hui — pratique si le clone
# a déménagé depuis.
_td_old_ws=""
if [ -f "$BASHRC" ] && grep -qF "$MARK_START" "$BASHRC"; then
  _td_old_ws="$(sed -n "s/.*TD_HOME:-\([^\"}]*\)\}.*/\1/p" "$BASHRC" | head -1)"
fi
if [ -n "$_td_old_ws" ] && [ -d "$_td_old_ws" ] && [ "$_td_old_ws" != "$TD_HOME_DEF" ]; then
  echo "⚠️  Workspace TD installé ailleurs : $_td_old_ws"
  echo "   Le clone est ici : $COURSE_ROOT — le workspace doit vivre à côté,"
  echo "   pas à l'intérieur : $TD_HOME_DEF"
  echo "   Déplacez-le pour retrouver vos exercices :"
  echo "     mv \"$_td_old_ws\" \"$TD_HOME_DEF\""
  echo
elif [ -d "$COURSE_ROOT/td-git201" ] \
     && [ -n "$(ls -A "$COURSE_ROOT/td-git201" 2>/dev/null)" ]; then
  echo "⚠️  Ancien workspace DANS le clone (bug corrigé) :"
  echo "     $COURSE_ROOT/td-git201"
  echo "   Il vit désormais à côté, à : $TD_HOME_DEF"
  echo "     mv \"$COURSE_ROOT/td-git201\" \"$TD_HOME_DEF\""
  echo
elif [ "$TD_HOME_DEF" != "$HOME/td-git201" ] && [ -d "$HOME/td-git201" ] \
     && [ -n "$(ls -A "$HOME/td-git201" 2>/dev/null)" ]; then
  echo "⚠️  Ancien workspace non vide : $HOME/td-git201"
  echo "   Le workspace vit désormais à côté du clone du cours : $TD_HOME_DEF"
  echo "   Déplacez-le pour retrouver vos exercices :"
  echo "     mv \"$HOME/td-git201\" \"$TD_HOME_DEF\""
  echo
fi

# 1. Copie des outils (indépendante du clone : peut être effacé/recloné sans casse)
mkdir -p "$DEST"
cp -f "$SRC/td.sh" "$DEST/td.sh"
mkdir -p "$DEST/taches"
if [ -d "$SRC/taches" ]; then
  cp -f "$SRC/taches/"*.md "$DEST/taches/"
  cp -f "$SRC/taches/"*.sh "$DEST/taches/" 2>/dev/null || true
  echo "✓ $(ls "$SRC/taches/" | wc -l) liste(s) de tâches installée(s)"
fi
if [ -f "$SRC/git-prompt.sh" ]; then
  cp -f "$SRC/git-prompt.sh" "$DEST/git-prompt.sh"
elif command -v git >/dev/null && [ -f "$(git --exec-path)/git-prompt.sh" ]; then
  cp -f "$(git --exec-path)/git-prompt.sh" "$DEST/git-prompt.sh"
else
  echo "⚠️  git-prompt.sh introuvable — le prompt n'affichera pas la branche" >&2
fi
if [ -f "$SRC/.git-completion.bash" ]; then
  cp -f "$SRC/.git-completion.bash" "$DEST/git-completion.bash"
fi

# Toute la logique du TD vit dans NOTRE fichier, remplacé à chaque installation.
# Les profils de l'utilisateur ne contiendront qu'un chargeur de trois lignes.
cat > "$DEST/env.sh" << ENV
# Environnement TD Git 201 — régénéré par td-env.sh, ne pas éditer ici.
export TD_HOME="\${TD_HOME:-$TD_HOME_DEF}"
export TD_COURSE_ROOT="\${TD_COURSE_ROOT:-$COURSE_ROOT}"
[ -f "$DEST/td.sh" ] && . "$DEST/td.sh"
[ -f "$DEST/git-prompt.sh" ] && . "$DEST/git-prompt.sh"
GIT_PS1_SHOWDIRTYSTATE=1
GIT_PS1_SHOWSTASH=1
case "\$PS1" in
  *__git_ps1*) ;;  # Git Bash : le prompt affiche déjà la branche, on ne touche pas
  *) PS1='\[\e[01;32m\]\u@\h\[\e[00m\]:\[\e[01;34m\]\w\[\e[00m\]\$(__git_ps1 " (%s)")\\\$ ' ;;
esac
ENV

# 2. Config git : les nouveaux repos démarrent sur main
git config --global init.defaultBranch main && echo "✓ init.defaultBranch = main"

# 2bis. Erreur étudiante n°1 : git non identifié (impossible de committer)
if ! git config --get user.name >/dev/null || ! git config --get user.email >/dev/null; then
  echo "⚠️  Votre identité git n'est pas configurée : aucun commit ne fonctionnera !"
  echo "   Corrigez avec (mettez VOTRE nom et email) :"
  echo "     git config --global user.name  \"Prénom Nom\""
  echo "     git config --global user.email \"prenom.nom@example.fr\""
  echo
fi

# 2ter. Ménage config git + « dubious ownership » : toute la logique vit
# dans git-config-clean.sh (à côté de ce script, appelable seul pour
# décrasser une machine au fil de l'eau).
bash "$SRC/git-config-clean.sh"

# 3. Chargeur ~/.bashrc : l'ancien bloc complet est retiré puis remplacé par
#    ce stub minimal. Aucune logique du TD n'est mélangée aux réglages du user.
[ -f "$BASHRC" ] && cp -f "$BASHRC" "$BASHRC.bak-td"
if [ -f "$BASHRC" ] && grep -qF "$MARK_START" "$BASHRC"; then
  sed -i "/$MARK_START/,/$MARK_END/d" "$BASHRC"
fi
cat >> "$BASHRC" << BLOC

$MARK_START
[ -f "$DEST/env.sh" ] && . "$DEST/env.sh"
$MARK_END
BLOC
echo "✓ bloc ajouté à $BASHRC (sauvegarde : $BASHRC.bak-td)"

# 4. Répare uniquement l'artefact EXACT des anciennes versions. Le déplacer
#    avec sauvegarde restaure l'ordre normal de Bash : .bash_profile,
#    .bash_login, puis .profile. Un fichier personnalisé n'est jamais touché.
_legacy_bp='# créé par td-env.sh : sans ce fichier, Git Bash ignore ~/.bashrc
[ -f ~/.bashrc ] && . ~/.bashrc'
if [ -f "$BASH_PROFILE" ] && [ "$(cat "$BASH_PROFILE")" = "$_legacy_bp" ]; then
  _legacy_backup="$BASH_PROFILE.bak-td"
  _legacy_n=1
  while [ -e "$_legacy_backup" ]; do
    _legacy_backup="$BASH_PROFILE.bak-td.$_legacy_n"
    _legacy_n=$((_legacy_n + 1))
  done
  mv "$BASH_PROFILE" "$_legacy_backup"
  echo "✓ Ancien ~/.bash_profile du TD archivé : $_legacy_backup"
  echo "  ~/.profile n'est plus court-circuité."
fi

# Git Bash ne lit pas automatiquement .bashrc dans un shell login. Ne JAMAIS
# créer .bash_profile : cela masquerait un .profile existant sous WSL/Linux.
# Si Bash lirait naturellement .profile, on y ajoute seulement un bloc réversible.
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)
    if [ ! -f "$BASH_PROFILE" ] && [ ! -f "$BASH_LOGIN" ]; then
      [ -f "$PROFILE" ] && cp -f "$PROFILE" "$PROFILE.bak-td"
      if [ -f "$PROFILE" ] && grep -qF "$PROFILE_MARK_START" "$PROFILE"; then
        sed -i "/$PROFILE_MARK_START/,/$PROFILE_MARK_END/d" "$PROFILE"
      fi
      cat >> "$PROFILE" << PROFILE_BLOC

$PROFILE_MARK_START
# Git Bash : charger uniquement l'environnement du TD, pas tout ~/.bashrc.
[ -f "$DEST/env.sh" ] && . "$DEST/env.sh"
$PROFILE_MARK_END
PROFILE_BLOC
      echo "✓ ~/.profile charge l'environnement TD (sauvegarde : $PROFILE.bak-td)"
    else
      echo "✓ Fichier login Bash existant conservé, sans modification."
    fi
    ;;
esac

echo
echo "✅ Environnement installé dans $DEST"
echo "   Workspace exercices : $TD_HOME_DEF"
echo "   (Clone déplacé depuis la dernière install ? Relancez ce script :"
echo "    tout se réaligne, workspace compris.)"
echo "   Ouvrez un nouveau terminal, ou tapez :  source ~/.bashrc"
echo "   Ensuite :  td help"

# Sign-off de l'installation : ce fichier n'existe QUE dans le dossier installé,
# jamais dans le clone. Sa date de création prouve que tout s'est bien passé.
# La révision suit le runtime, pas les diapositives et autres contenus du cours.
_runtime_version=$(git -C "$COURSE_ROOT" log -1 --format=%H HEAD -- \
  divers/td.sh divers/td-env.sh divers/git-config-clean.sh \
  divers/git-prompt.sh divers/git-completion.bash divers/taches 2>/dev/null || true)
if [ -n "$_runtime_version" ]; then
  _version_tmp="$DEST/.version.tmp.$$"
  printf '%s\n' "$_runtime_version" > "$_version_tmp"
  mv -f "$_version_tmp" "$DEST/.version"
  echo "   Version runtime : ${_runtime_version:0:12}"
else
  echo "⚠️  Version runtime indéterminée : le clone du cours est introuvable ou vide." >&2
fi
