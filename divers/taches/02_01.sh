#!/usr/bin/env bash
# État de départ de l'exercice 02_01 : le commit tête porte une faute de
# frappe (« Ajute ») et secret.txt n'a jamais été commité (le fichier oublié).
git init -q -b master
# Politique du dépôt posée au début (fins de ligne — voir TD 3, exercice 1) :
printf '* text=auto eol=lf\n' > .gitattributes
printf '*.bak\n' > .gitignore
git add .gitattributes .gitignore
git commit -q -m "Politique du dépôt : LF partout, .bak ignoré"
echo 'La page principale' > main.txt
git add main.txt
git commit -q -m "Ajute secret.txt"          # la faute : on voulait committer secret.txt
echo 'mot de passe factice' > secret.txt     # le fichier oublié — jamais addé
