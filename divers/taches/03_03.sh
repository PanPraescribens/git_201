#!/usr/bin/env bash
# État de départ de l'exercice 03_03 : la branche fix/r-302 (2 commits) a
# divergé de master (1 commit) sur le même fichier — le rebase entrera en
# conflit au premier commit rejoué (REBASE 1/2, comme dans l'énoncé).
# Messages identiques à l'ancien TD : les écrans attendus ne changent pas.
git init -q -b master
# Politique du dépôt posée au début (fins de ligne — voir l'exercice 03_01) :
printf '* text=auto eol=lf\n' > .gitattributes
git add .gitattributes
git commit -q -m "Politique du dépôt : LF partout"
printf 'Hello\n' > init.txt
git add init.txt
git commit -q -m "Crée le fichier initial"
git checkout -q -b fix/r-302
printf 'Hello world !\n' > init.txt
git add init.txt
git commit -q -m "Change le message de bienvenue"
printf 'Fixed it!\n' > fix.txt
git add fix.txt
git commit -q -m "Effectue le fix, tant qu'on est là"
git switch -q master
printf 'Hello everybody :)\n' > init.txt
git add init.txt
git commit -q -m "Change le message de bienvenue (bis)"
