#!/usr/bin/env bash
# git-config-clean.sh — safe.directory limité au workspace du cours
#
# À lancer n'importe quand, depuis n'importe où :
#     bash divers/git-config-clean.sh
#
# - retire l'ancien joker global safe.directory='*' (CVE-2022-24765) ;
# - purge les entrées dont le dossier de base a disparu ;
# - avec Git >= 2.46, pose UNE entrée « /chemin/vers/td-git201/* » couvrant
#   tous les dépôts d'exercices, sans jamais créer une entrée par exercice.
#
# Le support de « chemin/* » est apparu avec Git 2.46. Sur une version plus
# ancienne, le script n'ajoute rien et demande une mise à jour plutôt que de
# prétendre qu'une entrée non reconnue protège le workspace.

set -e

SRC="$(cd "$(dirname "$0")" && pwd)"
COURSE_ROOT="$(cd "$SRC/.." && pwd)"
WORKSPACE_PARENT="$(cd "$COURSE_ROOT/.." && pwd)"

# Git Bash signale les dépôts avec des chemins Windows (C:/...). Utiliser la
# même forme que Git évite les entrées /c/... qui ne correspondent pas.
TD_SAFE_PARENT="$WORKSPACE_PARENT"
if _windows_parent=$(cd "$WORKSPACE_PARENT" && pwd -W 2>/dev/null); then
  TD_SAFE_PARENT="${_windows_parent//\\//}"
fi
TD_SAFE_PATTERN="${TD_SAFE_PARENT%/}/td-git201/*"

_git_version=$(git --version 2>/dev/null || true)
_supports_scoped=0
if [[ "$_git_version" =~ ([0-9]+)\.([0-9]+) ]]; then
  _major=${BASH_REMATCH[1]}
  _minor=${BASH_REMATCH[2]}
  if [ "$_major" -gt 2 ] || { [ "$_major" -eq 2 ] && [ "$_minor" -ge 46 ]; }; then
    _supports_scoped=1
  fi
fi

_purged_wildcard=0
_purged_obsolete=0
while IFS= read -r _entry; do
  case "$_entry" in
    '*')
      git config --global --fixed-value --unset-all safe.directory '*'
      echo "  - retrait du joker global dangereux : safe.directory = \"*\""
      _purged_wildcard=$((_purged_wildcard + 1))
      ;;
    '')
      continue
      ;;
    *)
      # Pour une entrée « parent/* », c'est parent qu'il faut tester, pas le
      # dossier littéral contenant une étoile. L'entrée peut viser des dépôts
      # futurs : les exercices n'ont pas besoin d'exister à l'installation.
      _entry_dir="$_entry"
      case "$_entry" in
        *'/*') _entry_dir="${_entry%/*}" ;;
      esac
      if [ ! -d "$_entry_dir" ]; then
        git config --global --fixed-value --unset-all safe.directory "$_entry"
        echo "  - purge (dossier disparu) : safe.directory = \"$_entry\""
        _purged_obsolete=$((_purged_obsolete + 1))
      fi
      ;;
  esac
done < <(git config --global --get-all safe.directory 2>/dev/null | sort -u)

if [ "$_purged_wildcard" -gt 0 ]; then
  echo "✓ Joker global safe.directory supprimé : la protection Git est rétablie"
fi
if [ "$_purged_obsolete" -gt 0 ]; then
  echo "✓ $_purged_obsolete entrée(s) safe.directory sans dossier : supprimée(s)"
fi

if [ "$_supports_scoped" -eq 1 ]; then
  if git config --global --get-all safe.directory 2>/dev/null | grep -Fxq "$TD_SAFE_PATTERN"; then
    echo "✓ Workspace déjà déclaré : safe.directory = \"$TD_SAFE_PATTERN\""
  else
    git config --global --add safe.directory "$TD_SAFE_PATTERN"
    echo "✓ Tous les exercices couverts par UNE entrée :"
    echo "    safe.directory = \"$TD_SAFE_PATTERN\""
  fi
else
  echo "⚠️  Git >= 2.46 est requis pour safe.directory=\".../td-git201/*\"."
  echo "   Version détectée : ${_git_version:-inconnue}. Mettez Git à jour."
  echo "   Aucune entrée par exercice ni joker global n'a été ajouté."
fi

exit 0
