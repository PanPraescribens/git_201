#!/usr/bin/env bash
# État de départ de l'exercice 02_04 : trois commits rapides.
git init -q -b master
for i in 1 2 3; do
  echo "ligne $i" >> compteur.txt
  git add compteur.txt
  git commit -q -m "Ligne $i"
done
