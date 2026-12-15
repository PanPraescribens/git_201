# Lisez-moi avant de vous lancer bille en tête

Normalement vous ne pouvez que télécharger ce dépôt, et c'est normal on ne veut que travailler localement pour le moment, sans faire de git push.

Souvenez-vous que vous pouvez toujours tout effacer et recommencer avec un `git clone` si vous avez vraiment tout foutu en l'air.
Rien de grave !

## Le dépôt

```
cours/       → les présentations et leurs notes, pour revoir la leçon
pratiques/   → un dossier autoportant par TD (énoncé + matériel)
divers/      → l'environnement de travail, scripts utiles
```

### Lire le cours

Chaque leçon possède son dossier dans `cours/`, avec la même structure :

- `index.html` — la présentation animée, à ouvrir dans votre navigateur ;
- `notes.pdf` — les notes de cours, pour réviser ou imprimer ;
- `notes.html` — les mêmes notes dans le navigateur ;
- `dist/` — les fichiers techniques de la présentation, fournis pour fonctionner hors ligne ;
- `img/` si nécessaire — les images utilisées par la présentation.

Ouvrez `index.html` puis utilisez les flèches du clavier pour avancer ou revenir dans les animations.
Les notes de cours reprennent et expliquent les notions du support, séparément des notes de présentation.

## Mise en route (une fois pour toutes)

Depuis votre clone du dépôt :

```bash
cd divers && bash td-env.sh
```

L'installation ne crée **jamais** `~/.bash_profile` et ne remplace aucun fichier
de démarrage existant. Toute la logique du TD vit dans son propre fichier,
`~/.local/share/td-git201/env.sh`. Sous Linux/WSL, `~/.bashrc` reçoit uniquement
un petit bloc balisé qui charge ce fichier. Sous Git Bash, si Bash utilise
`~/.profile`, le même petit chargeur y est ajouté ; vos autres réglages sont
conservés. Les anciennes versions du script qui avaient créé leur
`~/.bash_profile` minimal sont réparées par une réinstallation : ce fichier
exact est déplacé vers une sauvegarde, pas supprimé.

puis **ouvrez un nouveau terminal**. Vous avez alors :

- `td` — le menu (tapez **un numéro**, ou `q` pour quitter) ;
- `td go 1` — va dans l'exercice n°1 (le crée et y dépose `A_FAIRE.md`, la liste de ce que vous devez faire) ;
- les exercices sont numérotés par **cours** : dossier `01_01` = Cours 1, exercice 1
  (affiché « Cours 1 - Exercice 1 » dans le menu) ;
- `td todo` — revoir « que dois-je faire ? » ;
- `td check` — où suis-je ? (dépôt ? branche ? modifs en cours ?)
- `td version` — affiche la version installée et la dernière mise à jour connue, hors ligne ;
- `td version --check` — vérifie explicitement si une nouvelle version du TD existe ;
- `td update` — met à jour le runtime si nécessaire, puis le recharge dans le shell courant.

Vos exercices vivent dans `../td-git201/`, **à côté du clone du cours** —
jamais dans le clone du dépôt : jamais de repo dans le repo !

```text
<dossier contenant tout>/
├── git_201_student_repo/   ← le clone du cours
└── td-git201/              ← les exercices, créés par `td go`
    ├── 01_01/
    ├── 01_02/
    ├── 01_03/
    └── 02_01/
```

Le chemin est calculé depuis l'emplacement réel du clone : renommez le dossier
`git_201_student_repo` ou déplacez-le, puis relancez `bash divers/td-env.sh`
pour réaligner l'environnement. Ne renommez pas le clone `td-git201` : ce nom
est réservé au workspace des exercices.

Avec Git 2.46 ou plus récent, l'installation déclare une seule entrée
`safe.directory` se terminant par `/td-git201/*` : elle couvre tous les dépôts
d'exercices, sans désactiver la protection Git sur le reste de la machine.

## Mettre l'environnement à jour

La version installée est le dernier commit qui modifie le **runtime** (commande
`td`, installateur et listes de tâches), pas n'importe quel commit du cours.
Elle est enregistrée après une installation réussie dans le fichier local
`~/.local/share/td-git201/.version`, qui n'existe jamais dans le dépôt.

`td update` commence par un `fetch`. Si seuls les supports de cours ont changé,
il ne fait ni `pull` ni réinstallation. Si le runtime a changé, il fait un
`git pull --ff-only`, relance l'installateur puis recharge `env.sh` dans le
shell courant. Une divergence Git ou une erreur réseau interrompt l'opération
sans masquer le problème ni fusionner automatiquement.

Dans un shell interactif, une vérification en tâche de fond a lieu au maximum
une fois toutes les 24 heures. Elle ne bloque pas le prompt et n'installe rien :
un message invite simplement à lancer `td update` si nécessaire. Pour désactiver
cette sonde : `export TD_DISABLE_UPDATE_CHECK=1`.

## Les énoncés

Chaque TD : `pratiques/td_XX/` (le `README.md` du dossier donne objectifs et durée,
l'énoncé détaillé est dans `td_XX.md`). La version en ligne, avec ancres par
exercice : [pratiques/td_01/td_01.md](pratiques/td_01/td_01.md).

## Le reste

1. Suivez l'énoncé du TD, étape par étape.

2. Si vous êtes bloqués, demandez de l'aide à vos voisins de rangée qui ont peut-être déjà fini.
   N'oubliez pas que collaborer sur un projet, c'est savoir demander de l'aide à ses collègues. Et bien sûr les aider quand on peut. Des fois c'est moi le boulet de l'équipe, des fois c'est moi qui *carry* tout le monde. Chacun participe à sa mesure mais tout le monde doit passer la ligne d'arrivée !

3. Sinon bien sûr je suis là, et je suis même payé pour !

4. Si vous avez fini en avance, regardez si vos voisins y arrivent, ou ont besoin d'aide.
   Sinon vous pouvez aussi expérimenter, tester votre compréhension en modifiant un paramètre, etc.
   Si vous faites une erreur, ça tombe bien, on est là pour en faire et les gérer !
   (et oui vous pouvez m'appeler même si vous êtes en train de bidouiller !)
