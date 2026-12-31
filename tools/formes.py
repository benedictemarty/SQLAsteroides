#!/usr/bin/env python3
# SPDX-License-Identifier: EUPL-1.2
"""formes.py shapes.c ship_verts.c sortie.inc : dessins et airs d'AsteroNeo, traduits pour l'EF9365 et l'AY-3-8910.

Un dessin : décalage de départ (dx, dy), commandes d'un octet du circuit d'écran, 0. L'axe des y monte.
"""
import re
import sys


def tables(chemin):
    """Toutes les tables d'entiers d'un source C, à plat."""
    texte = re.sub(r"/\*.*?\*/", "", open(chemin, encoding="utf-8").read(), flags=re.S)
    return {nom: [int(v) for v in re.findall(r"-?\d+", corps)]
            for nom, corps in re.findall(r"(\w+)(?:\[\w+\])+\s*=\s*\{(.*?)\};", texte, flags=re.S)}


def vecteur(dx, dy):
    """Vecteur court : 1, |dx|, |dy|, sens."""
    assert abs(dx) <= 3 and abs(dy) <= 3
    sens = {(0, 0): 1, (1, 0): 5, (0, 1): 3, (1, 1): 7}[(int(dy < 0), int(dx < 0))]
    return 0x80 | abs(dx) << 5 | abs(dy) << 3 | sens


def demi(a, n):
    """a / n, au plus proche, moitiés loin de zéro."""
    return (2 * abs(a) + n) // (2 * n) * (1 if a >= 0 else -1)


def segment(a, b):
    """De a à b, en vecteurs courts."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    n = -(-max(abs(dx), abs(dy)) // 3)
    x = y = 0
    for i in range(1, n + 1):
        u, v = demi(dx * i, n), demi(dy * i, n)
        yield vecteur(u - x, v - y)
        x, y = u, v


def chemin(points):
    octets = [points[0][0] & 255, points[0][1] & 255]
    for a, b in zip(points, points[1:]):
        octets += segment(a, b)
    return octets + [0]


# lettres du logo, sur une grille de 4 x 8 : lignes brisées
LETTRES = {
    "S": ["48 08 05 45 40 00"], "Q": ["00 08 48 42 20 00", "22 40"], "L": ["08 00 40"], "A": ["00 06 28 46 40", "03 43"],
    "T": ["08 48", "28 20"], "E": ["48 08 00 40", "04 34"], "R": ["00 08 48 44 04", "14 40"], "O": ["00 08 48 40 00"],
    "I": ["08 48", "28 20", "00 40"], "D": ["00 08 28 46 42 20 00"],
}


def lettre(lignes):
    """Lignes brisées, plume levée (3) de l'une à l'autre."""
    octets, ici = [0, 0], (0, 0)
    for ligne in lignes:
        points = [(int(c[0]) * 13 // 4, int(c[1]) * 4) for c in ligne.split()]
        octets += [3, *segment(ici, points[0]), 2]
        for a, b in zip(points, points[1:]):
            octets += segment(a, b)
        ici = points[-1]
    return octets + [0]


def nuage(points):
    """Points isolés : plume levée (3), déplacement, plume baissée (2), un point."""
    octets, ici = [points[0][0] & 255, points[0][1] & 255, 0x81], points[0]
    for p in points[1:]:
        octets += [3, *segment(ici, p), 2, 0x81]
        ici = p
    return octets + [0]


def main():
    formes, vaisseau = tables(sys.argv[1]), tables(sys.argv[2])
    s = ["; fait par tools/formes.py, ne pas modifier"]

    def fcb(nom, octets):
        s.extend(f"{nom if i == 0 else '':<7} FCB " + ",".join(f"${o & 255:02X}" for o in octets[i:i + 16])
                 for i in range(0, len(octets), 16))

    def fdb(nom, noms):
        s.extend(f"{nom if i == 0 else '':<7} FDB " + ",".join(noms[i:i + 8]) for i in range(0, len(noms), 8))

    for f in range(12):
        n = formes["shape_nverts"][f]
        pts = [(formes["shape_vx"][24 * f + i], -formes["shape_vy"][24 * f + i]) for i in range(n)]
        fcb(f"ast_{f}", chemin(pts + pts[:1]))
    fdb("ast_l", [f"ast_{f}" for f in range(12)])
    fcb("rayons", formes["shape_radii"])

    pousse = []
    for a in range(32):
        p = [(vaisseau[f"ship_pt{i}x"][a], -vaisseau[f"ship_pt{i}y"][a]) for i in range(5)]
        t = (vaisseau["ship_thrx"][a], -vaisseau["ship_thry"][a])
        pousse += t
        fcb(f"vai_{a}", chemin([p[1], p[3], p[0], p[4], p[3], p[4], p[2]]))
        fcb(f"fla_{a}", chemin([p[3], (-t[0], -t[1]), p[4]]))
    fdb("vai_l", [f"vai_{a}" for a in range(32)])
    fdb("fla_l", [f"fla_{a}" for a in range(32)])
    fcb("pousse", pousse)

    for c, lignes in LETTRES.items():
        fcb(f"log_{c}", lettre(lignes))
    fdb("log_l", [f"log_{c}" for c in "SQLASTEROIDES"])

    # soucoupes : coque, ligne médiane, dôme
    fcb("sou_g", chemin([(-8, 1), (-4, -3), (4, -3), (8, 1), (-8, 1), (-2, 1), (-4, 4), (4, 4), (2, 1)]))
    fcb("sou_p", chemin([(-4, 1), (-2, -2), (2, -2), (4, 1), (-4, 1), (0, 1), (-2, 2), (2, 2), (0, 1)]))
    fcb("obus", chemin([(0, 0), (1, 0), (1, 1), (0, 1)]))
    fcb("icone", chemin([(0, 3), (-2, -2), (2, -2), (0, 3)]))
    fcb("eclats", nuage([(-1, 0), (-2, 1), (-1, 2), (2, 1), (4, 2), (4, 1), (5, -2), (4, -5)]))
    for i, (x, y) in enumerate([(-2, 3), (1, 2), (3, -1), (-1, -1), (-3, -1), (1, 1)]):
        fcb(f"deb_{i}", chemin([(0, 0), (x, y)]))
    fdb("deb_l", [f"deb_{i}" for i in range(6)])

    # « Dans l'antre du roi de la montagne » (Grieg, 1875) : trois énoncés de plus en plus vifs
    un = [9, 11, 12, 14, 16, 12, 16, 15, 11, 15, 14, 10, 14]
    deux = [16, 18, 19, 21, 23, 19, 23, 22, 18, 22, 21, 17, 21]
    longues = (6, 9, 12)
    air = [(n, 16 if i in longues else 8) for i, n in enumerate(un)]
    air += [(n, 14 if i in longues else 7) for i, n in enumerate(deux)]
    air += [(n, 7 if i in longues else 3 + i % 2) for i, n in enumerate(deux)] + [(21, 27)]
    for nom, octave, volume in (("air_a", 1, 13), ("air_b", 2, 11)):
        for i, (n, duree) in enumerate(air):
            periode = round(109375 / (130.81 * 2 ** (n / 12)) * octave)
            ligne = f"${periode >> 8:02X},${periode & 255:02X},0,{volume},"
            repos = 2 if duree >= 14 else 1
            s.append(f"{nom if i == 0 else '':<7} FCB {ligne}{duree - repos},${periode >> 8:02X},${periode & 255:02X},0,0,{repos}")
        s.append("        FCB 0,0,0,0,0")
    with open(sys.argv[3], "w", encoding="utf-8") as f:
        f.write("\n".join(s) + "\n")


if __name__ == "__main__":
    main()
