#!/bin/sh
# vues.sh : copies d'écran agrandies dans build/vues ; arguments : NOM IMAGES [options de phosquale]
n=$1; f=$2; shift 2
mkdir -p build/vues
"${PHOSQUALE:-../Phosquale}/phosquale" --rom libre -c build/asteroides.rom -n -f "$f" --no-config --screenshot "build/vues/$n.ppm" "$@" &&
convert "build/vues/$n.ppm" -scale 200% "build/vues/$n.png"
