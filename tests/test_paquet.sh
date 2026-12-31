#!/bin/sh
# Paquet du catalogue (make dist) : fiche remplie, et la cartouche, la cassette et la disquette du paquet lancent le jeu
P=$1; D=$2; T=$D/../essai; mkdir -p "$T"; F=0
rate() { echo "ÉCHEC paquet : $1"; F=1; }
grep -l '@' "$D/desc.yaml" "$D/README.txt" && rate "champ non rempli"
grep -q '^platform: squale$' "$D/desc.yaml" || rate "plateforme"
for f in LICENSE.txt NOTICE.txt README.txt desc.yaml sqlaster.rom sqlaster.wav sqlaster.imd; do [ -s "$D/$f" ] || rate "$f absent"; done
cp "$D/sqlaster.imd" "$T/"
image() { n=$1; f=$2; shift 2; "$P" --no-config -n -f "$f" --rom libre "$@" --screenshot "$T/$n.ppm" >/dev/null 2>&1; }
image titre 5200 -t "$D/sqlaster.wav" --type-keys E &
image disque 1500 --disk "$T/sqlaster.imd" &
image cartouche 300 -c "$D/sqlaster.rom" &
image vide 400 &
wait
for f in titre disque cartouche; do python3 -I -c "
import sys
b, v = (open(f, 'rb').read()[-196608:] for f in sys.argv[1:])
sys.exit(0 if b != v and len({b[i:i+3] for i in range(0, len(b), 3)}) >= 4 else 1)" "$T/$f.ppm" "$T/vide.ppm" || rate "le jeu ne démarre pas ($f)"; done
[ $F = 0 ] && echo "paquet : OK"
exit $F
