# 0001 : réécriture en assembleur

2026-12-31, acceptée.

**Contexte.** AsteroNeo est écrit en C pour cc65 et délègue ses tracés au RP2040. Le Squale a un 6809 à 875 kHz, sept fois moins rapide en fréquence, et un EF9365 qui trace seul des vecteurs. Aucun compilateur C pour 6809 n'est installé ; Phosquale fournit un assembleur et des sous-programmes éprouvés.

**Décision.** Réécrire le jeu en assembleur 6809, règle par règle, et reprendre les données (formes, angles) par un traducteur plutôt qu'à la main.

**Conséquences.** Le jeu tient en 7 Ko et la cadence de 25 pas par seconde. Les corrections d'AsteroNeo ne se reprennent pas automatiquement : les tests comparent formes et physique à l'original.
