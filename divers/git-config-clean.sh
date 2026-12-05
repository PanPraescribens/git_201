#!/usr/bin/env bash
# git-config-clean.sh — ménage + solution « dubious ownership » dans la config git globale
#
# À lancer n'importe quand, depuis n'importe où (il vit dans divers/, à côté
# de td-env.sh, qui l'appelle à chaque installation) :
#     bash divers/git-config-clean.sh
#
# Idempotent : relançable autant de fois que nécessaire.
#
# Pourquoi ce script existe : les anciennes versions des scripts TD posaient
# une entrée safe.directory « une par dépôt ». Au fil des séances, la config
# s'est remplie d'entrées dont le dossier a disparu — et le remède par dépôt
# réclame un réglage à chaque nouveau dépôt, parfois repris en plusieurs fois
# (config rechargée en retard → on efface le dossier, on le recrée…).
# Trop de friction. La solution tenue ici :
#   1. purge des entrées dont le dossier n'existe plus ;
#   2. purge des entrées td-git201 anciennes (doublons du joker) ;
#   3. UN seul « safe.directory '*' » : tous les dépôts de la machine déclarés
#      sûrs, une fois pour toutes.

set -e

_purged_obsolete=0
_purged_td=0
while IFS= read -r _entry; do
  case "$_entry" in
    '*'|'') continue ;;
  esac
  if [ ! -d "$_entry" ]; then
    git config --global --fixed-value --unset-all safe.directory "$_entry" 2>/dev/null || true
    echo "  - purge (dossier disparu) : safe.directory = \"$_entry\""
    _purged_obsolete=$((_purged_obsolete + 1))
  else
    case "$_entry" in
      */td-git201|*/td-git201/*)
        git config --global --fixed-value --unset-all safe.directory "$_entry" 2>/dev/null || true
        echo "  - purge (ancien réglage TD, doublon du joker) : safe.directory = \"$_entry\""
        _purged_td=$((_purged_td + 1))
        ;;
    esac
  fi
done < <(git config --global --get-all safe.directory 2>/dev/null | sort -u)

if [ "$_purged_obsolete" -gt 0 ]; then
  echo "✓ $_purged_obsolete entrée(s) safe.directory sans dossier : supprimée(s)"
fi
if [ "$_purged_td" -gt 0 ]; then
  echo "✓ $_purged_td entrée(s) td-git201 redondante(s) : supprimée(s)"
fi

if git config --global --get-all safe.directory 2>/dev/null | grep -Fxq '*'; then
  echo "✓ safe.directory « * » déjà en place"
else
  git config --global --add safe.directory '*' \
    && echo "✓ safe.directory « * » posé : tous les dépôts de la machine sont déclarés sûrs"
fi

echo
echo "Le réglage « * » évite le warning « dubious ownership » partout, mais il"
echo "désactive la protection de git contre les dépôts détenus par un autre"
echo "compte (CVE-2022-24765). Machine éducative, effacée régulièrement :"
echo "c'est un tradeoff assumé. Sur une machine en production, on copie"
echo "plutôt la commande exacte que git propose lui-même :"
echo "    git config --global --add safe.directory <chemin exact du dépôt>"

exit 0
