#!/usr/bin/env bash
# État de départ de l'exercice 02_02 : le travail a été committé SUR master
# (la mauvaise branche) — un seul commit à transporter.
git init -q -b master
echo 'La page principale' > main.txt
git add main.txt && git commit -q -m "Ajoute main.txt"
echo '1. Ouvrir le menu' > menu.txt
git add menu.txt && git commit -q -m "Ajoute le menu"
echo 'def formulaire(): pass' > formulaire.py
git add formulaire.py && git commit -q -m "Ajoute le formulaire"   # OUPS : sur master
