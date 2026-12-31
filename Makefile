# SPDX-License-Identifier: EUPL-1.2
# make | make run | make run-cassette | make run-disquette | make -j8 tests
PHOSQUALE ?= ../Phosquale
CC ?= cc
PYTHON ?= python3
CFLAGS ?= -O2 -g
override CFLAGS += -std=c11 -D_DEFAULT_SOURCE -Wall -Wextra -I$(PHOSQUALE)/include -MMD -MP
B := build
# coeur de l'émulateur, compilé ici : rien n'est écrit dans le dossier de Phosquale, sauf son moniteur et ses caractères s'ils manquent
COEUR := systeme machine bootrom cpu/m6809 video/ef9365 audio/ay8910 io/pia6821 io/keyboard io/acia6850 storage/tape storage/disk storage/state io/net io/modem io/wifi io/picowifi/pont io/picowifi/at_modem io/printer io/png io/wd1770 debug/disasm debug/debug config ui/menu
COEURO := $(COEUR:%=$(B)/phosquale/%.o) $(B)/phosquale/moniteur.o $(B)/phosquale/charset.o
LIBS := $(B)/depart.inc $(B)/outils.inc $(B)/formes.inc
SUITES := formes regles chocs soucoupe fin attente pause touches sons traces joueur cassette disquette origine sqdos

.PHONY: all run run-cassette run-disquette tests $(SUITES:%=test_%)
all: $(B)/asteroides.rom $(B)/asteroides.wav $(B)/asteroides.imd
$(B)/%.inc: $(PHOSQUALE)/exemples/%.inc
	@mkdir -p $(B)
	cp $< $@
$(B)/formes.inc: tools/formes.py donnees/shapes.c donnees/ship_verts.c
	@mkdir -p $(B)
	$(PYTHON) $^ $@
$(B)/asmram: $(PHOSQUALE)/tools/asmram.c $(PHOSQUALE)/tools/asm6809.c
	@mkdir -p $(B)
	$(CC) -O2 -w -o $@ $<
$(B)/cassette: $(PHOSQUALE)/tools/cassette.c $(PHOSQUALE)/src/storage/tape.c
	@mkdir -p $(B)
	$(CC) $(CFLAGS) -o $@ $^ -lm
$(B)/disque: $(PHOSQUALE)/tools/disque.c
	@mkdir -p $(B)
	$(CC) -O2 -w -o $@ $<

# deux morceaux : le programme en C100, textes et tables en 4000 ; la cartouche les met bout à bout, la cassette les range elle-même
adr = $$(( 0x$$(awk '$$1 == "$(1)" { print $$2 }' $(B)/asteroides.sym) ))
$(B)/asteroides.rom: src/asteroides.asm $(LIBS) $(B)/asmram
	$(B)/asmram $< $(B)/asteroides.bin -r 0 DFFF -z programme C100 DFFF -z données 4000 BDFF -s $(B)/asteroides.sym -L $(B)/asteroides.lst
	tail -c +$$(( 0xC100 + 1 )) $(B)/asteroides.bin | head -c $$(( $(call adr,fin) - 0xC100 )) > $(B)/programme.bin
	tail -c +$$(( 0x4000 + 1 )) $(B)/asteroides.bin | head -c $$(( $(call adr,loin_fin) - 0x4000 )) > $(B)/donnees.bin
	cat $(B)/programme.bin $(B)/donnees.bin > $@
$(B)/asteroides.wav: $(B)/asteroides.rom $(B)/cassette
	$(B)/cassette creer $@ -l $$(awk '$$1 == "jeu" { print $$2 }' $(B)/asteroides.sym) $(B)/donnees.bin@4000 $(B)/programme.bin@C100

# la disquette démarre seule ; SQLASTER.CMD se lance aussi depuis un DOS
$(B)/amorce.bin: $(PHOSQUALE)/dos/amorce.asm $(PHOSQUALE)/dos/equ.inc $(B)/asmram
	$(B)/asmram $< $@ -r C100 C1FF -z amorce C100 C1FF
$(B)/SQLASTER.CMD: src/disquette.asm $(B)/asteroides.rom
	awk '$$1 == "jeu_d" { print "lance EQU $$" $$2 }' $(B)/asteroides.sym > $(B)/disquette.equ
	for n in programme donnees; do od -An -v -tx1 $(B)/$$n.bin | sed 's/ \(..\)/,$$\1/g; s/^,/        FCB /' > $(B)/$$n.fcb; done
	$(B)/asmram $< $@ -l 1000 -z programme 1000 3FFF -z données 4000 BDFF
$(B)/vierge.dat:
	@mkdir -p $(B)
	{ printf 'SQAST01 '; head -c 244 /dev/zero; } > $@
disquette = $(B)/disque creer $(1) -n SQLASTER -v 1 -s && $(B)/disque ajouter $(1) -b $(B)/SQLASTER.CMD SQLASTER.CMD && \
	$(B)/disque ajouter $(1) -b $(2) SQLASTER.DAT && $(B)/disque amorce $(1) $(B)/amorce.bin SQLASTER.CMD && $(B)/disque controler $(1)
$(B)/asteroides.imd: $(B)/SQLASTER.CMD $(B)/vierge.dat $(B)/amorce.bin $(B)/disque
	$(call disquette,$@,$(B)/vierge.dat)
# la disquette du joueur : refaite quand le jeu change, en reprenant ses scores et ses touches
disquettes/sqlaster.imd: $(B)/asteroides.imd
	@mkdir -p disquettes
	cp $(B)/vierge.dat $(B)/scores.dat
	if [ -f $@ ]; then $(B)/disque extraire $@ SQLASTER.DAT $(B)/scores.dat; fi
	$(call disquette,$(B)/nouvelle.imd,$(B)/scores.dat)
	mv $(B)/nouvelle.imd $@

run: $(B)/asteroides.rom
	$(PHOSQUALE)/phosquale --rom libre -c $< $(ARGS)
run-cassette: $(B)/asteroides.wav
	$(PHOSQUALE)/phosquale --rom libre -t $< --turbo-tape --type-keys e $(ARGS)
run-disquette: disquettes/sqlaster.imd
	$(PHOSQUALE)/phosquale --rom libre --disk $< $(ARGS)

$(PHOSQUALE)/build/moniteur.c $(PHOSQUALE)/build/charset.c:
	$(MAKE) -C $(PHOSQUALE) build/$(@F)
$(B)/phosquale/moniteur.o $(B)/phosquale/charset.o: $(B)/phosquale/%.o: $(PHOSQUALE)/build/%.c
	@mkdir -p $(@D)
	$(CC) $(CFLAGS) -c -o $@ $<
$(B)/phosquale/%.o: $(PHOSQUALE)/src/%.c
	@mkdir -p $(@D)
	$(CC) $(CFLAGS) -c -o $@ $<
$(B)/test_asteroides: tests/test_asteroides.c donnees/shapes.c donnees/ship_verts.c $(COEURO)
	$(CC) $(CFLAGS) -I$(PHOSQUALE)/tests -o $@ $^ -lm -lpthread
# parties indépendantes : make -j8 tests les lance ensemble
tests: $(SUITES:%=test_%)
$(SUITES:%=test_%): test_%: $(B)/test_asteroides all
	$< $* $(B)/asteroides
-include $(wildcard $(B)/*.d $(B)/phosquale/*.d $(B)/phosquale/*/*.d)

# dossier pour le catalogue Prophet, build/paquet/asteroides-squale, et sa jaquette
D := $(B)/paquet/asteroides-squale
dist: all
	mkdir -p $(D)
	for e in rom wav imd; do cp $(B)/asteroides.$$e $(D)/sqlaster.$$e; done
	cp LICENSE $(D)/LICENSE.txt && cp NOTICE.md $(D)/NOTICE.txt
	for f in README.txt desc.yaml; do sed "s/@VERSION@/$$(cat VERSION)/g;s/@DATE@/$$(date +%F)/" paquet/$$f > $(D)/$$f; done
	python3 paquet/couverture.py $(D).png "SQL ASTEROIDES" "Arcade shooter for the Squale" paquet/asteroides.jpg paquet/squale.png 10 200
test_paquet: dist
	sh tests/test_paquet.sh $(PHOSQUALE)/phosquale $(D)
.PHONY: dist test_paquet
