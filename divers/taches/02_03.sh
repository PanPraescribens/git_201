#!/usr/bin/env bash
# État de départ de l'exercice 02_03 : DEUX commits créés dans la branche master,
# et feat a déjà divergé (le cas « plus complexe et plus commune », cours 2).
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
git switch -q -c feat
echo '# Formulaire de contact — branche feat' > README.md
git add README.md && git commit -q -m "Ajoute le README de feat"
git switch -q master
echo 'def formulaire(): pass' > formulaire.py
git add formulaire.py && git commit -q -m "Ajoute le formulaire"   # OUPS
echo '# Champ email' >> formulaire.py
git commit -aq -m "Ameliore le formulaire"                         # OUPS x2
