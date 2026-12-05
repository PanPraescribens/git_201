#!/usr/bin/env bash
# État de départ de l'exercice 03_02 : un commit initial petit et propre.
# La divergence dev vs master est créée PAR LES ÉTUDIANTS pendant l'exercice
# (révision des mouvements de branches du cours 2).
git init -q -b master
# Politique du dépôt posée au début (fins de ligne — voir l'exercice 03_01) :
printf '* text=auto eol=lf\n' > .gitattributes
git add .gitattributes
git commit -q -m "Politique du dépôt : LF partout"
printf 'Hello\n' > init.txt
git add init.txt
git commit -q -m "Crée le fichier initial"
