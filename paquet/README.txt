SQL ASTEROIDES for the Apollo 7 Squale - version @VERSION@ (beta)

  sqlaster.rom   cartridge image, starts by itself
  sqlaster.wav   tape: type E at the monitor prompt "*", then play (1 min 30)
  sqlaster.imd   floppy disk, boots by itself; keeps the best scores and
                 your keys

Emulator (Phosquale, package "phosquale" of this repository):
  ./phosquale --rom libre -c sqlaster.rom
  ./phosquale --rom libre -t sqlaster.wav --turbo-tape      then type E
  ./phosquale --rom libre --disk sqlaster.imd

Keys:    left and right arrows to turn, up to thrust, space to fire, down for
         hyperspace, P to pause, Esc twice to give up. On the title screen,
         space starts the game and K changes the keys.
Goal:    destroy every rock. Large ones split in two, twice.

Tested in the emulator only, never on a real Squale.

Asteroids is a game by Atari (1979) and remains the property of its owners.
This clone has its own code. Program by Benedicte Marty (2026), from the
same author's AsteroNeo. Cover picture generated with Gemini (Google).
Licence: see LICENSE.txt and NOTICE.txt.
Sources: https://github.com/benedictemarty/SQLAsteroides
