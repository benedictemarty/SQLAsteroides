# Architecture

| Fichier | Contenu |
|---|---|
| `src/asteroides.asm` | le jeu : programme en C100, textes et tables en 4000 |
| `src/disquette.asm` | le même programme en fichier de disquette, `SQLASTER.CMD` |
| `paquet/` | fiche, notice et jaquette du catalogue Prophet (`make dist`) |
| `tools/formes.py` | traduit les tables d'AsteroNeo (`donnees/`) et l'air du titre |
| `tools/vues.sh` | copies d'écran dans `build/vues` |
| `tests/test_asteroides.c` | quinze suites, sur la machine entière |

`reference/asteroneo` est un clone de l'original, pour lecture : ni suivi par git, ni utilisé par la construction.

## D'AsteroNeo au Squale

| AsteroNeo (Neo6502) | SQLASTEROIDES (Squale) |
|---|---|
| C et 65C02, 6,25 MHz | assembleur 6809, 875 kHz |
| terrain de 320 x 240, coordonnées sur 16 bits, instances fantômes aux bords | 256 x 256 : une coordonnée est un octet, son débordement fait le tour ; l'écran cyclique de l'EF9365 replie les dessins |
| tracé XOR | pas de XOR : l'ancien dessin est retracé en noir, puis le nouveau |
| 30 pas par seconde | 25 : durées réduites d'autant, vitesses par pas gardées |
| générateur de sons à files de notes | AY-3-8910, trois voies, effets en tables |
| score binaire sur 16 bits, cinq chiffres | décimal, six chiffres |
| un titre, un jingle ; tableau en fin de partie, sans noms | logo et barème, tableau à initiales, démonstration |
| messages en anglais, monochrome | en français, un peu de couleur |

Autres différences voulues :

- une partie commence sur un terrain neuf, différent à chaque fois, et non avec les astéroïdes du titre ; l'appui qui la lance ne tire pas ;
- mourir dans l'hyperespace montre des débris ;
- Échap ramène au titre, il n'y a pas de système à qui rendre la main ;
- pause et abandon, que l'original n'a pas ; P et Échap ne peuvent pas servir à une action ;
- tableau et touches gardés sur la disquette ;
- la petite soucoupe vise par le plus court chemin, à travers les bords ;
- l'éclat d'un astéroïde dure deux pas à l'écran, mais disparaît si un autre éclate en même temps, comme dans l'original.

Gardés : six astéroïdes au plus, donc parfois moins de trois morceaux ; vagues de trois, quatre, puis cinq.

## Dessins

Un dessin est un décalage de départ, puis des vecteurs courts de l'EF9365, un octet chacun, trois points au plus, et un zéro. Le circuit garde la place de la plume : `trace` n'a que l'octet suivant à donner, en vingt-cinq cycles. `pose` retient ce qui est tracé (place et dessin) et n'efface que si cela change.

Effacer un objet troue ceux qu'il croise. Les objets sont retracés à chaque pas ; les textes sont retouchés par `soigne`, quelques caractères à la fois.

## Un pas de jeu

Deux images de 17 472 cycles. Première : les tracés, vaisseau et tirs d'abord, pendant le retour du faisceau. Seconde : touches et règles. `pouls`, appelé tout au long du pas, guette le début de chaque retour : il compte les images et fait avancer les sons. Il faut l'appeler au moins tous les 3 000 cycles.

Mesuré dans l'émulateur avec un joueur automatique : aucun pas en retard sur 5 766, ni dans le pire cas essayé (six gros astéroïdes, soucoupe, cinq tirs, débris). Le vaisseau manque à l'écran dans 41 images sur 6 809.

## Attente et démonstration

`titre`, `tit_n` et `titre_c` enchaînent dix secondes de titre, huit de tableau et trente de démonstration. L'air ne se joue qu'au premier titre. Le logo se retrace lettre par lettre, une par pas, et change de couleur à chaque tour.

La démonstration est une vraie partie : `demo` coupe les sons, laisse le tableau intact, et `robot` remplace les touches. Il vise l'objet le plus proche : le produit croisé donne le côté, le produit scalaire dit s'il est devant.

## Pause

`pause` arrête la boucle ; `fige` retient les sons, que `pouls` ferait avancer. L'abandon met `fini` : la suite est celle d'une partie perdue.

## Sauvegarde

`SQLASTER.DAT` est un fichier FLEX d'un secteur, au même format que celui de SQ GALAGA : lien et numéro (4 octets), marque `SQAST01 `, le tableau (30 octets) et les touches (5), qui se suivent en mémoire, puis une somme. `charge` le lit au lancement ; `sauve` l'écrit après les initiales ou le choix des touches, puis le relit. Seule l'entrée `jeu_d` met `surdisk` : par cartouche ou cassette, la disquette n'est jamais touchée.

- Le fichier est cherché par son nom avant chaque écriture, et sa marque vérifiée : une autre disquette ne peut pas être abîmée.
- Un secteur illisible ou une somme fausse sont ignorés au lancement ; la sauvegarde suivante récrit.
- Tout passe par le moniteur (SWI 11, 14, 15, 16), libre ou d'origine.

## Mémoire

| Adresses | Contenu |
|---|---|
| 0000-0186 | variables, mises à zéro au lancement |
| 0400-05FF | disquette : secteur du répertoire, secteur des scores |
| sous BF00 | la pile |
| 4000-4E9E | textes, formes, sons ; 28 Ko libres jusqu'à BDFF |
| C100-D58B | programme ; 2,6 Ko libres avant DFFF |

Sur cartouche, les deux morceaux se suivent : `depart.inc` copie le premier, `debut` le second. La cassette et la disquette les rangent elles-mêmes.

Les scores affichés, les noms de touches et la couleur des lignes du tableau s'écrivent dans les pages de texte du programme, en mémoire vive.

## Tests

`formes` (sommets comparés aux tables d'AsteroNeo), `regles` (physique comparée au calcul de l'original, tirs, vagues, hyperespace, manette), `chocs`, `soucoupe`, `fin` (tableau et initiales), `attente` (titre, tableau, démonstration), `touches`, `sons`, `traces` (aucun point oublié après 4 000 pas au hasard), `joueur` (cadence), `pause`, `cassette`, `disquette` et `origine` (sauvegarde et pannes, avec chaque moniteur), `sqdos`.
