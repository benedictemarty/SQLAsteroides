/* SPDX-License-Identifier: EUPL-1.2 */
/* SQLASTEROIDES sur la machine entière : test_asteroides SUITE BASE, où BASE.rom, BASE.sym, BASE.wav et BASE.imd sont les fichiers construits. */
#include "check.h"
#include "squale.h"
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

/* tables d'AsteroNeo, compilées depuis donnees/ */
extern const unsigned char shape_nverts[12], shape_radii[3];
extern const signed char shape_vx[12][24], shape_vy[12][24], ship_thrx[32], ship_thry[32];

enum { GAUCHE = 1, DROITE = 2, POUSSE = 4, TIR = 8, SAUT = 16, ECHAP = 32, NAST = 6, L_AST = 15, L_OBU = 9, NOIR = 7 };
static squale_t *m, *depart;
static struct { char nom[32]; unsigned v; } s[2048];
static int ns;
static char base[200];

static const char *fichier(const char *ext) { static char f[4][220]; static int k; k = (k + 1) & 3; snprintf(f[k], sizeof f[k], "%s.%s", base, ext); return f[k]; }
static unsigned S(const char *n)
{
    for (int i = 0; i < ns; i++) if (!strcmp(s[i].nom, n)) return s[i].v;
    printf("symbole absent : %s\n", n);
    exit(1);
}
static int o(const char *n) { return m->ram[S(n)]; }
static int mot(unsigned a) { return m->ram[a] << 8 | m->ram[a + 1]; }
static int smot(unsigned a) { return (int16_t)mot(a); }
static void met(const char *n, int v) { m->ram[S(n)] = (uint8_t)v; }
static void met2(unsigned a, int v) { m->ram[a] = (uint8_t)(v >> 8); m->ram[a + 1] = (uint8_t)v; }
static uint8_t *ast(int i) { return m->ram + S("asts") + L_AST * i; }
static uint8_t *obus(int i) { return m->ram + S("obus_t") + L_OBU * i; }
static uint8_t *vais(void) { return m->ram + S("vais"); }
static uint8_t *souc(void) { return m->ram + S("souc"); }
static int score(void) { const uint8_t *p = m->ram + S("score"); int n = 0; for (int i = 0; i < 3; i++) n = n * 100 + (p[i] >> 4) * 10 + (p[i] & 15); return n; }
static void score_a(int a, int b, int c) { uint8_t *p = m->ram + S("score"); p[0] = (uint8_t)a; p[1] = (uint8_t)b; p[2] = (uint8_t)c; }
static int point(int x, int y) { return m->gdp.vram[(255 - (y & 255)) << 8 | (x & 255)] & 15; }
static int compte(int c, int y0, int y1) { int n = 0; for (int y = y0; y < y1; y++) for (int x = 0; x < 256; x++) n += point(x, y) == c; return n; }
static int limite(int v) { return v > 2048 ? 2048 : v < -2048 ? -2048 : v; }
static int restent(void) { int n = 0; for (int i = 0; i < NAST; i++) n += ast(i)[0] != 0; return n; }
static int tenue = -1;                                       /* une touche de plus, 8 x place + rangée */
static void touches(int t)
{
    key_set(m, 5, 7, t & GAUCHE); key_set(m, 6, 7, t & DROITE); key_set(m, 0, 7, t & POUSSE);
    key_set(m, 4, 4, t & TIR); key_set(m, 7, 7, t & SAUT); key_set(m, 2, 1, t & ECHAP);
    if (tenue >= 0) key_set(m, tenue & 7, tenue >> 3, true);
}
static void images(int n, int t) { touches(t); while (n--) { squale_frame(m); m->audio_len = 0; } }
/* n pas de jeu, puis jusqu'à l'attente de la fin du pas : rien n'est à moitié tracé */
static void pas(int n, int t)
{
    touches(t);
    while (n--) {
        int p = mot(S("pas")); long garde = 600L * FRAME_CYCLES;
        while (mot(S("pas")) == p && garde > 0) garde -= squale_step(m);
        while ((m->cpu.pc < S("att_l") || m->cpu.pc >= S("att_p")) && garde > 0) garde -= squale_step(m);
        m->audio_len = 0; m->frame_pos %= FRAME_CYCLES;       /* squale_frame compte à partir de là */
        CHECK(garde > 0);
        if (garde <= 0) exit(done("bloqué"));
    }
}
static void copie(const char *n) { char f[80]; snprintf(f, sizeof f, "build/%s.ppm", n); CHECK(squale_screenshot(m, f)); }
static void allume(void) { squale_reset(m); CHECK(squale_load_cart(m, fichier("rom"))); images(150, 0); }
static bool au_titre(void) { return mot(S("page1")) == (int)S("p_titre"); }
static bool en_jeu(void) { return mot(S("page1")) == (int)S("p_hud"); }
static void commence(void) { pas(2, 0); pas(1, TIR); pas(2, 0); CHECK(en_jeu()); }
static void garde(void) { if (!depart) depart = malloc(sizeof *depart); memcpy(depart, m, sizeof *m); }
static void repart(void) { memcpy(m, depart, sizeof *m); }
static void vide(void) { for (int i = 0; i < NAST; i++) ast(i)[0] = 0; for (int i = 0; i < 5; i++) obus(i)[0] = 0; souc()[0] = 0; met("sou_t", 255); met("invinc", 0); met("cad", 0); }
static uint8_t *pose_ast(int i, int taille, int forme, int x, int y)
{
    uint8_t *a = ast(i);
    a[0] = 1; a[1] = (uint8_t)x; a[2] = 0; a[3] = (uint8_t)y; a[4] = 0; memset(a + 5, 0, 4); a[9] = (uint8_t)taille; a[10] = (uint8_t)forme;
    return a;
}
static void pose_obus(int i, int x, int y) { uint8_t *b = obus(i); b[0] = 9; b[1] = (uint8_t)x; b[2] = (uint8_t)y; b[3] = b[4] = 0; }
/* une partie avec un seul astéroïde, loin et immobile */
static void seul(void) { vide(); pose_ast(5, 0, 0, 20, 20); }

/* ---------- dessins : comparés aux tables d'AsteroNeo ---------- */
static int parcours(unsigned a, int pts[][2])
{
    static const int sx[8] = {1, 1, 0, -1, 0, 1, -1, -1}, sy[8] = {0, 1, 1, 1, -1, -1, 0, -1};
    int x = (int8_t)m->ram[a], y = (int8_t)m->ram[a + 1], n = 0; a += 2;
    pts[n][0] = x; pts[n++][1] = y;
    for (; m->ram[a]; a++) { int c = m->ram[a]; if (c < 128) continue; x += sx[c & 7] * (c >> 5 & 3); y += sy[c & 7] * (c >> 3 & 3); pts[n][0] = x; pts[n++][1] = y; }
    return n;
}
static void formes(void)
{
    int pts[200][2]; allume();
    for (int f = 0; f < 12; f++) {
        int n = parcours((unsigned)mot(S("ast_l") + 2 * (unsigned)f), pts), k = 0;
        for (int i = 0; i < n; i++) if (k < shape_nverts[f] && pts[i][0] == shape_vx[f][k] && pts[i][1] == -shape_vy[f][k]) k++;
        CHECK_EQ(k, shape_nverts[f]); CHECK_EQ(pts[0][0], pts[n - 1][0]); CHECK_EQ(pts[0][1], pts[n - 1][1]);
    }
    for (int i = 0; i < 3; i++) CHECK_EQ(m->ram[S("rayons") + (unsigned)i], shape_radii[i]);
    for (int a = 0; a < 32; a++) {
        CHECK_EQ((int8_t)m->ram[S("pousse") + 2 * (unsigned)a], ship_thrx[a]); CHECK_EQ((int8_t)m->ram[S("pousse") + 2 * (unsigned)a + 1], -ship_thry[a]);
        int n = parcours((unsigned)mot(S("vai_l") + 2 * (unsigned)a), pts), nez = 0;
        for (int i = 0; i < n; i++) nez |= pts[i][0] == ship_thrx[a] && pts[i][1] == -ship_thry[a];
        CHECK(nez);
    }
    /* tout ce qui se dessine à cheval sur un coin ressort des quatre côtés, puis s'efface sans reste */
    commence(); seul(); ast(5)[0] = 0; pose_ast(0, 2, 1, 0, 0); met("invinc", 255); pas(1, 0); met("invinc", 255); pas(1, 0);
    int c[4] = {0}; for (int y = -20; y < 20; y++) for (int x = -20; x < 20; x++) c[(x < 0) + 2 * (y < 0)] += point(x, y) == 0;
    for (int i = 0; i < 4; i++) CHECK(c[i] > 8);
    copie("coin");
}

/* ---------- règles ---------- */
static void regles(void)
{
    allume(); CHECK(au_titre()); CHECK(compte(6, 188, 226) > 300); pas(20, 0); copie("titre");
    uint8_t avant[6 * L_AST]; memcpy(avant, ast(0), sizeof avant); pas(20, 0); CHECK(memcmp(avant, ast(0), sizeof avant)); CHECK_EQ(restent(), 3);
    commence(); CHECK_EQ(o("vies"), 3); CHECK_EQ(score(), 0); CHECK_EQ(restent(), 3); CHECK_EQ(o("vague"), 1); CHECK_EQ(vais()[1], 128); CHECK_EQ(vais()[3], 128);
    pas(10, 0); copie("jeu"); garde();

    /* rotation : un pas de 11,25 degrés, dans les deux sens, en faisant le tour */
    seul(); pas(1, DROITE); CHECK_EQ(o("angle"), 1); pas(3, GAUCHE); CHECK_EQ(o("angle"), 30); pas(32, DROITE); CHECK_EQ(o("angle"), 30);

    /* poussée : mêmes nombres qu'AsteroNeo, avec frottement et limite */
    static const int angles[5] = {0, 8, 16, 24, 5};
    for (int k = 0; k < 5; k++) {
        repart(); seul(); met("angle", angles[k]); int vx = 0, vy = 0, x = 0x8000, y = 0x8000;
        for (int i = 0; i < 60; i++) {
            pas(1, i < 40 ? POUSSE : 0); ast(5)[1] = (uint8_t)(vais()[1] + 128);
            if (i < 40) { vx += ship_thrx[angles[k]] * 64; vy -= ship_thry[angles[k]] * 64; }
            vx -= vx >> 4; vy -= vy >> 4;
            vx = limite(vx); vy = limite(vy);
            x = (x + vx) & 0xFFFF; y = (y + vy) & 0xFFFF;
            CHECK_EQ(smot(S("vais") + 5), vx); CHECK_EQ(smot(S("vais") + 7), vy); CHECK_EQ(mot(S("vais") + 1), x); CHECK_EQ(mot(S("vais") + 3), y);
            if (failures) return;
        }
    }

    /* tir : quatre torpilles au plus, quinze pas de vie, 12 points par pas vers le haut ; tir continu si la touche reste enfoncée */
    repart(); seul(); pas(1, TIR); CHECK_EQ(obus(0)[0], 14); CHECK_EQ(obus(0)[2], 140); pas(5, 0); CHECK_EQ(obus(0)[2], 200); CHECK_EQ(compte(1, 0, 240), 4);
    pas(9, 0); CHECK_EQ(obus(0)[0], 0); pas(1, 0); CHECK_EQ(compte(1, 0, 240), 0);
    pas(9, TIR); int n = 0; for (int i = 0; i < 4; i++) n += obus(i)[0] > 0; CHECK_EQ(n, 4); CHECK_EQ(obus(4)[0], 0);

    /* vagues : 3, 4, 5 puis toujours 5 gros, venus des bords, vitesses 96 ou 192 */
    static const int nb[5] = {3, 4, 5, 5, 5};
    repart(); for (int v = 0; v < 5; v++) {
        CHECK_EQ(o("vague"), v + 1); CHECK_EQ(restent(), nb[v]);
        if (v) for (int i = 0; i < nb[v]; i++) {
            const uint8_t *a = ast(i); unsigned p = S("asts") + L_AST * (unsigned)i; CHECK_EQ(a[9], 2); CHECK(a[10] < 4);
            CHECK(a[1] == 16 || a[1] == 236 || a[3] == 24 || a[3] == 232);
            CHECK(abs(smot(p + 5)) == 96 || abs(smot(p + 5)) == 192); CHECK(abs(smot(p + 7)) == 96 || abs(smot(p + 7)) == 192);
        }
        vide(); pas(1, 0);
    }
    CHECK_EQ(o("vite"), 10); met("vague", 98); for (int i = 0; i < 3; i++) { vide(); pas(1, 0); } CHECK_EQ(o("vague"), 99); CHECK(!memcmp(m->ram + S("h_vague"), "99", 2));

    /* hyperespace : à l'appui seulement, mortel une fois sur quatre environ, jamais au bord */
    int morts = 0, sauts = 0;
    for (int g = 1; g < 256; g++) {
        repart(); seul(); met("hasard", g); pas(1, SAUT);
        if (o("vies") == 2) { morts++; CHECK_EQ(vais()[1], 128); }
        else { sauts++; CHECK(vais()[1] >= 20 && vais()[1] <= 235 && vais()[3] >= 20 && vais()[3] <= 235); }
        int x = vais()[1], v = o("vies"); met("hyp_c", 0); pas(3, SAUT); CHECK_EQ(vais()[1], x); CHECK_EQ(o("vies"), v);
        if (failures) return;
    }
    printf("hyperespace : %d morts pour %d essais\n", morts, morts + sauts); CHECK(morts >= 55 && morts <= 72);
    repart(); seul(); met("hasard", 0xFF); pas(1, SAUT); pas(1, 0); int x = vais()[1]; pas(1, SAUT); CHECK_EQ(vais()[1], x);     /* délai entre deux sauts */

    /* manette 1 */
    static const struct { int joy, ou; } man[3] = {{JOY_RIGHT, 1}, {JOY_LEFT, 31}, {0, 0}};
    for (int k = 0; k < 3; k++) { repart(); seul(); m->joy[0] = (uint8_t)man[k].joy; pas(1, 0); CHECK_EQ(o("angle"), man[k].ou); }
    repart(); seul(); m->joy[0] = JOY_UP | JOY_FIRE; pas(1, 0); CHECK(smot(S("vais") + 7) > 0); CHECK(obus(0)[0]);
    repart(); seul(); m->joy[0] = JOY_DOWN; pas(1, 0); CHECK(o("hyp_c") > 0); m->joy[0] = 0;

    /* points : un vaisseau de plus tous les 10 000 */
    repart(); seul(); score_a(0, 0x99, 0x80); pose_ast(0, 2, 0, 60, 200); pose_obus(0, 60, 200); pas(1, 0);
    CHECK_EQ(score(), 10000); CHECK_EQ(o("vies"), 4); pas(1, 0); CHECK(!memcmp(m->ram + S("h_score"), "010000", 6));
    copie("vie");
}

/* ---------- chocs et morceaux ---------- */
static void chocs(void)
{
    allume(); commence(); garde();
    /* chaque taille : points, trois morceaux d'une taille de moins, vitesses bornées */
    static const int pts[3] = {100, 50, 20};
    for (int t = 0; t < 3; t++) for (int g = 1; g < 256; g += 7) {
        repart(); seul(); met("hasard", g); pose_ast(0, t, 3, 60, 200); pose_obus(1, 61, 200); pas(1, 0);
        CHECK_EQ(score(), pts[t]); CHECK_EQ(obus(1)[0], 0); CHECK_EQ(restent(), t ? 4 : 1); CHECK_EQ(o("ecl_t"), 3);
        if (t) for (int i = 0; i < 3; i++) {
            unsigned p = S("asts") + L_AST * (unsigned)i; CHECK_EQ(ast(i)[9], t - 1); CHECK_EQ(ast(i)[10], i); CHECK_EQ(ast(i)[1], 60); CHECK_EQ(ast(i)[3], 200);
            for (unsigned k = 5; k < 9; k += 2) { int v = abs(smot(p + k)); CHECK(v == 0 || (v >= 128 && v <= 576)); }
        }
        if (failures) return;
    }
    /* sans place, moins de morceaux */
    repart(); vide(); for (int i = 0; i < 5; i++) pose_ast(i, 2, 0, 30 + 40 * i, 220); pose_obus(0, 30, 220); pas(1, 0); CHECK_EQ(restent(), 6);
    repart(); vide(); for (int i = 0; i < 6; i++) pose_ast(i, 2, 0, 30 + 36 * i, 220); pose_obus(0, 30, 220); pas(1, 0); CHECK_EQ(restent(), 6); CHECK_EQ(ast(0)[9], 1);

    /* portée d'un tir : rayon + 1 sur chaque axe, par-dessus les bords aussi */
    for (int t = 0; t < 3; t++) for (int c = 0; c < 2; c++) for (int d = -24; d <= 24; d++) for (int axe = 0; axe < 2; axe++) {
        repart(); vide(); int x = c ? 2 : 80, y = c ? 253 : 200; pose_ast(0, t, 0, x, y); pose_obus(0, axe ? x + d : x, axe ? y : y + d); pas(1, 0);
        CHECK_EQ(score() > 0, abs(d) <= shape_radii[t] + 1); if (failures) return;
    }
    /* vaisseau contre astéroïde : rayon + 6 ; une vie, retour au centre, débris, invincible soixante pas */
    for (int t = 0; t < 3; t++) for (int d = 0; d < 30; d++) {
        repart(); vide(); pose_ast(0, t, 0, 128 + d, 128); pas(1, 0); CHECK_EQ(o("vies"), abs(d) <= shape_radii[t] + 6 ? 2 : 3); if (failures) return;
    }
    repart(); vide(); vais()[1] = 40; pose_ast(0, 2, 0, 40, 128); pas(1, 0);
    CHECK_EQ(vais()[1], 128); CHECK_EQ(o("vies"), 2); CHECK_EQ(restent(), 1); CHECK_EQ(o("invinc"), 59); int d = 0; for (int i = 0; i < 6; i++) d += m->ram[S("deb_t") + 9 * (unsigned)i] > 0; CHECK_EQ(d, 6);
    pas(6, 0); copie("debris"); ast(0)[1] = 128; pas(50, 0); CHECK_EQ(o("vies"), 2); pas(6, 0); CHECK_EQ(o("vies"), 1);

    /* tir de la soucoupe : tue le vaisseau, casse un astéroïde sans rapporter de points */
    repart(); seul(); pose_obus(4, 130, 126); pas(1, 0); CHECK_EQ(o("vies"), 2); CHECK_EQ(obus(4)[0], 0);
    repart(); seul(); pose_ast(0, 2, 0, 60, 200); pose_obus(4, 60, 200); pas(1, 0); CHECK_EQ(o("vies"), 3); CHECK_EQ(score(), 0); CHECK_EQ(restent(), 4);
}

/* ---------- soucoupe ---------- */
static void soucoupe(void)
{
    allume(); commence(); garde();
    /* elle vient d'un bord, traverse et sort, sans quitter sa bande ; elle tire */
    int cotes[2] = {0}, tirs = 0;
    for (int g = 1; g < 60; g += 6) {
        repart(); seul(); met("hasard", g); met("sou_t", 0); met("invinc", 255); pas(1, 0); CHECK(souc()[0]); cotes[souc()[1] > 128]++;
        int n = 0; for (; n < 400 && souc()[0]; n++) { met("invinc", 255); met("vies", 3); pas(1, 0); tirs += obus(4)[0] == 29; CHECK(!souc()[0] || (souc()[3] >= 30 && souc()[3] <= 225 && souc()[1] >= 9 && souc()[1] <= 246)); }
        CHECK(n >= 235 && n <= 240); if (failures) return;
    }
    CHECK(cotes[0] && cotes[1]); CHECK(tirs > 30);
    /* petites : jamais avant 5 000 points, plus fréquentes ensuite */
    static const int sc[4][2] = {{0, 0}, {0, 0x49}, {0, 0x50}, {1, 0}}; int petites[4] = {0};
    for (int k = 0; k < 4; k++) for (int g = 1; g < 256; g++) { repart(); seul(); score_a(sc[k][0], sc[k][1], 0); met("hasard", g); met("sou_t", 0); pas(1, 0); CHECK(souc()[0]); petites[k] += o("sou_k"); if (failures) return; }
    printf("petites soucoupes sur 255 : %d, %d, %d, %d\n", petites[0], petites[1], petites[2], petites[3]);
    CHECK_EQ(petites[0] + petites[1], 0); CHECK(petites[2] > 60 && petites[2] < 95); CHECK(petites[3] > 110 && petites[3] < 145);
    /* pas de soucoupe juste après un astéroïde touché, ni sur un terrain vide */
    repart(); seul(); met("sou_t", 0); met("pause_s", 20); pas(19, 0); CHECK_EQ(souc()[0], 0); pas(2, 0); CHECK(souc()[0]);

    /* la petite vise le vaisseau, par le plus court chemin, et mieux après 35 000 points */
    static const int ou[4][4] = {{60, 200, 1, -1}, {200, 60, -1, 1}, {128, 60, 0, 1}, {60, 128, 1, 0}}; int juste[2] = {0};
    for (int k = 0; k < 2; k++) for (int p = 0; p < 4; p++) for (int g = 1; g < 256; g += 2) {
        repart(); seul(); score_a(k ? 3 : 1, k ? 0x50 : 0, 0); uint8_t *u = souc(); u[0] = 1; u[1] = (uint8_t)ou[p][0]; u[3] = (uint8_t)ou[p][1]; met("sou_k", 1); met("sou_vx", 0); met("sou_vy", 0); met("sou_d", 9); met("sou_f", 0); met("hasard", g);
        pas(1, 0); int vx = (int8_t)obus(4)[3], vy = (int8_t)obus(4)[4]; CHECK(vx || vy); CHECK(vx % 4 == 0 && vy % 4 == 0); juste[k] += vx == 4 * ou[p][2] && vy == 4 * ou[p][3]; if (failures) return;
    }
    printf("tirs justes de la petite soucoupe sur 512 : %d, puis %d\n", juste[0], juste[1]); CHECK(juste[0] > 200 && juste[0] < 420); CHECK(juste[1] > 440);

    /* abattue : 200 ou 1 000 points ; éperonnée : une vie */
    for (int k = 0; k < 2; k++) {
        repart(); seul(); uint8_t *u = souc(); u[0] = 1; u[1] = 60; u[3] = 200; met("sou_k", k); met("sou_vx", 1); met("sou_f", 30); pas(2, 0); if (!k) copie("soucoupe"); CHECK(compte(2, 150, 240) > 20); pose_obus(2, 62, 200); pas(1, 0);
        CHECK_EQ(score(), k ? 1000 : 200); CHECK_EQ(souc()[0], 0); pas(1, 0); CHECK_EQ(compte(2, 0, 256), 0);
        repart(); seul(); u = souc(); u[0] = 1; u[1] = 128; u[3] = 130; met("sou_k", k); met("sou_f", 30); pas(1, 0); CHECK_EQ(o("vies"), 2); CHECK_EQ(souc()[0], 0); CHECK_EQ(score(), 0);
    }
}

/* ---------- fin de partie et tableau ---------- */
static int rang(int i) { const uint8_t *p = m->ram + S("top") + 6 * i; int n = 0; for (int k = 0; k < 3; k++) n = n * 100 + (p[k] >> 4) * 10 + (p[k] & 15); return n; }
static void signe(const char *n)                             /* saisit trois initiales, une fois l'écran de saisie venu */
{
    for (int i = 0; i < 300 && mot(S("page2")) != (int)S("p_saisie"); i++) pas(1, 0);
    CHECK_EQ(mot(S("page2")), S("p_saisie")); pas(2, 0);
    for (int k = 0; k < 3; k++) {
        CHECK_EQ(o("sai_n"), 3 - k);
        for (int i = 0; i < 200 && m->ram[S("t_init") + (unsigned)k] != n[k]; i++) pas(1, DROITE);
        CHECK_EQ(m->ram[S("t_init") + (unsigned)k], n[k]); if (k == 2) copie("initiales");
        pas(1, TIR); pas(2, 0);
    }
    CHECK_EQ(o("sai_n"), 0); CHECK_EQ(mot(S("page2")), S("p_top"));
}
static const char *paraphe(int i) { static char s3[4]; memcpy(s3, m->ram + S("top") + 6 * i + 3, 3); return s3; }
static int teinte(int i) { return m->ram[S("p_top_l") + 19 * (unsigned)i + 1]; }
static void tue(void) { seul(); met("vies", 1); pose_ast(0, 0, 0, vais()[1], vais()[3]); pas(1, TIR); CHECK_EQ(o("fini"), 1); }
static void fin(void)
{
    allume(); static const int defaut[5] = {1000, 500, 200, 100, 50}; for (int i = 0; i < 5; i++) CHECK_EQ(rang(i), defaut[i]);
    commence(); score_a(0, 0x03, 0x20); tue();
    CHECK_EQ(rang(2), 320); CHECK_EQ(rang(3), 200); CHECK_EQ(rang(4), 100);
    pas(37, TIR); CHECK_EQ(mot(S("page2")), 0); pas(3, TIR); CHECK_EQ(mot(S("page2")), S("p_fini")); copie("fini");
    pas(130, TIR); CHECK_EQ(mot(S("page2")), S("p_saisie")); CHECK_EQ(o("sai_n"), 3); pas(20, TIR); CHECK_EQ(o("sai_n"), 3);     /* le tir tenu depuis la mort ne valide rien */
    signe("BMZ"); CHECK(!memcmp(m->ram + S("p_top_l") + 2 * 19 + 4, "3  000320  BMZ", 15)); CHECK(!strcmp(paraphe(2), "BMZ")); CHECK_EQ(teinte(2), 0x41); CHECK_EQ(teinte(0), 0x44);
    pas(20, 0); CHECK_EQ(mot(S("page3")), S("p_encore")); copie("tableau");
    pas(2, TIR); CHECK(en_jeu()); CHECK_EQ(o("fini"), 0); CHECK_EQ(score(), 0); CHECK_EQ(o("vies"), 3); CHECK_EQ(restent(), 3); CHECK_EQ(o("vague"), 1); CHECK_EQ(mot(S("page2")), 0);
    /* deuxième partie : premier rang ; Échap revient au titre ; égalité : le plus ancien reste devant */
    score_a(0x12, 0x34, 0x50); tue(); CHECK_EQ(rang(0), 123450); CHECK_EQ(rang(1), 1000); CHECK_EQ(rang(3), 320); signe("AAA"); CHECK(!strcmp(paraphe(3), "BMZ")); pas(5, 0); pas(2, ECHAP); CHECK(au_titre());
    commence(); score_a(0x12, 0x34, 0x50); tue(); signe("CDE"); CHECK_EQ(rang(0), 123450); CHECK_EQ(rang(1), 123450); CHECK(!strcmp(paraphe(0), "AAA")); CHECK(!strcmp(paraphe(1), "CDE")); CHECK_EQ(teinte(0), 0x44); CHECK_EQ(teinte(1), 0x41);
    /* score trop faible : pas de saisie */
    pas(5, 0); pas(2, ECHAP); commence(); score_a(0, 0, 0x20); tue(); CHECK_EQ(rang(4), 320); for (int i = 0; i < 5; i++) CHECK_EQ(teinte(i), 0x44);
    pas(200, 0); CHECK_EQ(mot(S("page2")), S("p_top")); CHECK_EQ(mot(S("page3")), S("p_encore"));
    CHECK(!souc()[0]); for (int i = 0; i < 300; i++) { pas(1, 0); CHECK(!souc()[0]); }           /* pas de soucoupe après la fin */
    /* de A, la gauche va à Z, et la droite en revient */
    pas(2, ECHAP); commence(); score_a(0x20, 0, 0); tue(); for (int i = 0; i < 300 && mot(S("page2")) != (int)S("p_saisie"); i++) pas(1, 0);
    pas(2, 0); pas(1, GAUCHE); CHECK_EQ(m->ram[S("t_init")], 'Z'); pas(6, 0); pas(1, DROITE); CHECK_EQ(m->ram[S("t_init")], 'A');
}

/* ---------- attente : titre, tableau, démonstration, et retour ---------- */
static int vol(int v) { return m->ay.reg[8 + v] & 15; }
static int muettes(void) { return !((m->ay.reg[8] | m->ay.reg[9] | m->ay.reg[10]) & 15); }
static void attente(void)
{
    allume(); CHECK(au_titre()); pas(12, 0); copie("titre");
    /* logo, barème et textes effacés à la main : tout se retrace */
    int plein = compte(6, 188, 226); for (int y = 90; y < 226; y++) for (int x = 0; x < 256; x++) m->gdp.vram[(255 - y) << 8 | x] = 0xF;
    pas(30, 0); CHECK(compte(6, 188, 226) > plein * 9 / 10); CHECK(compte(2, 108, 150) > 60); CHECK(compte(0, 108, 150) > 80);
    int n = 0; for (; n < 300 && au_titre(); n++) pas(1, 0);
    CHECK_EQ(mot(S("page1")), S("p_top")); CHECK(!memcmp(m->ram + S("p_top_l") + 4, "1  001000  SQL", 15)); pas(5, 0); copie("renommee"); CHECK_EQ(compte(6, 0, 256), 0);
    for (n = 0; n < 300 && !o("demo"); n++) pas(1, 0);
    CHECK(n > 185 && n < 200); CHECK(en_jeu()); CHECK_EQ(mot(S("page2")), S("p_demo")); garde();

    /* la démonstration joue, se tait, marque des points, puis rend la main au titre sans toucher au tableau */
    int bouge = 0, tirs = 0, points = 0, parties = 0; long duree = 0;
    for (int g = 1; g < 200; g += 40) {
        repart(); met("hasard", g); parties++;
        for (n = 0; n < 800 && o("demo"); n++) { pas(1, 0); if (!o("demo")) break; bouge |= o("angle") != 0; tirs |= obus(0)[0]; if (score() > points) points = score(); CHECK(muettes()); if (g == 1 && n == 150) copie("demo"); if (failures) return; }
        duree += n; CHECK(!o("demo")); CHECK(au_titre()); CHECK_EQ(rang(0), 1000); CHECK_EQ(rang(4), 50); CHECK(muettes());
    }
    printf("démonstration : %ld pas en moyenne, %d points au mieux\n", duree / parties, points); CHECK(bouge && tirs); CHECK(points >= 200); CHECK(duree / parties > 250);
    CHECK_EQ(mot(S("retards")), 0);
    /* un tir lance une vraie partie, Échap ramène au titre */
    repart(); pas(20, 0); pas(1, TIR); pas(2, 0); CHECK_EQ(o("demo"), 0); CHECK(en_jeu()); CHECK_EQ(score(), 0); CHECK_EQ(o("vies"), 3); CHECK_EQ(mot(S("page2")), 0); CHECK_EQ(mot(S("page3")), 0);
    repart(); pas(20, 0); pas(1, ECHAP); CHECK(au_titre());
    /* depuis le tableau aussi */
    pas(255, 0); CHECK_EQ(mot(S("page1")), S("p_top")); commence();
}

/* ---------- pause et abandon ---------- */
static void tape(int code) { tenue = code; pas(2, 0); tenue = -1; key_set(m, code & 7, code >> 3, false); pas(3, 0); }
static void test_pause(void)
{
    static uint8_t avant[0x300];
    allume(); commence(); met("bat_t", 0); pas(1, 0); garde();
    for (int k = 0; k < 2; k++) {                            /* P, puis Échap, mettent en pause : rien ne bouge, rien ne sonne */
        repart(); met("sou_t", 0); pas(3, 0); tape(k ? 10 : 48); CHECK_EQ(o("fige"), 1); CHECK_EQ(mot(S("page2")), S("p_pause")); copie("pause");
        memcpy(avant, vais(), S("var_fin") - S("vais")); pas(60, GAUCHE | TIR | POUSSE | SAUT); CHECK(!memcmp(avant, vais(), S("var_fin") - S("vais"))); CHECK(muettes());
        tape(48); CHECK_EQ(o("fige"), 0); CHECK_EQ(mot(S("page2")), 0); CHECK(memcmp(avant, vais(), S("var_fin") - S("vais"))); CHECK_EQ(o("fini"), 0); CHECK_EQ(o("vies"), 3); pas(6, 0); CHECK_EQ(compte(1, 140, 200), 0);
        CHECK(vol(2) > 0);                                   /* la soucoupe reprend */
    }
    /* abandon : la partie finit, le score compte */
    repart(); seul(); score_a(0, 0x40, 0); tape(48); tape(10); CHECK_EQ(o("fini"), 1); CHECK_EQ(o("vies"), 0); CHECK_EQ(rang(0), 4000); signe("ZZZ"); pas(5, 0); pas(2, ECHAP); CHECK(au_titre());
    /* pas de pause en démonstration ni après la fin */
    for (int i = 0; i < 600 && !o("demo"); i++) pas(1, 0);
    CHECK(o("demo")); tape(48); CHECK_EQ(o("fige"), 0); CHECK(o("demo"));
}

/* ---------- choix des touches ---------- */
static void frappe(int r, int b) { tenue = 8 * b + r; pas(3, 0); tenue = -1; key_set(m, r, b, false); pas(3, 0); }
static void regle(void) { pas(2, 0); key_set(m, 5, 5, true); pas(1, 0); images(20, 0); key_set(m, 5, 5, false); images(20, 0); CHECK_EQ(mot(S("page1")), S("p_regl")); }
static const char *nom(int i) { static char t[7]; memcpy(t, m->ram + S("p_nom") + 25 * (unsigned)i, 6); return t; }
static void test_touches(void)
{
    allume(); regle(); copie("touches"); garde();
    static const char *noms[5] = {"GAUCHE", "DROITE", "HAUT  ", "ESPACE", "BAS   "}; for (int i = 0; i < 5; i++) CHECK(!strcmp(nom(i), noms[i]));
    /* Q, D, Z, entrée, X ; D déjà pris est refusé pour la poussée */
    frappe(6, 2); CHECK(!strcmp(nom(0), "Q     ")); frappe(6, 3); CHECK_EQ(o("n1"), 2); frappe(6, 3); CHECK_EQ(o("n1"), 2); frappe(1, 2); frappe(2, 7); CHECK(!strcmp(nom(3), "ENTREE"));
    frappe(4, 2); images(20, 0); CHECK(au_titre());
    static const int codes[5] = {22, 30, 17, 58, 20}; for (int i = 0; i < 5; i++) CHECK_EQ(m->ram[S("tk") + (unsigned)i], codes[i]);
    pas(2, 0); pas(3, TIR); CHECK(au_titre()); key_set(m, 2, 7, true); pas(1, 0); key_set(m, 2, 7, false); pas(2, 0); CHECK(en_jeu());
    seul(); key_set(m, 6, 3, true); pas(2, 0); CHECK_EQ(o("angle"), 2); key_set(m, 6, 3, false); key_set(m, 1, 2, true); pas(1, 0); CHECK(smot(S("vais") + 5) > 0); key_set(m, 1, 2, false);
    pas(3, DROITE); CHECK_EQ(o("angle"), 2);
    /* Échap au milieu : rien n'a changé */
    repart(); frappe(6, 2); frappe(6, 3); key_set(m, 2, 1, true); images(12, ECHAP); images(20, 0); CHECK(au_titre()); static const int d[5] = {61, 62, 56, 36, 63}; for (int i = 0; i < 5; i++) CHECK_EQ(m->ram[S("tk") + (unsigned)i], d[i]);
    /* chaque touche nommée se reconnaît */
    int nb = 0; for (int c = 8; c < 64; c++) { repart(); int k = m->ram[S("noms") + (unsigned)c]; if (!k) { frappe(c & 7, c >> 3); if (c != 10) CHECK_EQ(o("n1"), 0); continue; } nb++; int pris = c == 62 || c == 56 || c == 36 || c == 63; frappe(c & 7, c >> 3); CHECK_EQ(o("n1"), !pris); if (!pris) CHECK_EQ(m->ram[S("tk")], c); }
    printf("touches nommées : %d\n", nb); CHECK_EQ(nb, 47);
}

/* ---------- sons ---------- */
static int per(int v) { return m->ay.reg[2 * v] | (m->ay.reg[2 * v + 1] & 15) << 8; }
static void sons(void)
{
    /* titre : l'air se joue une fois, deux voies à l'octave, un peu plus de sept secondes, puis se tait */
    allume(); int n = 0, notes = 0, avant = 0;
    for (; n < 700 && mot(S("voix")); n++) { images(1, 0); if (vol(0)) { CHECK_EQ(vol(1) > 0, 1); CHECK(abs(per(1) - 2 * per(0)) <= 1); } if (vol(0) && per(0) != avant) { notes++; avant = per(0); } }
    printf("air du titre : %d images après le démarrage, %d notes\n", n, notes); CHECK(n > 150 && n < 450); images(5, 0); CHECK_EQ(vol(0) + vol(1) + vol(2), 0);
    commence(); garde();
    /* chaque effet sonne, sur bruit ou note, puis finit */
    static const struct { const char *nom; int bruit, note, min, max; } fx[] = {{"s_tir", 1, 0, 10, 18}, {"s_petit", 1, 0, 30, 36}, {"s_moyen", 1, 0, 38, 44}, {"s_gros", 1, 0, 47, 53}, {"s_hyper", 0, 1, 25, 31}, {"s_vie", 0, 1, 17, 23}, {"s_pousse", 1, 1, 9, 15}};
    for (unsigned k = 0; k < sizeof fx / sizeof *fx; k++) {
        repart(); seul(); met("bat_t", 200); met2(S("voix"), (int)S(fx[k].nom)); met("voix", S(fx[k].nom) >> 8); m->ram[S("voix") + 2] = 1; images(2, 0);
        CHECK(vol(0) > 0); CHECK_EQ(!(m->ay.reg[7] & 8), fx[k].bruit); CHECK_EQ(!(m->ay.reg[7] & 1), fx[k].note); CHECK_EQ(m->ay.reg[7] & 0xC0, 0);
        int d = 0; for (; d < 100 && vol(0); d++) images(1, 0);
        CHECK(d >= fx[k].min && d <= fx[k].max);
    }
    /* en jeu : tir, poussée, casse ; battement de plus en plus rapide */
    repart(); seul(); met("bat_t", 99); pas(2, TIR); CHECK(vol(0) > 0); CHECK_EQ(m->ay.reg[6] & 31, 5);
    repart(); seul(); met("bat_t", 99); pas(2, POUSSE); CHECK(vol(0) > 0); CHECK_EQ(per(0), 0x536);
    static const int nb[3] = {1, 2, 5}, attendu[3] = {7, 14, 22};
    for (int k = 0; k < 3; k++) {
        repart(); vide(); for (int i = 0; i < nb[k]; i++) pose_ast(i, 0, 0, 20 + 30 * i, 20); met("bat_t", 0); pas(1, 0); int p = 0, b = o("bat_n"); for (; p < 60 && o("bat_n") == b; p++) pas(1, 0); CHECK_EQ(p, attendu[k]);
    }
    /* soucoupe : son continu tant qu'elle vole, différent pour la petite, coupé quand elle tombe */
    int hauteurs[2] = {0};
    for (int k = 0; k < 2; k++) {
        repart(); seul(); score_a(k, 0, 0); for (int g = 1; g < 200; g++) { met("hasard", g); met("sou_t", 0); pas(1, 0); if (o("sou_k") == k) break; repart(); seul(); score_a(k, 0, 0); }
        CHECK_EQ(o("sou_k"), k); for (int i = 0; i < 60; i++) { images(1, 0); CHECK(vol(2) > 0); if (per(2) > hauteurs[k]) hauteurs[k] = per(2); }
        pose_obus(0, souc()[1], souc()[3]); pas(1, 0); images(2, 0); CHECK_EQ(vol(2), 0);
    }
    CHECK_EQ(hauteurs[0], 137); CHECK_EQ(hauteurs[1], 156);
    /* vaisseau gagné */
    repart(); seul(); score_a(0, 0x99, 0x90); pose_ast(0, 0, 0, 60, 200); pose_obus(0, 60, 200); int vu = 0; for (int i = 0; i < 60; i++) { images(1, 0); vu |= per(0) == 38 && vol(0); } CHECK(vu);
}

/* ---------- aucune trace ne reste à l'écran ---------- */
static void traces(void)
{
    allume(); commence(); srand(1);
    for (int tour = 0; tour < 25; tour++) {
        for (int i = 0; i < 160; i++) { met("vies", 3); if (tour & 1 && !(i & 63)) met("sou_t", 0); pas(1, rand() & (i % 20 ? TIR | POUSSE | DROITE | (tour & 2 ? GAUCHE : 0) : 31)); }
        CHECK_EQ(o("fini"), 0);
        /* on retire tout, sauf un petit astéroïde ; il ne doit rester que lui et la ligne du haut */
        seul(); met("invinc", 255); memset(m->ram + S("deb_t"), 0, 1); for (int i = 0; i < 6; i++) m->ram[S("deb_t") + 9 * (unsigned)i] = 0; met("ecl_t", 0);
        pas(2, 0); met("invinc", 255); pas(8, 0);
        int reste = 0; for (int y = 0; y < 246; y++) for (int x = 0; x < 256; x++) reste += point(x, y) != NOIR && (x > 40 || y > 40);
        CHECK_EQ(reste, 0); CHECK_EQ(compte(3, 0, 256), 0); CHECK_EQ(compte(1, 0, 256), 0);
        if (reste) copie("reste");
        /* ligne du haut entière : mêmes points qu'une ligne fraîche */
        int vert = compte(5, 246, 256), cyan = compte(4, 246, 256); m->ram[S("h_score")] ^= 1; met("vies_v", 0); pas(2, 0); CHECK(abs(compte(4, 246, 256) - cyan) <= 0); CHECK_EQ(compte(5, 246, 256), vert);
        if (failures) return;
        vide(); pas(1, 0);
    }
    /* un texte troué se rebouche, la page effacée ne laisse rien */
    vide(); pas(1, 0); tue(); pas(60, 0); int plein = compte(2, 150, 180); for (int i = 0; i < 256; i++) m->gdp.vram[(255 - 166) << 8 | i] = 0xF;
    pas(12, 0); CHECK(abs(compte(2, 150, 180) - plein) < 25); pas(140, 0); CHECK(compte(2, 150, 178) == 0);
}

/* ---------- joueur automatique : cadence, durée, tenue ---------- */
static void joueur(void)
{
    allume(); commence(); int vagues = 0, v0 = 1, souc_vues = 0, manque = 0, vues = 0, avant = 0; long max = 0;
    for (int i = 0; i < 25000 && vagues < 12; i++) {
        met("vies", 3); if (i % 3000 == 0) score_a(i ? 1 : 0, 0, 0);
        int t = (i & 3) ? 0 : TIR, x = vais()[1], y = vais()[3], bx = 0, by = 0, d0 = 999;
        for (int k = 0; k < NAST; k++) if (ast(k)[0]) { int dx = (int8_t)(ast(k)[1] - x), dy = (int8_t)(ast(k)[3] - y), d = abs(dx) + abs(dy); if (d < d0) { d0 = d; bx = dx; by = dy; } }
        int a = o("angle"), px = ship_thrx[a], py = -ship_thry[a], croix = px * by - py * bx;
        if (croix < 0) t |= DROITE; else if (croix > 0) t |= GAUCHE;
        if (d0 > 90 && i % 7 == 0) t |= POUSSE;
        images(1, t); CHECK(m->cpu.pc >= 0xC100 && m->cpu.pc < S("fin")); CHECK(m->cpu.s > 0xBE00);
        if (o("vague") != v0) { v0 = o("vague"); vagues++; }
        if (souc()[0] && !avant) souc_vues++;
        avant = souc()[0];
        if (i % 25 == 0) { int k = rand() % NAST; if (ast(k)[0]) pose_obus(3, ast(k)[1], ast(k)[3]); }
        if (!o("invinc") && vais()[3] < 235) { int k = 0; for (int j = 0; j < 65536; j++) k += (m->gdp.seen[j] & 15) == 4 && j > 3000; vues++; manque += k < 12; }
        if (i == 700) copie("action");
        if (failures) return;
    }
    (void)max; int retards = mot(S("retards")), total = mot(S("pas"));
    printf("joueur automatique : %d vagues, %d soucoupes, %d pas en retard sur %d ; vaisseau absent de l'écran %d images sur %d\n", vagues, souc_vues, retards, total, manque, vues);
    CHECK_EQ(vagues, 12); CHECK(souc_vues > 2); CHECK(retards * 100 <= total);

    /* pire cas : cinq gros astéroïdes, une soucoupe, tous les tirs, débris */
    vide(); for (int i = 0; i < 6; i++) pose_ast(i, 2, i & 3, 20 + 40 * i, 60), met2(S("asts") + 15u * (unsigned)i + 5, 300);
    int r0 = mot(S("retards")); for (int i = 0; i < 200; i++) {
        met("invinc", 1); for (int k = 0; k < 6; k++) ast(k)[3] = 60; for (int k = 0; k < 5; k++) { uint8_t *b = obus(k); b[0] = 9; b[2] = 200; b[1] += 3; b[3] = b[4] = 0; }
        for (int k = 0; k < 6; k++) { uint8_t *d = m->ram + S("deb_t") + 9 * k; d[0] = 9; d[1] = (uint8_t)(100 + i % 40); d[2] = 128; }
        uint8_t *u = souc(); u[0] = 1; if (u[1] < 20 || u[1] > 230) u[1] = 100; u[3] = 170; met("sou_k", 0); met("sou_vx", 1); pas(1, POUSSE | DROITE);
    }
    CHECK_EQ(mot(S("retards")), r0);
}

/* ---------- cassette et disquette ---------- */
static bool attend_titre(int n) { while (n--) { images(1, 0); if (n % 25 == 0 && m->cpu.pc >= 0xC100 && m->cpu.pc < S("fin") && au_titre() && compte(6, 188, 226) > 300) return true; } return false; }
static void essaie(void) { images(30, 0); commence(); CHECK_EQ(o("vies"), 3); seul(); pose_ast(0, 0, 0, 60, 200); pose_obus(0, 60, 200); pas(1, 0); CHECK_EQ(score(), 100); CHECK_EQ(rang(0), 1000); }
static void cassette(void)
{
    /* mémoire pleine de restes : même départ, par la cartouche puis par la cassette */
    squale_reset(m); memset(m->ram, 0xA5, 0xBE00); CHECK(squale_load_cart(m, fichier("rom"))); CHECK(attend_titre(400)); essaie();
    memset(m->ram, 0xA5, 0xBE00); squale_reset(m); squale_remove_cart(m); CHECK(squale_load_tape(m, fichier("wav"))); images(150, 0); squale_type(m, "e");
    for (int i = 0; i < 100; i++) { type_tick(m); images(1, 0); }
    CHECK(attend_titre(8000)); essaie();
}
static bool copie_fichier(const char *de, const char *vers)
{
    FILE *f = fopen(de, "rb"), *g = fopen(vers, "wb"); int c; bool bon = f && g;
    if (bon) while ((c = fgetc(f)) != EOF) fputc(c, g);
    if (f) fclose(f);
    if (g) fclose(g);
    return bon;
}
static void neuf(const char *rom, const char *d) { squale_free(m); memset(m, 0, sizeof *m); squale_init(m); if (rom) CHECK(squale_load_rom(m, rom)); else squale_open_rom(m); CHECK(squale_load_disk(m, 0, d)); squale_reset(m); }
static sector_t *secteur(int p, int r)
{
    disk_t *d = m->fdc.disk[0];
    for (int h = 0; h < 2; h++) if (d->t[p][h]) for (int i = 0; i < d->t[p][h]->count; i++) if (d->t[p][h]->s[i].r == r) return &d->t[p][h]->s[i];
    return NULL;
}
static uint8_t *entree(const char *nom)                      /* du répertoire */
{
    for (int p = 0, r = 5; p || r; ) {
        sector_t *x = secteur(p, r);
        if (!x) return NULL;
        for (int k = 16; k < 256; k += 24) if (!memcmp(x->data + k, nom, 11)) return x->data + k;
        p = x->data[0]; r = x->data[1];
    }
    return NULL;
}
static sector_t *gardes(void) { uint8_t *e = entree("SQLASTERDAT"); return e ? secteur(e[13], e[14]) : NULL; }
static bool sale(void) { return m->fdc.disk[0]->dirty; }
static void gagne(int milliers) { commence(); score_a(milliers / 10, milliers % 10 << 4, 0); tue(); signe("BAC"); }
static void retour(void) { pas(5, 0); pas(2, ECHAP); CHECK(au_titre()); }
static void garde_scores(const char *rom, const char *essai)
{
    CHECK(copie_fichier(fichier("imd"), essai)); neuf(rom, essai); CHECK(attend_titre(6000)); essaie(); CHECK(!sale()); CHECK_EQ(o("surdisk"), 1);
    /* un score et des touches s'écrivent, et reviennent après extinction */
    neuf(rom, essai); CHECK(attend_titre(6000)); images(60, 0); gagne(12); CHECK_EQ(o("rate"), 0); CHECK(sale()); CHECK_EQ(rang(0), 12000); copie("garde"); CHECK_EQ(compte(5, 28, 40), 0); retour();
    regle(); frappe(6, 2); frappe(6, 7); frappe(1, 2); frappe(4, 4); frappe(4, 2); images(100, 0); CHECK(au_titre()); CHECK_EQ(o("rate"), 0);
    uint8_t tout[35]; memcpy(tout, m->ram + S("top"), 35); CHECK_EQ(tout[30], 22); CHECK(!memcmp(gardes()->data + 12, tout, 35)); CHECK(squale_eject(m, 0));
    char ordre[120]; snprintf(ordre, sizeof ordre, "build/disque controler %s > /dev/null", essai); CHECK_EQ(system(ordre), 0);
    neuf(rom, essai); CHECK(attend_titre(6000)); CHECK(!memcmp(m->ram + S("top"), tout, 35)); CHECK(!sale()); images(60, 0);
    /* score trop faible : rien d'écrit */
    commence(); tue(); pas(200, 0); CHECK(!sale()); retour();
    /* protégée, fichier d'un autre, ou absente : échec signalé, le jeu continue */
    m->fdc.disk[0]->protect = true; gagne(13); CHECK_EQ(o("rate"), 1); CHECK(!sale()); CHECK_EQ(rang(0), 13000); CHECK_EQ(compte(3, 0, 40), 0); m->fdc.disk[0]->protect = false; retour();
    gardes()->data[4] = 'X'; gagne(14); CHECK_EQ(o("rate"), 1); CHECK(!sale()); gardes()->data[4] = 'S'; retour();
    memcpy(entree("SQLASTERDAT"), "AUTRE   DAT", 11); gagne(15); CHECK_EQ(o("rate"), 1); CHECK(!sale()); memcpy(entree("AUTRE   DAT"), "SQLASTERDAT", 11); retour();
    if (!rom) { disk_t *ote = m->fdc.disk[0]; m->fdc.disk[0] = NULL; gagne(16); CHECK_EQ(o("rate"), 1); m->fdc.disk[0] = ote; retour(); }      /* le moniteur d'origine, lui, attend la disquette */
    /* tableau abîmé : ignoré ; secteur illisible : ignoré, puis récrit */
    gagne(17); CHECK_EQ(o("rate"), 0); gardes()->data[13] ^= 1; CHECK(squale_eject(m, 0)); neuf(rom, essai); CHECK(attend_titre(6000)); CHECK_EQ(rang(0), 1000); CHECK_EQ(m->ram[S("tk")], 61);
    gardes()->bad = true; m->fdc.disk[0]->dirty = true; CHECK(squale_eject(m, 0)); neuf(rom, essai); CHECK(attend_titre(6000)); CHECK_EQ(rang(0), 1000); images(60, 0);
    gagne(18); CHECK_EQ(o("rate"), 0); CHECK(!gardes()->bad); CHECK_EQ(gardes()->data[12], 0x01); CHECK_EQ(gardes()->data[13], 0x80);
}
static void disquette(void) { garde_scores(NULL, "build/essai.imd"); puts("disquette, moniteur libre : essayé"); }
static void origine(void)
{
    const char *rom = "../Phosquale/roms/sqmon_2r1.bin";
    if (access(rom, R_OK)) { puts("disquette, moniteur d'origine : absent, pas essayé"); return; }
    garde_scores(rom, "build/essai2.imd"); puts("disquette, moniteur d'origine : essayé");
}
static void sqdos(void)
{
    const char *essai = "build/essai3.imd", *dos = "../Phosquale/build/dos/systeme.imd";
    if (access(dos, R_OK)) puts("disquette, SQDOS : absent, pas essayé");
    else {
        CHECK(copie_fichier(dos, essai)); CHECK_EQ(system("build/disque ajouter build/essai3.imd -b build/SQLASTER.CMD SQLASTER.CMD > /dev/null && build/disque ajouter build/essai3.imd -b build/vierge.dat SQLASTER.DAT > /dev/null"), 0);
        neuf(NULL, essai); images(1000, 0); squale_type(m, "\n"); for (int i = 0; i < 400; i++) { type_tick(m); squale_frame(m); m->audio_len = 0; }
        squale_type(m, "SQLASTER\n"); for (int i = 0; i < 400; i++) { type_tick(m); squale_frame(m); m->audio_len = 0; }
        CHECK(attend_titre(6000)); images(60, 0); gagne(21); CHECK_EQ(o("rate"), 0); CHECK_EQ(gardes()->data[12], 0x02); CHECK(squale_eject(m, 0));
        CHECK_EQ(system("build/disque controler build/essai3.imd > /dev/null"), 0); puts("disquette, SQDOS : essayé");
    }
    /* par la cartouche, rien ne touche à la disquette présente */
    CHECK(copie_fichier(fichier("imd"), essai)); squale_free(m); memset(m, 0, sizeof *m); squale_init(m); squale_open_rom(m); CHECK(squale_load_disk(m, 0, essai)); allume(); gagne(19); CHECK_EQ(rang(0), 19000); CHECK(!sale()); CHECK_EQ(o("surdisk"), 0);
}

int main(int c, char **v)
{
    static const struct { const char *nom; void (*f)(void); } suites[] = {{"formes", formes}, {"regles", regles}, {"chocs", chocs}, {"soucoupe", soucoupe}, {"fin", fin}, {"attente", attente}, {"pause", test_pause}, {"touches", test_touches},
        {"sons", sons}, {"traces", traces}, {"joueur", joueur}, {"cassette", cassette}, {"disquette", disquette}, {"origine", origine}, {"sqdos", sqdos}};
    if (c < 3) return 2;
    snprintf(base, sizeof base, "%s", v[2]);
    FILE *f = fopen(fichier("sym"), "r");
    if (!f) return 2;
    while (ns < 2048 && fscanf(f, "%31s %x", s[ns].nom, &s[ns].v) == 2) ns++;
    fclose(f);
    m = calloc(1, sizeof *m); squale_init(m); squale_open_rom(m);
    for (unsigned i = 0; i < sizeof suites / sizeof *suites; i++) if (!strcmp(v[1], suites[i].nom)) {
        suites[i].f(); squale_free(m); free(m); free(depart);
        return done(v[1]);
    }
    return 2;
}
