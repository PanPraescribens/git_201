#!/usr/bin/env bash
# État de départ de l'exercice 02_05 (bonus) : un commit fautif au milieu de
# l'histoire (le « poussé chez l'équipe » de la vraie vie) + un fichier à versions.
git init -q -b master
# Politique du dépôt posée au début (fins de ligne — voir TD 3, exercice 1) :
printf '* text=auto eol=lf\n' > .gitattributes
printf '*.bak\n' > .gitignore
git add .gitattributes .gitignore
git commit -q -m "Politique du dépôt : LF partout, .bak ignoré"
echo 'Bonjour' > salut.txt
git add salut.txt && git commit -q -m "Ajoute salut.txt"
echo 'def menu(): pass' > menu.py
git add menu.py && git commit -q -m "Ajoute le menu"
printf 'Bonjour\nsecret-temporaire\n' > salut.txt
git commit -aq -m "Oups : secret dans salut.txt"        # LE FAUTIF
printf 'P.S. Bonne journee\nBonjour\nsecret-temporaire\n' > salut.txt
git commit -aq -m "Ajoute une ligne gentille"
