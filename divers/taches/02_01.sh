#!/usr/bin/env bash
# État de départ de l'exercice 02_01 : le commit tête porte une faute de
# frappe (« Ajute ») et secret.txt n'a jamais été commité (le fichier oublié).
git init -q -b master
echo 'La page principale' > main.txt
git add main.txt
git commit -q -m "Ajute secret.txt"          # la faute : on voulait committer secret.txt
echo 'mot de passe factice' > secret.txt     # le fichier oublié — jamais addé
