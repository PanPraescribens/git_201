#!/usr/bin/env bash
# État de départ de l'exercice 02_04 : trois commits rapides.
git init -q -b master
# Politique du dépôt posée au début (fins de ligne — voir TD 3, exercice 1) :
printf '* text=auto eol=lf\n' > .gitattributes
printf '*.bak\n' > .gitignore
git add .gitattributes .gitignore
git commit -q -m "Politique du dépôt : LF partout, .bak ignoré"
for i in 1 2 3; do
  echo "ligne $i" >> compteur.txt
  git add compteur.txt
  git commit -q -m "Ligne $i"
done
