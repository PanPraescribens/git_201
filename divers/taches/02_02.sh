#!/usr/bin/env bash
# État de départ de l'exercice 02_02 : le travail a été committé SUR master
# (la mauvaise branche) — un seul commit à transporter.
git init -q -b master
# Politique du dépôt posée au début (fins de ligne — voir TD 3, exercice 1) :
printf '* text=auto eol=lf\n' > .gitattributes
printf '*.bak\n' > .gitignore
git add .gitattributes .gitignore
git commit -q -m "Politique du dépôt : LF partout, .bak ignoré"
echo 'La page principale' > main.txt
git add main.txt && git commit -q -m "Ajoute main.txt"
echo '1. Ouvrir le menu' > menu.txt
git add menu.txt && git commit -q -m "Ajoute le menu"
echo 'def formulaire(): pass' > formulaire.py
git add formulaire.py && git commit -q -m "Ajoute le formulaire"   # OUPS : sur master
