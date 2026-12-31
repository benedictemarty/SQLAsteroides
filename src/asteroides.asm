; SPDX-License-Identifier: EUPL-1.2
; SQLASTEROIDES : AsteroNeo (Neo6502) porté sur le Squale d'Apollo 7 (6809, EF9365, AY-3-8910, 1984).
; Terrain de 256 x 256 qui se referme sur lui-même : une coordonnée tient dans un octet et son débordement fait le tour,
; l'écran cyclique de l'EF9365 coupe et replie les dessins. Un pas de jeu toutes les deux images, 25 par seconde.

; ---------- réglages : durées en pas de jeu ----------
NAST    EQU 6                   ; astéroïdes au plus
NOBU    EQU 4                   ; torpilles du joueur ; la suivante est celle de la soucoupe
NDEB    EQU 6                   ; débris d'un vaisseau
NTOP    EQU 5
TOBU    EQU 15                  ; vie d'une torpille
TOBS    EQU 30                  ; vie d'un tir de soucoupe
VSOU    EQU 4                   ; vitesse de ce tir
TCAD    EQU 2                   ; entre deux torpilles
THYP    EQU 35                  ; entre deux sauts
TCLI    EQU 20                  ; clignotement, invincible
TDEB    EQU 40                  ; débris du vaisseau
TINV    EQU TDEB+TCLI
TPAU    EQU 33                  ; pas de soucoupe après un astéroïde touché
TSOU    EQU 120                 ; entre deux soucoupes
TSOU1   EQU 255                 ; avant la première
TTIR    EQU 35
TDER    EQU 20                  ; entre deux changements de hauteur
YSB     EQU 30                  ; hauteurs de vol de la soucoupe
YSH     EQU 225
VMAX    EQU 2048                ; vitesse du vaisseau, en 256e de point
VAMAX   EQU 576                 ; vitesses des fragments
VAMIN   EQU 128
TFIN1   EQU 40                  ; fin de partie : message, puis tableau
TFIN2   EQU 165
YHUD    EQU 247
L_TOP   EQU 6                   ; tableau : score sur trois octets, trois initiales
TTITRE  EQU 250                 ; attente : titre, tableau, démonstration
TTABLE  EQU 200
TDEMO   EQU 750
NLOGO   EQU 13                  ; lettres du logo
YLOGO   EQU 192
YBAR    EQU 142                 ; barème du titre
L_LIG   EQU 19                  ; octets d'une ligne de sa page

; un objet : présent, place et vitesse en 256e de point (le poids fort est le point), ce qui est tracé
A_ACT   EQU 0
A_X     EQU 1
A_Y     EQU 3
A_VX    EQU 5
A_VY    EQU 7
A_TAI   EQU 9                   ; 0 petit, 1 moyen, 2 gros
A_FOR   EQU 10
A_O     EQU 11                  ; tracé : x, y, dessin (0 : rien)
A_L     EQU 15
; une torpille, un débris : vie, place, vitesse, tracé
B_T     EQU 0
B_X     EQU 1
B_Y     EQU 2
B_VX    EQU 3
B_VY    EQU 4
B_O     EQU 5
B_L     EQU 9
; une page de texte affichée : page, ligne et caractère à retoucher, sa colonne
P_P     EQU 0
P_E     EQU 2
P_C     EQU 4
P_X     EQU 6
P_L     EQU 7

K_G     EQU 1                   ; touches lues par « lire »
K_D     EQU 2
K_P     EQU 4
K_T     EQU 8
K_H     EQU 16
K_E     EQU 32
K_U     EQU 64                  ; pause
C_ECHAP EQU 10                  ; codes de touches : 8 x ligne + colonne
C_K     EQU 45
C_P     EQU 48
DREP    EQU $0400               ; disquette : secteur du répertoire, secteur des scores
DSEC    EQU $0500
LGARDE  EQU NTOP*L_TOP+5        ; octets gardés : tableau et touches

; ---------- variables ----------
        ORG 0
images  RMB 1                   ; images passées, comptées par « pouls »
vbl     RMB 1
cible   RMB 1
retards RMB 2                   ; mesure : pas finis en retard, pas joués
pas     RMB 2
hasard  RMB 1
graine  RMB 1
touche  RMB 1
tk_s    RMB 5
score   RMB 3
top     RMB NTOP*L_TOP          ; « top » et « tk » se suivent : ils se gardent ensemble
tk      RMB 5                   ; codes : gauche, droite, poussée, tir, hyperespace
surdisk RMB 1                   ; non nul : lancé d'une disquette, scores et touches s'y gardent
rate    RMB 1                   ; non nul : la dernière sauvegarde a échoué
dis_ps  RMB 2                   ; piste et secteur du fichier
fige    RMB 1                   ; pause : les sons n'avancent plus
vies    RMB 1
vies_v  RMB 1                   ; vies affichées
fini    RMB 1
fin_t   RMB 1
fin_a   RMB 1                   ; touches encore tenues depuis la fin
demo    RMB 1                   ; non nul : démonstration, muette
demo_t  RMB 2
tit_p   RMB 1                   ; attente : 0 titre, 1 tableau ; pas restants ; lettre du logo, sa couleur, dessin du barème
tit_t   RMB 1
log_n   RMB 1
log_c   RMB 1
bar_n   RMB 1
sai_n   RMB 1                   ; saisie : initiales restantes, leur place, répétition
sai_p   RMB 2
sai_t   RMB 1
bonus   RMB 1                   ; vaisseau gagné, à annoncer
vague   RMB 1
parvag  RMB 1
vite    RMB 1                   ; ScrSpeedup de la borne
pause_s RMB 1
sou_t   RMB 1                   ; soucoupe : avant la suivante, avant son tir, avant sa dérive
sou_f   RMB 1
sou_d   RMB 1
sou_k   RMB 1                   ; 0 grande, 1 petite
sou_vx  RMB 1
sou_vy  RMB 1
angle   RMB 1
invinc  RMB 1
cad     RMB 1
hyp_c   RMB 1
hyp_a   RMB 1
flamme  RMB 1
bat_t   RMB 1                   ; battement
bat_n   RMB 1
clign   RMB 1
ecl_t   RMB 1                   ; éclats d'un astéroïde : vie, place, tracé
ecl_x   RMB 2
ecl_o   RMB 4
fla_o   RMB 4
coul    RMB 1
pos_xy  RMB 2
pos_l   RMB 2
cx      RMB 1
cy      RMB 1
ray     RMB 1
n1      RMB 1
n2      RMB 1
n3      RMB 1
masque  RMB 1
fx      RMB 2
fy      RMB 2
fvx     RMB 2
fvy     RMB 2
ptr     RMB 2
nouv    RMB 7
pag_c   RMB 1
soi_n   RMB 1
maj_p   RMB 2
melange RMB 1
voix    RMB 9                   ; trois voies : suite de l'effet, images restantes
sou_s   RMB 2                   ; son de la soucoupe, repris tant qu'elle vole
page1   RMB P_L
page2   RMB P_L
page3   RMB P_L
vais    RMB A_L
souc    RMB A_L
asts    RMB NAST*A_L
obus_t  RMB (NOBU+1)*B_L
deb_t   RMB NDEB*B_L
var_fin

        INCLUDE "../build/depart.inc"

; la cartouche commence ici et recopie le second morceau, qui suit le premier
debut   LDX #loin
deb_l0  LDA CARTE
        STA ,X+
        CMPX #loin_fin
        BNE deb_l0
; la cassette, qui range elle-même le programme, commence ici
jeu     CLRB
        BRA jeu_0
; et la disquette ici
jeu_d   LDB #1
jeu_0   ORCC #$50
        CLRA
        TFR A,DP
        LDS #$BF00
        LDX #0
jeu_v   CLR ,X+
        CMPX #var_fin
        BNE jeu_v
        STB surdisk
        LDX #defaut             ; tableau et touches
        LDU #top
        LDB #LGARDE
        JSR recopie
        JSR charge
        LDA #$42
        STA graine
        JSR prepare
        LDA #$0B                ; écran cyclique
        STA CTRL1

; ---------- titre ----------
titre   JSR muet
        CLR tit_p
        JSR ecran
        LDX #air_a
        LDY #voix
        JSR effet
        LDX #air_b
        LDY #voix+3
        JSR effet
        BRA tit_d
; suite de l'attente, sans l'air : tableau, démonstration, titre
tit_n   LDA tit_p
        LBNE demarre
        INC tit_p
        BRA tit_e
titre_c JSR muet
        CLR tit_p
tit_e   JSR ecran
tit_d   LDA #$FF                ; un tir encore tenu ne compte pas
        STA n3
        JSR synchro
tit_l   JSR lire
        INC graine
        LDB n3
        LDA touche
        ANDA #K_T
        STA n3
        BEQ tit_1
        TSTB
        LBEQ partie
tit_1   LDA #C_K
        JSR appuyee
        BEQ tit_2
        JSR reglage
        BRA titre
tit_2   DEC tit_t
        BEQ tit_n
        JSR ast_bouge
        JSR ast_trace
        INC clign
        LDA clign
        ANDA #15
        BNE tit_4
        LDY #page2
        LDX P_P,Y
        BEQ tit_3
        JSR cache
        BRA tit_4
tit_3   LDX #p_jouer
        JSR montre
tit_4   LDY #page1
        LDB #6
        JSR soigne
        JSR pouls
        LDY #page2
        LDB #2
        JSR soigne
        JSR pouls
        TST tit_p
        BNE tit_5
        JSR logo
        JSR bareme
tit_5   JSR attends
        BRA tit_l

; terrain et textes de la page d'attente
ecran   CLR demo
        JSR table_vide
        LDA graine
        JSR ast_init
        JSR ast_vague
        CLR clign
        TST tit_p
        BNE ecr_t
        LDA #TTITRE
        STA tit_t
        CLR log_n
        CLR log_c
        CLR bar_n
        LDB #NLOGO
ecr_g   PSHS B
        BSR logo
        JSR bareme
        JSR pouls
        PULS B
        DECB
        BNE ecr_g
        LDX #p_titre
        BRA ecr_m
ecr_t   LDA #TTABLE
        STA tit_t
        JSR tableau
        LDX #p_top
ecr_m   LDY #page1
        JSR montre
        LDY #page2
        LDX #p_jouer
        JMP montre

; une lettre du logo par pas : ombre, puis deux traits côte à côte ; la couleur change à chaque tour et balaie le mot
logo    LDB log_n
        ASLB
        LDX #log_l
        ABX
        LDX ,X
        STX ptr
        LDA log_n
        LDB #19
        MUL
        ADDB #8
        STB cx
        LDA #BLEU
        JSR encre
        LDA cx
        ADDA #2
        LDB #YLOGO-2
        JSR trace
        JSR pouls
        LDB log_c
        LDX #log_k
        LDA B,X
        JSR encre
        LDX ptr
        LDA cx
        LDB #YLOGO
        JSR trace
        LDB log_c               ; attend la fin du trait, garde la couleur
        LDX #log_k
        LDA B,X
        JSR encre
        LDX ptr
        LDA cx
        INCA
        LDB #YLOGO
        JSR trace
        INC log_n
        LDA log_n
        CMPA #NLOGO
        BNE log_r
        CLR log_n
        LDA log_c
        INCA
        ANDA #3
        STA log_c
log_r   RTS

; un dessin du barème par pas
bareme  LDB bar_n
        ASLB
        ASLB
        LDX #bar_l
        ABX
        LDA ,X
        JSR encre
        LDA 1,X
        LDB #YBAR
        LDX 2,X
        JSR trace
        LDA bar_n
        INCA
        CMPA #5
        BNE bar_1
        CLRA
bar_1   STA bar_n
        RTS

; ---------- partie ----------
; la démonstration est une partie muette, jouée par « robot »
demarre LDX #TDEMO
        STX demo_t
        LDA #1
        BRA par_d
partie  CLRA
par_d   PSHS A
        JSR muet
        JSR table_vide
        PULS A
        STA demo
        LDA graine
        JSR ast_init
        JSR ast_vague
        LDD #0
        STD score
        STA score+2
        STA fini
        STA fin_t
        STA fin_a
        STA sai_n
        STA bonus
        STA vies_v
        STA invinc
        STA cad
        STA hyp_c
        STA hyp_a
        STA sou_f
        STD retards
        STD pas
        LDA #8                  ; l'appui qui lance la partie ne tire pas
        STA cad
        LDA #3
        STA vies
        LDA #TSOU1
        STA sou_t
        LDA #26
        STA bat_t
        JSR vai_pose
        CLR invinc
        LDX #z_score            ; la page garde les chiffres de la partie d'avant
        LDU #h_score
        LDB #6
        JSR recopie
        LDX #z_score
        LDU #h_vague
        LDB #2
        JSR recopie
        LDY #page1
        LDX #p_hud
        JSR montre
        TST demo
        BEQ par_s
        LDY #page2
        LDX #p_demo
        JSR montre
        LDY #page3
        LDX #p_jouer
        JSR montre
par_s   JSR synchro

; première image du pas : les tracés, vaisseau et tirs d'abord, pendant que le faisceau est hors de l'écran ; seconde image : les touches et les règles
boucle  JSR vai_trace
        JSR obus_trace
        JSR sou_trace
        JSR pouls
        JSR ast_trace
        JSR deb_trace
        JSR affiche
        JSR pouls
        LDY #page1
        LDB #2
        JSR soigne
        LDY #page2
        LDB #3
        JSR soigne
        LDY #page3
        LDB #1
        JSR soigne
bou_a   JSR pouls
        LDA images
        SUBA cible
        CMPA #1
        BMI bou_a
        JSR lire
        TST demo
        BEQ bou_n
        LDA touche              ; démonstration : tir pour jouer, Échap pour le titre
        BITA #K_T
        BEQ bou_d
        JMP partie
bou_d   BITA #K_E
        BNE bou_t
        LDX demo_t
        LEAX -1,X
        STX demo_t
        BEQ bou_c
        LDA fin_t
        CMPA #TFIN1
        BLO bou_o
bou_c   JMP titre_c
bou_o   JSR robot
        BRA bou_j
bou_n   TST fini
        BEQ bou_p
        JSR fin_suite
        TSTA
        BEQ bou_1
        BMI bou_t
        JMP partie
bou_t   JMP titre
bou_p   LDA touche
        BITA #K_U+K_E
        BEQ bou_j
        JSR pause
        CLR touche
bou_j   TST fini
        BNE bou_1
        LDA touche
        BITA #K_T
        BEQ bou_1
        JSR tire
bou_1   JSR obus_bouge
        JSR deb_bouge
        JSR ast_bouge
        JSR chocs_tirs
        JSR pouls
        JSR choc_tir_s
        JSR soucoupe
        JSR pouls
        TST fini
        BNE bou_2
        JSR pilote
        JSR chocs_vai
bou_2   TST invinc
        BEQ bou_3
        DEC invinc
bou_3   JSR ast_reste
        TSTB
        BNE bou_4
        JSR ast_vague
bou_4   JSR battement
        JSR annonce
        JSR fin_debut
        JSR attends
        JMP boucle

; ---------- pause ----------
; P reprend ; Échap abandonne : la partie finit, le score compte
pause   INC fige
        JSR silence
        LDY #page2
        LDX #p_pause
        JSR montre
        BSR pau_r
pau_l   JSR attends
        JSR lire
        LDA touche
        ANDA #K_U+K_E
        BEQ pau_l
        PSHS A
        BSR pau_r
        LDY #page2
        JSR cache
        CLR fige
        LDA #7
        LDB melange
        JSR son
        PULS A
        BITA #K_E
        BEQ pau_f
        INC fini
        CLR vies
pau_f   JMP synchro
pau_r   JSR attends             ; attend que les deux touches soient relâchées
        JSR lire
        LDA touche
        ANDA #K_U+K_E
        BNE pau_r
        RTS

; ---------- scores et touches sur disquette ----------
; SQLASTER.DAT tient en un secteur : lien et numéro (4 octets), dis_sig, le tableau et les touches, une somme.
; Appels du moniteur, A = piste, B = secteur, X = mémoire : SWI 14 lit, 15 écrit, 16 relit ; 11 change de densité. BEQ ensuite : réussi.

; au lancement : ce que la disquette garde, si c'est bon
charge  TST surdisk
        BEQ cha_r
        JSR dis_ou
        BNE cha_r
        JSR dis_lit
        BNE cha_r
        JSR dis_bon
        BNE cha_r
        JSR somme
        CMPA ,X
        BNE cha_r
        LDX #DSEC+12
        LDU #top
        LDB #LGARDE
        JMP recopie
cha_r   RTS

; après les initiales, ou le choix des touches. Le fichier est cherché à chaque fois : la disquette a pu changer
sauve   TST surdisk
        BEQ cha_r
        PSHS X,Y,U
        JSR muet
        CLR rate
        CLRA
        LDX #p_sauve
        JSR ecrit
        JSR attente
        JSR dis_ou
        BNE sau_e
        JSR dis_lit
        BNE sau_n               ; secteur abîmé, par une coupure par exemple : récrit
        BSR dis_bon
        BNE sau_e               ; le fichier d'un autre programme : on n'y touche pas
sau_n   LDX #DSEC
        LDD #0
sau_z   STD ,X++
        CMPX #DSEC+256
        BNE sau_z
        INC DSEC+3
        LDX #dis_sig
        LDU #DSEC+4
        LDB #8
        JSR recopie
        LDX #top
        LDB #LGARDE
        JSR recopie
        BSR somme
        STA ,X
        LDD dis_ps
        LDX #DSEC
        SWI
        FCB $15
        BNE sau_e
        SWI
        FCB $16
        BEQ sau_f
sau_e   INC rate
        LDX #p_rate
        CLRA
        JSR ecrit
        LDB #120
sau_t   JSR trame
        DECB
        BNE sau_t
        LDA #NOIR
        LDX #p_rate
        JSR ecrit
sau_f   LDA #NOIR
        LDX #p_sauve
        JSR ecrit
        LDA #$0B                ; écran cyclique, si le moniteur y a touché
        STA CTRL1
        JSR synchro
        PULS X,Y,U,PC

; A = somme de ce que DSEC garde, X = l'octet qui la suit ; jamais juste sur un secteur de zéros
somme   LDX #DSEC+12
        LDA #$A5
som_l   ADDA ,X+
        CMPX #DSEC+12+LGARDE
        BNE som_l
        RTS
; BEQ ensuite : DSEC porte bien la marque du jeu
dis_bon LDX #DSEC+4
        LDU #dis_sig
bon_l   LDA ,U+
        CMPA ,X+
        BNE bon_r
        CMPX #DSEC+12
        BNE bon_l
bon_r   RTS
; lit DSEC, dans une densité puis dans l'autre ; après deux échecs, la densité est celle d'avant
dis_lit BSR lit_1
        BEQ bon_r
        BSR densite
        BSR lit_1
        BEQ bon_r
        BSR densite
        LDA #1
        RTS
lit_1   LDD dis_ps
        LDX #DSEC
        SWI
        FCB $14
        RTS
densite CLRA
        CLRB
        SWI
        FCB $11
        RTS
; cherche SQLASTER.DAT au répertoire ; BEQ ensuite : trouvé, dis_ps = sa place
dis_ou  LDD #5                  ; piste 0, secteur 5
        LDY #64                 ; secteurs au plus : un répertoire abîmé peut boucler
ou_s    LDX #DREP
        SWI
        FCB $14
        BNE ou_r
        LDX #DREP+16
ou_f    LDA ,X
        BEQ ou_n
        PSHS X
        LDU #dis_nom
ou_c    LDA ,U+
        CMPA ,X+
        BNE ou_a
        CMPU #dis_nom+11
        BNE ou_c
        PULS X
        LDD 17,X
        CMPD #1                 ; un seul secteur, sinon ce n'est pas le nôtre
        BNE ou_r
        LDD 13,X
        STD dis_ps
        CLRA
ou_r    RTS
ou_a    PULS X
        LEAX 24,X
        CMPX #DREP+256
        BNE ou_f
        LEAY -1,Y
        BEQ ou_n
        LDD DREP
        BNE ou_s
ou_n    LDA #1
        RTS

; ---------- joueur de la démonstration ----------
; tourne vers l'objet le plus proche, tire quand il est dans l'axe, pousse de temps en temps ; écrit dans « touche »
robot   CLR touche
        LDX #asts
        LDA #255
        STA n1
rob_l   TST A_ACT,X
        BEQ rob_1
        BSR rob_v
rob_1   LEAX A_L,X
        CMPX #asts+NAST*A_L
        BNE rob_l
        LDX #souc
        TST A_ACT,X
        BEQ rob_2
        BSR rob_v
rob_2   LDX #pousse
        LDB angle
        ASLB
        ABX
        LDA ,X                  ; produit croisé : de quel côté est la cible
        LDB n3
        BSR fois
        STD fx
        LDA 1,X
        LDB n2
        BSR fois
        STD fy
        LDD fx
        SUBD fy
        STD fx
        LDA ,X                  ; produit scalaire : devant ou derrière
        LDB n2
        BSR fois
        STD fy
        LDA 1,X
        LDB n3
        BSR fois
        ADDD fy
        BMI rob_d
        LDD fx
        CMPD #45
        BGT rob_g
        CMPD #-45
        BLT rob_d
        LDA pas+1               ; dans l'axe
        BITA #3
        BNE rob_p
        LDA #K_T
        STA touche
        BRA rob_p
rob_g   LDA #K_G
        STA touche
        BRA rob_p
rob_d   LDA #K_D
        STA touche
rob_p   LDA pas+1
        ANDA #127
        CMPA #7
        BHS rob_r
        LDA touche
        ORA #K_P
        STA touche
rob_r   RTS
; X = objet : plus près que n1 ? retient alors son écart dans n2, n3
rob_v   LDA A_X,X
        SUBA vais+A_X
        STA cx
        BPL rov_1
        NEGA
rov_1   STA ray
        LDA A_Y,X
        SUBA vais+A_Y
        STA cy
        BPL rov_2
        NEGA
rov_2   ADDA ray
        BCS rob_r
        CMPA n1
        BHS rob_r
        STA n1
        LDD cx
        STD n2
        RTS
; D = A x B, signés
fois    STD pos_xy
        MUL
        TST pos_xy
        BPL foi_1
        SUBA pos_xy+1
foi_1   TST pos_xy+1
        BPL foi_2
        SUBA pos_xy
foi_2   RTS

; ---------- vaisseau ----------
; au centre, arrêté, invincible le temps des débris et du clignotement
vai_pose LDD #$8000
        STD vais+A_X
        STD vais+A_Y
        LDD #0
        STD vais+A_VX
        STD vais+A_VY
        STA angle
        LDA #TINV
        STA invinc
        RTS

pilote  LDA touche
        BITA #K_G
        BEQ pil_1
        DEC angle
pil_1   BITA #K_D
        BEQ pil_2
        INC angle
pil_2   LDB angle
        ANDB #31
        STB angle
        BITA #K_P
        BEQ pil_3
        LDX #pousse             ; poussée : 64 fois le vecteur
        ASLB
        ABX
        LDA ,X
        JSR fois64
        ADDD vais+A_VX
        STD vais+A_VX
        LDA 1,X
        JSR fois64
        ADDD vais+A_VY
        STD vais+A_VY
        LDX voix
        BNE pil_3
        LDX #s_pousse
        JSR bruit
pil_3   LDA hyp_c
        BEQ pil_4
        DEC hyp_c
pil_4   LDA touche              ; hyperespace, au moment de l'appui
        ANDA #K_H
        LDB hyp_a
        STA hyp_a
        BEQ pil_5
        TSTB
        BNE pil_5
        TST hyp_c
        BNE pil_5
        LDA #THYP
        STA hyp_c
        JSR hyper
pil_5   LDX #vais+A_VX
        BSR freine
        LDX #vais+A_VY
        BSR freine
        LDX #vais
; X = objet : avance de sa vitesse
avance  LDD A_X,X
        ADDD A_VX,X
        STD A_X,X
        LDD A_Y,X
        ADDD A_VY,X
        STD A_Y,X
        RTS
; frottement : un seizième de moins, puis vitesse limitée
freine  LDD ,X
        ASRA
        RORB
        ASRA
        RORB
        ASRA
        RORB
        ASRA
        RORB
        STD fvx
        LDD ,X
        SUBD fvx
        CMPD #VMAX
        BLE fre_1
        LDD #VMAX
fre_1   CMPD #-VMAX
        BGE fre_2
        LDD #-VMAX
fre_2   STD ,X
        RTS
; D = A x 64, signé
fois64  CLRB
        ASRA
        RORB
        ASRA
        RORB
        RTS

hyper   LDX #s_hyper
        JSR bruit
        JSR rng
        CMPA #64                ; une fois sur quatre, le saut est mortel
        BLO vai_perd
        BSR hyp_n
        STA vais+A_X
        BSR hyp_n
        STA vais+A_Y
        CLR vais+A_X+1
        CLR vais+A_Y+1
        LDD #0
        STD vais+A_VX
        STD vais+A_VY
        LDA #TCLI
        STA invinc
        RTS
hyp_n   JSR rng                 ; 20 à 235
        CMPA #216
        BLO hyp_1
        SUBA #216
hyp_1   ADDA #20
        RTS

; vaisseau perdu
vai_perd LDA vais+A_X
        LDB vais+A_Y
        JSR deb_part
        LDX #s_gros
        JSR bruit
        TST vies
        BEQ vai_f
        DEC vies
        BNE vai_r
vai_f   INC fini
vai_r   JMP vai_pose

vai_trace LDY #vais+A_O
        LDX #0
        TST fini
        BNE vtr_1
        LDA invinc
        BEQ vtr_v
        CMPA #TCLI
        BHI vtr_1
        BITA #2
        BEQ vtr_1
vtr_v   LDB angle
        ASLB
        LDX #vai_l
        ABX
        LDX ,X
vtr_1   PSHS X
        LDA #CYAN
        STA coul
        LDA vais+A_X
        LDB vais+A_Y
        JSR pose
        PULS X                  ; flamme : un pas sur deux, si le vaisseau se voit
        CMPX #0
        BEQ vtr_2
        LDX #0
        LDA touche
        BITA #K_P
        BEQ vtr_2
        COM flamme
        BEQ vtr_2
        LDB angle
        ASLB
        LDX #fla_l
        ABX
        LDX ,X
vtr_2   LDY #fla_o
        LDA #ROUGE
        STA coul
        LDA vais+A_X
        LDB vais+A_Y
        JMP pose

; ---------- torpilles ----------
tire    TST cad
        BNE tir_r
        LDX #obus_t
tir_l   TST B_T,X
        BEQ tir_1
        LEAX B_L,X
        CMPX #obus_t+NOBU*B_L
        BNE tir_l
tir_r   RTS
tir_1   LDA #TOBU
        STA B_T,X
        LDA #TCAD
        STA cad
        LDA vais+A_X
        LDB vais+A_Y
        STD B_X,X
        LDU #pousse
        LDB angle
        ASLB
        LEAU B,U
        LDD ,U
        ASLA
        ASLB
        STD B_VX,X
        LDX #s_tir
        JMP bruit

obus_bouge LDA cad
        BEQ obb_1
        DEC cad
obb_1   LDX #obus_t
obb_l   LDA B_T,X
        BEQ obb_2
        DEC B_T,X
        LDD B_X,X
        ADDA B_VX,X
        ADDB B_VY,X
        STD B_X,X
obb_2   LEAX B_L,X
        CMPX #obus_t+(NOBU+1)*B_L
        BNE obb_l
        RTS

obus_trace LDU #obus_t
        LDA #JAUNE
        STA coul
obt_l   CMPU #obus_t+NOBU*B_L
        BNE obt_1
        LDA #ROSE
        STA coul
obt_1   LDX #0
        TST B_T,U
        BEQ obt_2
        LDX #obus
obt_2   LEAY B_O,U
        LDD B_X,U
        JSR pose
        LEAU B_L,U
        CMPU #obus_t+(NOBU+1)*B_L
        BNE obt_l
        RTS

; ---------- astéroïdes ----------
; A = graine du hasard
ast_init TSTA
        BNE asi_1
        LDA #$42
asi_1   STA hasard
        CLR vague
        CLR parvag
        CLR pause_s
        LDA #5
        STA vite
        RTS

; nouvelle vague : trois gros, puis quatre, puis cinq, venus des bords
ast_vague LDA parvag
        BNE asv_1
        LDA #2
        BRA asv_2
asv_1   LDB vite
        CMPB #11
        BHS asv_2
        INC vite
asv_2   INCA
        CMPA #5
        BLS asv_3
        LDA #5
asv_3   STA parvag
        STA n1
        LDA vague
        CMPA #99
        BHS asv_4
        INC vague
asv_4   LDX #asts
asv_l   LDA #1
        STA A_ACT,X
        INCA
        STA A_TAI,X
        BSR rng
        LSRA
        LSRA
        LSRA
        ANDA #3
        STA A_FOR,X
        BSR rng
        TFR A,B
        BSR rng
        BITB #1
        BEQ asv_h
        CMPA #200               ; bord gauche ou droit
        BLO asv_5
        SUBA #200
asv_5   ADDA #30
        STA A_Y,X
        LDA #16
        BITB #2
        BNE asv_6
        LDA #236
asv_6   STA A_X,X
        BRA asv_7
asv_h   STA A_X,X               ; en haut ou en bas
        LDA #232
        BITB #2
        BNE asv_8
        LDA #24
asv_8   STA A_Y,X
asv_7   CLR A_X+1,X
        CLR A_Y+1,X
        BSR rng
        STA n2
        BSR lance
        STD A_VX,X
        BSR lance
        STD A_VY,X
        LEAX A_L,X
        DEC n1
        BNE asv_l
        RTS
; vitesse de départ d'après deux bits de n2 : sens, et 96 ou 192
lance   LSR n2
        ROLB                    ; sens, gardé dans B
        LSR n2
        BCS lan_1
        LDA #96
        BRA lan_2
lan_1   LDA #192
lan_2   LSRB
        TFR A,B
        LDA #0                  ; garde la retenue
        BCS lan_r
        COMA
        NEGB
lan_r   RTS

; hasard de la borne simplifié : registre à décalage de huit bits, jamais nul
rng     LDA hasard
        LSRA
        BCC rng_1
        EORA #$B8
rng_1   STA hasard
        RTS

ast_bouge LDX #asts
asb_l   TST A_ACT,X
        BEQ asb_1
        JSR avance
asb_1   LEAX A_L,X
        CMPX #asts+NAST*A_L
        BNE asb_l
        RTS

ast_trace LDU #asts
        LDA #BLANC
        STA coul
ast_l1  LDX #0
        TST A_ACT,U
        BEQ ast_v
        LDB A_TAI,U
        ASLB
        ASLB
        ADDB A_FOR,U
        ASLB
        LDX #ast_l
        ABX
        LDX ,X
ast_v   LEAY A_O,U
        LDA A_X,U
        LDB A_Y,U
        JSR pose
        JSR pouls
        LEAU A_L,U
        CMPU #asts+NAST*A_L
        BNE ast_l1
        RTS

; B = astéroïdes restants
ast_reste LDX #asts
        CLRB
asr_l   TST A_ACT,X
        BEQ asr_1
        INCB
asr_1   LEAX A_L,X
        CMPX #asts+NAST*A_L
        BNE asr_l
        RTS

; X = astéroïde touché : éclats, bruit, puis trois morceaux plus petits, s'il y a la place
ast_casse LDA #TPAU
        STA pause_s
        LDA A_X,X
        LDB A_Y,X
        STD ecl_x
        LDA #3
        STA ecl_t
        LDB A_TAI,X
        ASLB
        LDU #bruits
        LDU B,U
        PSHS X
        TFR U,X
        JSR bruit
        PULS X
        LDA A_TAI,X
        BNE asc_1
        CLR A_ACT,X
        RTS
asc_1   DECA
        STA n1                  ; taille des morceaux
        LDD A_X,X
        STD fx
        LDD A_Y,X
        STD fy
        LDD A_VX,X
        STD fvx
        LDD A_VY,X
        STD fvy
        LDA A_FOR,X
        STA n2
        BSR morceau
        LDA #2
        STA n3
        LDX #asts
asc_l   TST A_ACT,X
        BNE asc_2
        BSR morceau
        DEC n3
        BEQ asc_r
asc_2   LEAX A_L,X
        CMPX #asts+NAST*A_L
        BNE asc_l
asc_r   RTS
morceau LDA #1
        STA A_ACT,X
        LDA n1
        STA A_TAI,X
        LDA n2
        INCA
        ANDA #3
        STA n2
        STA A_FOR,X
        LDD fx
        STD A_X,X
        LDD fy
        STD A_Y,X
        BSR ecart
        ADDD fvx
        BSR borne
        STD A_VX,X
        BSR ecart
        ADDD fvy
        BSR borne
        STD A_VY,X
        RTS
; écart de vitesse au hasard, -1024 à 960
ecart   JSR rng
        ANDA #$8F
        BPL eca_1
        ORA #$F0
eca_1   JMP fois64
; vitesse D ramenée entre VAMIN et VAMAX, dans son sens
borne   TSTA
        BMI bor_n
        CMPD #0
        BEQ bor_r
        CMPD #VAMAX
        BLE bor_1
        LDD #VAMAX
bor_1   CMPD #VAMIN
        BGE bor_r
        LDD #VAMIN
bor_r   RTS
bor_n   CMPD #-VAMAX
        BGE bor_2
        LDD #-VAMAX
bor_2   CMPD #-VAMIN
        BLE bor_r
        LDD #-VAMIN
        RTS

; ---------- soucoupe ----------
soucoupe TST souc+A_ACT
        BNE sou_v
        TST fini
        BNE sou_r
        LDA pause_s
        BEQ sou_1
        DEC pause_s
sou_1   LDA sou_t
        BEQ sou_2
        DEC sou_t
sou_r   RTS
sou_2   TST pause_s
        BNE sou_r
        JSR ast_reste
        TSTB
        BEQ sou_r
        BRA sou_nait
sou_v   TST fini
        BNE sou_r
        JMP sou_vole

sou_trace LDY #souc+A_O
        LDA #ROSE
        STA coul
        LDX #0
        TST souc+A_ACT
        BEQ sou_3
        LDX #sou_g
        TST sou_k
        BEQ sou_3
        LDX #sou_p
sou_3   LDA souc+A_X
        LDB souc+A_Y
        JMP pose

; plus le score monte, plus les petites sont fréquentes
sou_nait CLR sou_k
        JSR rng
        LDX score
        CMPX #$0100             ; 10 000 points
        BLO sna_1
        CMPA #128
        BLO sna_p
        BRA sna_g
sna_1   CMPX #$0050             ; 5 000
        BLO sna_g
        CMPA #77
        BHS sna_g
sna_p   INC sou_k
sna_g   LDX #s_souc
        TST sou_k
        BEQ sna_2
        LDX #s_soup
sna_2   STX sou_s
        LDY #voix+6
        JSR effet
        JSR rng
        LDB #1
        RORA
        LDA #9
        BCS sna_3
        LDA #246
        LDB #-1
sna_3   STA souc+A_X
        STB sou_vx
        JSR rng
        CMPA #YSH-YSB
        BLO sna_4
        SUBA #YSH-YSB
sna_4   ADDA #YSB
        STA souc+A_Y
        CLR sou_vy
        LDA #1
        STA souc+A_ACT
        LDA #TTIR
        STA sou_f
        LDA #TDER
        STA sou_d
        LDA #TSOU
        STA sou_t
        RTS

sou_part CLR souc+A_ACT
sou_mute LDX #0
        STX sou_s
        STX voix+6
        LDA #10
        CLRB
        JMP son

sou_vole LDA souc+A_X
        ADDA sou_vx
        CMPA #9
        BLO sou_part
        CMPA #246
        BHI sou_part
        STA souc+A_X
        LDA sou_d
        BNE svo_1
        LDA #TDER
        STA sou_d
        JSR rng
        ANDA #3
        LDX #derives
        LDA A,X
        STA sou_vy
        BRA svo_2
svo_1   DEC sou_d
svo_2   LDA souc+A_Y
        ADDA sou_vy
        CMPA #YSB
        BLO svo_3
        CMPA #YSH
        BHI svo_3
        STA souc+A_Y
svo_3   LDA sou_f
        BEQ sou_tire
        DEC sou_f
        RTS

; la grande tire au hasard dans huit directions ; la petite vise, et se trompe moins à partir de 35 000 points
sou_tire LDA #TTIR
        STA sou_f
        LDY #obus_t+NOBU*B_L
        TST B_T,Y
        BNE sti_r
        JSR rng
        TST sou_k
        BNE sti_v
        ANDA #7
        ASLA
        LDX #huit
        LDD A,X
        BRA sti_p
sti_v   LDA vais+A_X
        SUBA souc+A_X
        BSR vise
        STA n1
        LDA vais+A_Y
        SUBA souc+A_Y
        BSR vise
        STA n2
        JSR rng
        LDX score
        CMPX #$0350
        BHS sti_1
        ANDA #1                 ; se trompe une fois sur deux...
        BEQ sti_3
        BRA sti_2
sti_1   ANDA #7                 ; ... ou une sur huit
        BNE sti_3
sti_2   JSR rng
        BITA #1
        BEQ sti_4
        NEG n1
        BRA sti_3
sti_4   NEG n2
sti_3   LDD n1
        BNE sti_p
        LDB #-VSOU
sti_p   STD B_VX,Y
        LDA souc+A_X
        LDB souc+A_Y
        STD B_X,Y
        LDA #TOBS
        STA B_T,Y
sti_r   RTS
; A = écart, par le plus court : vitesse vers la cible
vise    CMPA #4
        BGT vis_p
        CMPA #-4
        BLT vis_m
        CLRA
        RTS
vis_p   LDA #VSOU
        RTS
vis_m   LDA #-VSOU
        RTS

; ---------- chocs ----------
; X = objet, à moins de « ray » de cx, cy sur chaque axe, en faisant le tour ? BCS : oui
proche  LDA cx
        SUBA A_X,X
        BPL pro_1
        NEGA
pro_1   CMPA ray
        BHI pro_n
        LDA cy
        SUBA A_Y,X
        BPL pro_2
        NEGA
pro_2   CMPA ray
        BHI pro_n
        ORCC #1
        RTS
pro_n   ANDCC #$FE
        RTS

; premier astéroïde à moins de son rayon + B de cx, cy : BCS, dans X
trouve  STB n1
        LDX #asts
tro_l   TST A_ACT,X
        BEQ tro_1
        LDB A_TAI,X
        LDU #rayons
        LDA B,U
        ADDA n1
        STA ray
        BSR proche
        BCS tro_r
tro_1   LEAX A_L,X
        CMPX #asts+NAST*A_L
        BNE tro_l
        ANDCC #$FE
tro_r   RTS

chocs_tirs LDY #obus_t
cht_l   TST B_T,Y
        BEQ cht_s
        LDD B_X,Y
        STD cx
        TST souc+A_ACT
        BEQ cht_a
        LDA #1
        BSR ray_sou
        BSR proche
        BCC cht_a
        CLR B_T,Y
        LDD #$0200
        TST sou_k
        BEQ cht_1
        LDD #$1000
cht_1   JSR points
        PSHS Y
        BSR sou_saute
        PULS Y
        BRA cht_s
cht_a   LDB #1
        BSR trouve
        BCC cht_s
        CLR B_T,Y
        LDB A_TAI,X
        ASLB
        LDU #valeurs
        LDD B,U
        JSR points
        PSHS Y
        JSR ast_casse
        PULS Y
cht_s   LEAY B_L,Y
        CMPY #obus_t+NOBU*B_L
        BNE cht_l
        RTS

; ray = rayon de la soucoupe + A ; X la désigne
ray_sou LDX #souc
        ADDA #8
        TST sou_k
        BEQ rso_1
        SUBA #4
rso_1   STA ray
        RTS

sou_saute LDA souc+A_X
        LDB souc+A_Y
        JSR deb_part
        LDX #s_gros
        JSR bruit
        CLR obus_t+NOBU*B_L+B_T
        JMP sou_part

; le tir de la soucoupe casse aussi les astéroïdes, sans rapporter de points
choc_tir_s LDY #obus_t+NOBU*B_L
        TST B_T,Y
        BEQ cts_r
        LDD B_X,Y
        STD cx
        LDB #1
        JSR trouve
        BCC cts_r
        CLR B_T,Y
        JMP ast_casse
cts_r   RTS

chocs_vai TST invinc
        BNE cts_r
        TST fini
        BNE cts_r
        LDA vais+A_X
        LDB vais+A_Y
        STD cx
        LDB #6
        JSR trouve
        BCC chv_1
        LDA A_X,X               ; l'astéroïde n'est pas cassé
        LDB A_Y,X
        STD ecl_x
        LDA #3
        STA ecl_t
        JMP vai_perd
chv_1   TST souc+A_ACT
        BEQ chv_2
        LDA #6
        BSR ray_sou
        JSR proche
        BCC chv_2
        BSR sou_saute
        JMP vai_perd
chv_2   LDY #obus_t+NOBU*B_L
        TST B_T,Y
        BEQ cts_r
        LDA B_X,Y
        SUBA cx
        BPL chv_3
        NEGA
chv_3   CMPA #6
        BHI cts_r
        LDA B_Y,Y
        SUBA cy
        BPL chv_4
        NEGA
chv_4   CMPA #6
        BHI cts_r
        CLR B_T,Y
        JMP vai_perd

; ---------- débris ----------
; A, B = centre : six morceaux qui s'éloignent et disparaissent l'un après l'autre
deb_part LDX #deb_t
        LDU #deb_v
        STD cx
        LDA #TDEB
        STA n1
dep_l   LDA n1
        STA B_T,X
        SUBA #5
        STA n1
        LDD cx
        STD B_X,X
        LDD ,U++
        STD B_VX,X
        LEAX B_L,X
        CMPX #deb_t+NDEB*B_L
        BNE dep_l
        RTS

deb_bouge LDA ecl_t
        BEQ dbo_0
        DEC ecl_t
dbo_0   LDX #deb_t
dbo_l   TST B_T,X
        BEQ dbo_2
        DEC B_T,X
        LDD B_X,X
        ADDA B_VX,X
        ADDB B_VY,X
        STD B_X,X
        CMPA #4                 ; s'arrête aux bords
        BLO dbo_1
        CMPA #251
        BHI dbo_1
        CMPB #4
        BLO dbo_1
        CMPB #251
        BLS dbo_2
dbo_1   CLR B_T,X
dbo_2   LEAX B_L,X
        CMPX #deb_t+NDEB*B_L
        BNE dbo_l
        RTS

deb_trace LDA #JAUNE
        STA coul
        LDX #0
        TST ecl_t
        BEQ dtr_1
        LDX #eclats
dtr_1   LDY #ecl_o
        LDD ecl_x
        JSR pose
        LDU #deb_t
        LDX #deb_l
        STX ptr
dtr_l   LDX #0
        TST B_T,U
        BEQ dtr_2
        LDX [ptr]
dtr_2   LEAY B_O,U
        LDD B_X,U
        JSR pose
        LDX ptr
        LEAX 2,X
        STX ptr
        LEAU B_L,U
        CMPU #deb_t+NDEB*B_L
        BNE dtr_l
        RTS

; ---------- points, battement, annonces ----------
; D = points, en décimal ; un vaisseau de plus tous les 10 000
points  PSHS D
        LDA score+2
        ADDA 1,S
        DAA
        STA score+2
        LDA score+1
        ADCA ,S
        DAA
        STA score+1
        LDA score
        ADCA #0
        DAA
        CMPA score
        BEQ poi_r
        STA score
        INC bonus
        INC vies
poi_r   PULS D,PC

; deux coups sourds, de plus en plus pressés quand le terrain se vide
battement TST fini
        BNE bat_r
        LDA bat_t
        BEQ bat_1
        DEC bat_t
bat_r   RTS
bat_1   JSR ast_reste
        LDA #21
        CMPB #4
        BHS bat_2
        LDA #13
        CMPB #2
        BHS bat_2
        LDA #6
bat_2   STA bat_t
        LDX #s_bat1
        COM bat_n
        BEQ bat_3
        LDX #s_bat2
bat_3   LDY #voix+3
        JMP effet

annonce TST bonus
        BEQ bat_r
        LDX voix
        BNE bat_r
        CLR bonus
        LDX #s_vie
        JMP bruit

; ---------- fin de partie ----------
; au premier passage après la dernière vie : classe le score
fin_debut TST fini
        BEQ bat_r
        LDA fin_t
        BNE fdb_1
        INCA
        STA fin_t
        STA fin_a
        JSR sou_part
        TST demo
        BNE fdb_r
        JMP classe
fdb_1   CMPA #255               ; compteur au bout, par une longue saisie : reste à proposer de rejouer
        BEQ fdb_4
        INCA
        STA fin_t
        CMPA #TFIN1
        BNE fdb_2
        LDY #page2
        LDX #p_fini
        JMP montre
fdb_2   CMPA #TFIN2
        BNE fdb_3
        LDY #page2
        JSR cache
        TST sai_n
        BEQ fdb_t
        LDX #p_saisie
        JSR montre
        LDY #page3
        LDX #p_init
        JMP montre
fdb_t   JSR tableau
        LDY #page2
        LDX #p_top
        JMP montre
fdb_3   BLO fdb_r
fdb_4   TST sai_n
        BNE fdb_r
        LDX page3
        BNE fdb_r
        TST fin_a
        BNE fdb_r
        LDY #page3
        LDX #p_encore
        JMP montre
fdb_r   RTS

; A = 0 : attendre ; 1 : rejouer ; -1 : retour au titre
fin_suite LDA fin_t
        CMPA #TFIN2
        BLO fsu_0
        LDA touche
        ANDA #K_T+K_E
        TST fin_a
        BEQ fsu_1
        TSTA
        BNE fsu_0
        CLR fin_a               ; tout est relâché
fsu_0   CLRA
        RTS
fsu_1   TST sai_n
        BNE saisie
        TSTA
        BEQ fsu_0
        BITA #K_E
        BNE fsu_2
        LDA #1
        RTS
fsu_2   LDA #-1
        RTS

; initiales : gauche et droite changent la lettre, tir la valide ; rend 0
saisie  BITA #K_T
        BNE sai_v
        LDA sai_t
        BEQ sai_1
        DEC sai_t
        BRA sai_0
sai_1   LDX sai_p
        LDB #1
        LDA touche
        BITA #K_D
        BNE sai_2
        BITA #K_G
        BEQ sai_0
        LDB #-1
sai_2   ADDB ,X
        CMPB #'Z
        BLS sai_3
        LDB #'A
sai_3   CMPB #'A
        BHS sai_4
        LDB #'Z
sai_4   LDA #4
        STA sai_t
        BSR sai_e
sai_0   CLRA
        RTS
sai_v   LDX #s_tir
        JSR bruit
        LDA #1                  ; relâcher avant la suite
        STA fin_a
        DEC sai_n
        BEQ sai_f
        LDX sai_p
        LEAX 1,X
        STX sai_p
        LDB #'A
        BSR sai_e
        BRA sai_0
sai_f   LDY #page3
        JSR cache
        LDY #page2
        JSR cache
        JSR sauve
        JSR tableau
        LDX #p_top
        LDY #page2
        JSR montre
        BRA sai_0
; écrit la lettre B à la place courante, dans le tableau et à l'écran
sai_e   STB [sai_p]
        PSHS B
        LDY #page3
        JSR cache
        LDA #3
        SUBA sai_n
        LDX #t_init
        PULS B
        STB A,X
        LDX #p_init
        JMP montre

; range le score dans le tableau et prépare la saisie
classe  LDX #p_top_l+1          ; aucune ligne en jaune
        LDA #CYAN
cla_c   STA ,X
        LEAX L_LIG,X
        CMPX #p_top_l+1+NTOP*L_LIG
        BNE cla_c
        LDX #top
        LDU #p_top_l+1
cla_l   LDD score
        CMPD ,X
        BHI cla_1
        BLO cla_2
        LDA score+2
        CMPA 2,X
        BHI cla_1
cla_2   LEAX L_TOP,X
        LEAU L_LIG,U
        CMPX #top+NTOP*L_TOP
        BNE cla_l
        RTS
cla_1   LDA #JAUNE
        STA ,U
        PSHS X                  ; les suivants descendent
        LDX #top+NTOP*L_TOP-L_TOP
cla_d   CMPX ,S
        BEQ cla_p
        LDD -6,X
        STD ,X
        LDD -4,X
        STD 2,X
        LDD -2,X
        STD 4,X
        LEAX -L_TOP,X
        BRA cla_d
cla_p   PULS X
        LDD score
        STD ,X
        LDA score+2
        LDB #'A
        STD 2,X
        LDD #$2020
        STD 4,X
        LEAX 3,X
        STX sai_p
        LDA #3
        STA sai_n
        CLR sai_t
        LDA #'A
        STA t_init
        LDD #$2D2D
        STD t_init+1
        RTS

; recopie le tableau dans sa page
tableau LDX #top
        LDY #p_top_l+7
        LDA #NTOP
        STA n1
tab_1   TFR Y,U
        JSR chiffres
        LDD 3,X
        STD 8,Y
        LDA 5,X
        STA 10,Y
        LEAX L_TOP,X
        LEAY L_LIG,Y
        DEC n1
        BNE tab_1
        RTS

; ---------- affichage du score, de la vague et des vies ----------
affiche LDX #score
        LDU #nouv
        JSR chiffres
        LDX #h_score
        LDD #$0406
        JSR maj
        LDB vague
        CLRA
aff_d   CMPB #10
        BLO aff_u
        SUBB #10
        INCA
        BRA aff_d
aff_u   ADDD #$3030
        STD nouv
        LDX #h_vague
        LDD #$8C02
        JSR maj
; quatre vaisseaux au plus ; un seul est retouché à chaque pas
        LDA vies
        CMPA #4
        BLS aff_1
        LDA #4
aff_1   CMPA vies_v
        BEQ aff_s
        LDB vies_v              ; nombre changé : efface tout, retrace
        STA vies_v
        LDA #NOIR
        STA coul
aff_e   TSTB
        BEQ aff_t
        DECB
        BSR icone_n
        BRA aff_e
aff_t   LDA #CYAN
        STA coul
        LDB vies_v
aff_f   TSTB
        BEQ aff_r
        DECB
        BSR icone_n
        BRA aff_f
aff_s   LDA #CYAN
        STA coul
        LDB pas+1
        ANDB #3
        CMPB vies_v
        BHS aff_r
icone_n PSHS B
        LDA coul
        JSR encre
        LDA #8
        MUL
        TFR B,A
        ADDA #222
        LDB #250
        LDX #icone
        JSR trace
        PULS B
aff_r   RTS

; six chiffres du nombre décimal en X (trois octets) vers U ; garde X, Y
chiffres PSHS X
        LDB #3
chi_l   LDA ,X
        LSRA
        LSRA
        LSRA
        LSRA
        ADDA #'0
        STA ,U+
        LDA ,X+
        ANDA #15
        ADDA #'0
        STA ,U+
        DECB
        BNE chi_l
        PULS X,PC

; X = texte affiché de la page du haut, colonne A, B caractères : remplace ceux qui diffèrent de « nouv »
maj     STA cx
        STB n1
        STX maj_p
        LDU #nouv
maj_l   LDX maj_p
        LDA ,X
        CMPA ,U
        BEQ maj_1
        LDB #NOIR               ; l'ancien, en noir
        BSR maj_c
        LDX maj_p
        LDA ,U
        STA ,X
        LDB #VERT
        BSR maj_c
maj_1   LDA cx
        ADDA #6
        STA cx
        LDX maj_p
        LEAX 1,X
        STX maj_p
        LEAU 1,U
        DEC n1
        BNE maj_l
        RTS
maj_c   PSHS A
        TFR B,A
        JSR encre
        LDA #$11
        STA CSIZE
        CLR XH
        CLR YH
        LDA cx
        STA XL
        LDA #YHUD
        STA YL
        PULS A
        STA EF
        RTS

; ---------- pages de texte ----------
; une page : lignes de taille, couleur, x, y, texte, 0 ; puis 0. Les astéroïdes passent dessus et les trouent : « soigne » les retouche.
; Y = page affichée, X = page à montrer
montre  STX P_P,Y
        CLRA
        CLRB
        STD P_C,Y
        BRA ecrit
; efface la page Y
cache   LDX P_P,Y
        BEQ cac_r
        LDA #NOIR
        BSR ecrit
        LDD #0
        STD P_P,Y
cac_r   RTS
; page X, dans la couleur A, ou les siennes si A est nul ; garde Y
ecrit   STA pag_c
ecr_e   LDB ,X+
        BEQ ecr_r
        LDA ,X+
        TST pag_c
        BEQ ecr_1
        LDA pag_c
ecr_1   JSR encre
        STB CSIZE
        CLR XH
        CLR YH
        LDD ,X++
        STA XL
        STB YL
ecr_l   LDA ,X+
        BEQ ecr_e
        JSR pouls
        JSR attente
        STA EF
        BRA ecr_l
ecr_r   RTS

; retouche B caractères de la page Y, à la suite des précédents
soigne  LDX P_P,Y
        BEQ ecr_r
        STB soi_n
soi_l   LDX P_C,Y
        BEQ soi_d
        LDA ,X+
        BEQ soi_f
        STX P_C,Y
        LDU P_E,Y
        CMPA #32
        BEQ soi_a
        PSHS A
        LDA 1,U
        JSR encre
        LDA ,U
        STA CSIZE
        CLR XH
        CLR YH
        LDA P_X,Y
        STA XL
        LDA 3,U
        STA YL
        PULS A
        STA EF
soi_a   LDA ,U
        LSRA
        LSRA
        LSRA
        LSRA
        LDB #6
        MUL
        ADDB P_X,Y
        STB P_X,Y
        BRA soi_s
soi_f   TST ,X                  ; ligne suivante, ou la première
        BNE soi_b
soi_d   LDX P_P,Y
soi_b   STX P_E,Y
        LDA 2,X
        STA P_X,Y
        LEAX 4,X
        STX P_C,Y
soi_s   DEC soi_n
        BNE soi_l
        RTS

; ---------- choix des touches ----------
reglage JSR muet
        JSR table_vide
        LDX #tk
        LDU #tk_s
        LDB #5
        JSR recopie
        CLRB
reg_n   STB n1                  ; noms actuels
        JSR nom
        LDB n1
        INCB
        CMPB #5
        BNE reg_n
        LDY #page1
        LDX #p_regl
        JSR montre
        JSR synchro
        CLR n1
reg_l   LDB n1                  ; une action après l'autre
        LDA #24
        MUL
        NEGB
        ADDB #180
        STB p_fleche+3
        LDY #page2
        LDX #p_fleche
        JSR montre
        BSR relache
reg_a   JSR attends
        LDA #C_ECHAP
        JSR appuyee
        BNE reg_x
        BSR sonde
        TSTA
        BEQ reg_a
        LDX #tk                 ; déjà prise par une autre action : refusée
        CLRB
reg_d   CMPB n1
        BEQ reg_e
        CMPA ,X
        BEQ reg_a
reg_e   LEAX 1,X
        INCB
        CMPB #5
        BNE reg_d
        PSHS A
        LDY #page1
        LDX #p_regl             ; page effacée puis récrite avec le nouveau nom
        LDA #NOIR
        JSR ecrit
        PULS A
        LDX #tk
        LDB n1
        STA B,X
        BSR nom
        LDX #p_regl
        CLRA
        JSR ecrit
        LDX #s_tir
        JSR bruit
        LDY #page2
        JSR cache
        INC n1
        LDA n1
        CMPA #5
        LBNE reg_l
        JSR sauve
        BRA relache
reg_x   LDX #tk_s
        LDU #tk
        LDB #5
        JSR recopie
; attend que toutes les touches soient relâchées
relache JSR attends
        BSR sonde
        TSTA
        BNE relache
        LDA #C_ECHAP
        JSR appuyee
        BNE relache
        RTS

; A = code de la première touche enfoncée qui a un nom, 0 : aucune
sonde   LDX #noms+8
        LDB #8
son_l   LDA ,X+
        BEQ son_1
        TFR B,A
        BSR appuyee
        BEQ son_1
        TFR B,A
        RTS
son_1   INCB
        CMPB #64
        BNE son_l
        CLRA
        RTS

; écrit le nom de la touche de l'action B dans la page des touches
nom     LDX #tk
        LDA B,X
        LDU #p_nom
        PSHS A
        LDA #25                 ; octets d'une ligne de cette page
        MUL
        LEAU D,U
        PULS B
        LDX #noms
        ABX
        LDA ,X
        CMPA #7
        BLO nom_1
        LDB #32
        STD ,U++
        STB ,U
        STB 1,U
        STB 2,U
        STB 3,U
        RTS
nom_1   DECA
        LDB #6
        MUL
        LDX #longs
        ABX
        LDB #6
; B octets de X vers U
recopie LDA ,X+
        STA ,U+
        DECB
        BNE recopie
        RTS

; ---------- clavier et manette ----------
; BNE ensuite : la touche de code A est enfoncée ; garde B, X
appuyee PSHS B,X
        LDX #bits
        TFR A,B
        LSRB
        LSRB
        LSRB
        LDB B,X
        COMB
        STB CLAVA
        ANDA #7
        LDA A,X
        STA masque
        LDA CLAVB
        COMA
        ANDA masque
        PULS B,X,PC

lire    CLRB
        LDX #tk
        LDU #bits
lir_l   LDA ,X+
        BSR appuyee
        BEQ lir_1
        ORB ,U
lir_1   LEAU 1,U
        CMPX #tk+5
        BNE lir_l
        LDA #C_ECHAP
        BSR appuyee
        BEQ lir_2
        ORB #K_E
lir_2   LDA #C_P
        JSR appuyee
        BEQ lir_8
        ORB #K_U
lir_8   LDA #14                 ; manette 1
        STA AYREG
        LDA AYVAL
        COMA
        BITA #2
        BEQ lir_3
        ORB #K_G
lir_3   BITA #1
        BEQ lir_4
        ORB #K_D
lir_4   BITA #8
        BEQ lir_5
        ORB #K_P
lir_5   BITA #4
        BEQ lir_6
        ORB #K_H
lir_6   TSTA
        BPL lir_7
        ORB #K_T
lir_7   STB touche
        RTS

; ---------- cadence ----------
; à appeler souvent, au moins toutes les 3 000 périodes : compte les images et fait avancer les sons ; garde tout
pouls   PSHS D
        LDA EF
        ANDA #2
        CMPA vbl
        BEQ pou_r
        STA vbl
        TSTA
        BEQ pou_r
        INC images
        TST fige
        BNE pou_r
        PSHS X,Y,U
        JSR sons
        PULS X,Y,U
pou_r   PULS D,PC

synchro JSR trame
        LDA #2
        STA vbl
        LDA images
        STA cible
        RTS

; fin du pas : attend la deuxième image ; un pas en retard ne rattrape que son retard
attends LDA cible
        ADDA #2
        STA cible
att_l   BSR pouls
        LDA images
        SUBA cible
        BMI att_l
        BEQ att_p
        LDX retards
        LEAX 1,X
        STX retards
        CMPA #2
        BLO att_p
        LDA images
        STA cible
att_p   LDX pas
        LEAX 1,X
        STX pas
        RTS

; ---------- sons ----------
; un effet : pas de cinq octets, période (0 : sans note), bruit (0 : sans), volume, images ; zéro image termine
; X = effet, pour la première voie
bruit   LDY #voix
; X = effet, Y = voie
effet   TST demo
        BNE eff_r
        STX ,Y
        LDA #1
        STA 2,Y
eff_r   RTS

muet    LDX #0
        STX voix
        STX voix+3
        STX voix+6
        STX sou_s
        LDA #$38
        STA melange
        JMP silence

sons    LDY #voix
        CLR n_voie
sns_l   LDX ,Y
        BEQ sns_s
        DEC 2,Y
        BNE sns_s
sns_c   LDA 4,X
        BNE sns_p
        LDX #0                  ; fini ; la soucoupe recommence
        LDA n_voie
        CMPA #2
        BNE sns_f
        LDX sou_s
        BNE sns_c
sns_f   STX ,Y
        CLRB
        BRA sns_v
sns_p   STA 2,Y
        LDA n_voie
        ASLA
        LDB 1,X
        JSR son
        INCA
        LDB ,X
        JSR son
        LDA n_voie
        BNE sns_n
        LDB #$38                ; la première voie choisit note, bruit ou les deux
        LDA 2,X
        BEQ sns_1
        LDB #$30
sns_1   LDU ,X
        BNE sns_2
        INCB
sns_2   STB melange
        LDA #7
        JSR son
        LDB 2,X
        BEQ sns_n
        DECA
        JSR son
sns_n   LDB 3,X
        LEAX 5,X
        STX ,Y
sns_v   LDA n_voie
        ADDA #8
        JSR son
sns_s   LEAY 3,Y
        INC n_voie
        LDA n_voie
        CMPA #3
        BNE sns_l
        RTS

; ---------- tracés ----------
; Y = tracé d'un objet, X = dessin (0 : aucun), A, B = place, couleur dans « coul » : efface l'ancien s'il a changé, trace le nouveau ; garde Y, U
pose    STD pos_xy
        STX pos_l
        LDX 2,Y
        BEQ pos_n
        CMPX pos_l
        BNE pos_e
        CMPD ,Y
        BEQ pos_n
pos_e   LDA #NOIR
        BSR encre
        LDD ,Y
        BSR trace
pos_n   LDX pos_l
        STX 2,Y
        BEQ pos_r
        LDA coul
        BSR encre
        LDD pos_xy
        STD ,Y
; dessin X en A, B ; le circuit est prêt, « encre » l'a attendu. Vingt-cinq périodes par vecteur : le circuit garde la place de la plume
trace   ADDA ,X+
        ADDB ,X+
        CLR XH
        CLR YH
        STA XL
        STB YL
        LDA #$F0
        TFR A,DP
        SETDP $F0
tra_l   LDB ,X+
        BEQ tra_f
tra_w   LDA EF
        BITA #4
        BEQ tra_w
        STB EF
        BRA tra_l
tra_f   CLRA
        TFR A,DP
        SETDP 0
pos_r   RTS

; fin du tracé en cours, puis couleur A ; garde tout
encre   PSHS B
enc_1   LDB EF
        BITB #4
        BEQ enc_1
        STA REG1
        PULS B,PC

; écran noir, plus rien de tracé ni en jeu
table_vide JSR efface
        LDX #page1
tab_l   CLR ,X+
        CMPX #var_fin
        BNE tab_l
        LDD #0
        STD fla_o+2
        STD ecl_o+2
        STA ecl_t
        JMP attente

; ---------- données ----------
n_voie  FCB 0
bits    FCB 1,2,4,8,16,32,64,128
defaut  FCB $00,$10,$00
        FCC "SQL"
        FCB $00,$05,$00
        FCC "NEO"
        FCB $00,$02,$00
        FCC "ORI"
        FCB $00,$01,$00
        FCC "CPU"
        FCB $00,$00,$50
        FCC "EFP"
        FCB 61,62,56,36,63      ; gauche, droite, haut, espace, bas
valeurs FDB $0100,$0050,$0020
derives FCB 1,0,-1,-1
huit    FCB VSOU,0,VSOU,-VSOU,0,-VSOU,-VSOU,-VSOU,-VSOU,0,-VSOU,VSOU,0,VSOU,VSOU,VSOU
deb_v   FCB -3,-1,3,2,0,4,3,-1,0,-4,-3,3
bruits  FDB s_petit,s_moyen,s_gros

        INCLUDE "../build/outils.inc"

; ---------- second morceau, en 4000 : textes et tables ----------
        ORG $4000
loin
; noms des touches, par code : 0 sans nom ou réservée (P, Échap), 1 à 6 dans « longs »
noms    FCB 0,0,0,0,0,0,0,0
        FCB 0,'A,0,'1,0,0,0,0
        FCB 'E,'Z,'3,'2,'X,'S,'Q,'W
        FCB 'T,'R,'5,'4,'V,'F,'D,'C
        FCB 'Y,'U,'6,'7,1,'H,'G,'B
        FCB 'I,'O,'9,'8,$2C,'K,'J,'N
        FCB 0,0,'0,$3A,$2E,'L,'M,$2F
        FCB 4,$3B,6,$2D,0,2,3,5
longs   FCC "ESPACE"
        FCC "GAUCHE"
        FCC "DROITE"
        FCC "HAUT  "
        FCC "BAS   "
        FCC "ENTREE"

s_tir   FCB 0,0,5,15,3,0,0,5,13,3,0,0,5,11,3,0,0,5,9,3,0,0,5,6,2,0,0,0,0,0
s_gros  FCB 0,0,3,15,3,0,0,21,15,8,0,0,21,14,8,0,0,21,13,7,0,0,21,11,7,0,0,21,9,6,0,0,21,6,6,0,0,21,3,5,0,0,0,0,0
s_moyen FCB 0,0,3,15,3,0,0,14,15,7,0,0,14,13,7,0,0,14,11,7,0,0,14,9,6,0,0,14,6,6,0,0,14,3,5,0,0,0,0,0
s_petit FCB 0,0,3,15,3,0,0,10,15,5,0,0,10,13,5,0,0,10,11,5,0,0,10,9,5,0,0,10,6,5,0,0,10,3,5,0,0,0,0,0
s_hyper FCB $02,$23,0,15,7,0,0,8,13,7,$01,$11,0,12,7,0,0,5,9,7,0,0,0,0,0
s_pousse FCB $05,$36,31,10,12,0,0,0,0,0
s_vie   FCB 0,38,0,14,5,0,79,0,13,5,0,158,0,12,5,$01,$39,0,10,5,0,0,0,0,0
s_bat1  FCB $03,$30,0,14,2,$05,$46,0,12,2,0,0,0,0,0
s_bat2  FCB $03,$50,0,14,2,$05,$8C,0,12,2,0,0,0,0,0
s_souc  FCB 0,109,0,9,3,0,137,0,9,2,0,0,0,0,0
s_soup  FCB 0,156,0,9,3,0,109,0,9,2,0,99,0,9,3,0,84,0,9,2,0,0,0,0,0

p_titre FCB $11,BLANC,38,176
        FCC "D'APRES ASTERONEO ET ASTERORIC",0
        FCB $11,BLANC,20,112
        FCC "20",0
        FCB $11,BLANC,70,112
        FCC "50",0
        FCB $11,BLANC,117,112
        FCC "100",0
        FCB $11,ROSE,167,112
        FCC "200",0
        FCB $11,ROSE,214,112
        FCC "1000",0
        FCB $11,VERT,50,48
        FCC "FLECHES : TOURNER, POUSSER",0
        FCB $11,VERT,53,36
        FCC "ESPACE : TIR   BAS : SAUT",0
        FCB $11,VERT,47,18
        FCC "K : LES TOUCHES   P : PAUSE",0,0
p_jouer FCB $11,JAUNE,77,76
        FCC "ESPACE POUR JOUER",0,0
p_pause FCB $22,JAUNE,98,176
        FCC "PAUSE",0
        FCB $11,JAUNE,29,150
        FCC "P : REPRENDRE  ECHAP : ABANDONNER",0,0
p_sauve FCB $11,VERT,98,30
        FCC "SAUVEGARDE",0,0
p_rate  FCB $11,ROUGE,53,16
        FCC "NON GARDE SUR LA DISQUETTE",0,0
dis_nom FCC "SQLASTERDAT"
dis_sig FCC "SQAST01 "
p_demo  FCB $22,ROSE,50,196
        FCC "DEMONSTRATION",0,0
p_saisie FCB $22,ROSE,38,196
        FCC "BRAVO, PILOTE !",0
        FCB $11,CYAN,89,170
        FCC "VOS INITIALES",0
        FCB $11,VERT,23,76
        FCC "GAUCHE, DROITE : CHANGER   TIR : OK",0,0
p_init  FCB $44,JAUNE,92,120
t_init  FCC "A--",0,0
bar_l   FCB BLANC,28
        FDB ast_8
        FCB BLANC,78
        FDB ast_4
        FCB BLANC,126
        FDB ast_0
        FCB ROSE,176
        FDB sou_g
        FCB ROSE,226
        FDB sou_p
log_k   FCB CYAN,BLANC,CYAN,ROSE
p_hud   FCB $11,VERT,4,YHUD
h_score FCC "000000",0
        FCB $11,VERT,104,YHUD
        FCC "VAGUE ",0
        FCB $11,VERT,140,YHUD
h_vague FCC "00",0,0
z_score FCC "000000"
p_fini  FCB $22,ROSE,38,160
        FCC "PARTIE TERMINEE",0,0
p_top   FCB $22,ROSE,56,192
        FCC "HALL OF FAME",0
p_top_l FCB $11,CYAN,86,162
        FCC "1  000000  ---",0
        FCB $11,CYAN,86,147
        FCC "2  000000  ---",0
        FCB $11,CYAN,86,132
        FCC "3  000000  ---",0
        FCB $11,CYAN,86,117
        FCC "4  000000  ---",0
        FCB $11,CYAN,86,102
        FCC "5  000000  ---",0,0
p_encore FCB $11,JAUNE,80,70
        FCC "ESPACE : REJOUER",0
        FCB $11,JAUNE,83,56
        FCC "ECHAP : LE TITRE",0,0
p_regl  FCB $22,CYAN,86,214
        FCC "TOUCHES",0
        FCB $11,VERT,62,180
        FCC "A GAUCHE      "
p_nom   FCC "      ",0
        FCB $11,VERT,62,156
        FCC "A DROITE      "
        FCC "      ",0
        FCB $11,VERT,62,132
        FCC "POUSSEE       "
        FCC "      ",0
        FCB $11,VERT,62,108
        FCC "TIR           "
        FCC "      ",0
        FCB $11,VERT,62,84
        FCC "HYPERESPACE   "
        FCC "      ",0
        FCB $11,BLANC,65,40
        FCC "ECHAP : NE RIEN CHANGER",0,0
p_fleche FCB $11,JAUNE,48,180
        FCC ">",0,0
        INCLUDE "../build/formes.inc"
loin_fin
