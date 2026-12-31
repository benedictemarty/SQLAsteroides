# SQLASTEROIDES

[AsteroNeo](https://github.com/benedictemarty/asteroneo) (Neo6502) porté sur le Squale d'Apollo 7 (6809, 1984). AsteroNeo vient lui-même d'[Astéroric](https://github.com/benedictemarty/oric-asteroids) (Oric-1), clone d'étude d'*Asteroids* (Atari, 1979).

![Titre, tableau des scores, démonstration et saisie des initiales](docs/ecrans.png)

**Version 0.2.0.** Essayé dans l'émulateur Phosquale, **jamais sur un vrai Squale**.

⚠️ Avertissement : ce programme est un programme généré par Claude Code sous la supervision d'un être humain : il a été utilisé pour améliorer, développer, rendre compatible ou traduire ce logiciel.

## Construire et lancer

Il faut `gcc`, `make`, `python3` et le dossier [Phosquale](https://github.com/benedictemarty/Phosquale), construit, à côté de celui-ci (sinon `make PHOSQUALE=chemin`).

```bash
make                # build/asteroides.rom (cartouche), .wav (cassette) et .imd (disquette)
make run            # par la cartouche
make run-cassette   # par la cassette
make run-disquette  # par la disquette, qui démarre seule
make -j8 tests
```

Depuis SQDOS : copier `SQLASTER.CMD` sur la disquette du système, puis taper `SQLASTER`.

## Jouer

| Touche | Manette 1 | Action |
|---|---|---|
| ← → | gauche, droite | tourner |
| ↑ | avant | pousser |
| Espace | bouton | tirer ; jouer, rejouer |
| ↓ | arrière | hyperespace : saut au hasard, mortel une fois sur quatre |
| K, au titre | | choisir les cinq touches (Échap : ne rien changer) |
| Échap, après la partie | | revenir au titre |

Gros astéroïde : 20 points ; moyen : 50 ; petit : 100 ; grande soucoupe : 200 ; petite : 1 000. Un vaisseau de plus tous les 10 000 points. Sans jouer, l'attente enchaîne le titre, le « Hall of Fame » et une démonstration muette, en boucle ; espace lance une partie à tout moment. Un des cinq meilleurs scores ? Gauche et droite choisissent vos trois initiales, tir les valide.

Les touches choisies et le tableau sont perdus à l'extinction, comme dans AsteroNeo.

## Documentation

[Architecture et différences avec AsteroNeo](docs/ARCHITECTURE.md) · [Plan agile](docs/AGILE_PLAN.md) · Décision : [réécriture en assembleur](docs/adr/0001-reecriture-en-assembleur.md)

## Licence

EUPL-1.2, © bmarty, sauf la logique et les formes dérivées d'*Asteroids* : voir [NOTICE.md](NOTICE.md). L'assembleur, `depart.inc`, `outils.inc` et le coeur d'émulation des tests viennent de Phosquale ; ils sont lus dans son dossier.
