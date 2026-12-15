"""Génère les plateaux pédagogiques 3D. Python 3.10+, shapely>=2.0.
Usage depuis la racine du projet : python tools/floors.py
Entrées locales : data/campus.json et data/codes_salles.csv.

Toutes les distributions intérieures et les hauteurs d’étage sont hypothétiques.
Les noms des cours ne déterminent ni la position des murs ni celle des portes.
Le nombre de niveaux et la hauteur totale viennent du scénario de campus.json.
Les niveaux vont de zéro (RDC) à deux (deuxième étage). Les escaliers de chaque
bloc sont superposés. Le modèle ne constitue ni un relevé ni un plan de sécurité.

A–C (16), D–E (18) et Physique (13) suivent des repères publics. Le Grand Amphi
au 04 est une suggestion liée à la forme. Les codes Géo 1xx, 2xx, 3xx sur le 08
sont interprétés avec un départ à 1 au RDC. Le 15 accueille E0xx au RDC et E1xx
à l’étage à titre d’essai, faute d’association du préfixe E à un bâtiment connu.
Les autres répartitions, notamment Info dans l’aile ouest du 16, Bio au 12 et
chimie au 14, servent à la simulation seulement. Les numéros sans préfixe
sont regroupés par centaine au 03, avec 1xx au RDC, 2xx au premier et 3xx au deuxième étage. Les séries S au 17 et EAD au 06 sont indicatives. Les codes Bio 2x et 3x partagent le dernier étage du 12. TEMP est exclu.
"""

from pathlib import Path
import math, json, csv, sys, collections
from shapely.geometry import Polygon, Point, LineString, box
from shapely.affinity import affine_transform
from shapely.ops import polylabel
from shapely.geometry.polygon import orient
from shapely import set_precision, union_all

FOLDER = Path(__file__).resolve().parents[1] / "data"
if len(sys.argv) > 1:
    FOLDER = Path(sys.argv[1])
CAMP = json.loads((FOLDER / "campus.json").read_text(encoding="utf8"))
CODES = list(
    csv.DictReader(
        (FOLDER / "codes_salles.csv").open(encoding="utf-8-sig"), delimiter=";"
    )
)
KNOWN = {o["code_normalise"] for o in CODES} - {"TEMP"}


def group(g):
    return [o["code_normalise"] for o in CODES if o["serie"] == g]


s, c = math.sin(math.radians(34.7)), math.cos(math.radians(34.7))
EPS = 0.00001


def grid(v):
    return set_precision(v, EPS)


def local(p):
    return grid(affine_transform(p, [c, -s, s, c, 150, 160]))


def world(x, y):
    x -= 150
    y -= 160
    return [round(c * x + s * y, 5), round(-s * x + c * y, 5)]


def poly(p):
    return [world(*v) for v in list(orient(p, 1).exterior.coords)[:-1]]


def anchor(p):
    a = p.centroid
    if not p.contains(a) or p.boundary.distance(a) < 0.86:
        a = polylabel(p, 0.06)
    return world(a.x, a.y)


def parts(g):
    if g.is_empty:
        return []
    if g.geom_type == "Polygon":
        return [g]
    return [q for q in g.geoms if q.geom_type == "Polygon" and q.area > 0.01]


def lines(g):
    if g.is_empty:
        return []
    if g.geom_type == "LineString":
        return [g]
    return [
        q
        for s in g.geoms
        if hasattr(s, "geoms") or s.geom_type == "LineString"
        for q in lines(s)
    ]


def add(name, kind, P):
    pieces = parts(P.intersection(foot))
    assert len(pieces) == 1, (ID, lv, name, kind, [v.area for v in pieces])
    p = pieces[0]
    assert p.is_valid and not p.interiors and p.area > 4, (ID, name, p.area)
    areas.append((name, kind, p))


def reg(name, kind, x, y, xx, yy):
    add(name, kind, grid(box(x, y, xx, yy)))


def nodes():
    # The union nodes the linework at every room corner; classify both sides of each edge.
    segments = []
    for ln in lines(union_all([p.boundary for _, _, p in areas], grid_size=EPS)):
        for a, b in zip(list(ln.coords)[:-1], list(ln.coords)[1:]):
            d = math.dist(a, b)
            if d < 0.0001:
                continue
            mid = Point((a[0] + b[0]) * 0.5, (a[1] + b[1]) * 0.5)
            js = tuple(
                i
                for i, (_, _, p) in enumerate(areas)
                if p.boundary.distance(mid) < 0.00003
            )
            assert 1 <= len(js) <= 2, (ID, mid, js)
            segments.append((d, a, b, js))
    return segments


def walls():
    segs = nodes()
    openings = {}
    walks = set()
    ids = {i for i, (_, t, p) in enumerate(areas) if t == "hall"}
    for ix in sorted(range(len(segs)), key=lambda i: -segs[i][0]):
        d, a, b, j = segs[ix]
        if d < 1.35:
            continue
        if len(j) == 1:
            if lv == 0 and j[0] in ids and d > 1.6:
                openings[ix] = "entrance"
                walks.add(j[0])
        elif len(ids.intersection(j)) == 1:
            r = next(iter(set(j) - ids))
            if r not in walks:
                openings[ix] = "door"
                walks.add(r)
    # Direct circulation to each room without passing through other occupied rooms.
    assert walks >= set(range(len(areas))) - ids, (
        ID,
        lv,
        "inaccessible",
        [
            (areas[k][0], areas[k][2].bounds)
            for k in set(range(len(areas))) - ids - walks
        ],
    )
    assert lv != 0 or ids.intersection(walks), (ID, lv, "no entrance")
    W = []
    for ix, (d, a, b, j) in enumerate(segs):
        if len(j) == 2 and set(j) <= ids:
            continue

        def emit(l, r, kind):
            if r - l < 0.00005:
                return

            def at(t):
                return world(*(u + (v - u) * t / d for u, v in zip(a, b)))

            W.append(at(l) + at(r) + [kind])

        kind = "interior" if len(j) == 2 else "exterior"
        if ix in openings:
            wide = openings[ix] == "entrance" or any(
                areas[k][1] in ("library", "dining", "lecture", "stairs") for k in j
            )
            width = min(d - 0.44, 1.78 if wide else 1.12)
            mid = d * 0.5
            emit(0, mid - 0.5 * width, kind)
            emit(mid - 0.5 * width, mid + 0.5 * width, openings[ix])
            emit(mid + 0.5 * width, d, kind)
        elif len(j) == 1 and d >= 3.1 and areas[j[0]][1] != "stairs":
            n = max(1, round(d / 3.9))
            step = d / n
            last = 0
            for k in range(n):
                left = (k + 0.235) * step
                right = (k + 0.765) * step
                emit(last, left, kind)
                emit(left, right, "window")
                last = right
            emit(last, d, kind)
        else:
            emit(0, d, kind)
    return W


def output():
    whole = union_all([p for _, _, p in areas])
    assert whole.symmetric_difference(foot).area < 0.04, (
        ID,
        lv,
        whole.symmetric_difference(foot).area,
    )
    assert abs(sum(p.area for _, _, p in areas) - foot.area) < 0.04, (ID, lv, "overlap")
    return dict(
        building=ID,
        level=lv,
        height=round(B["height"] / B["levels"], 6),
        outline=B["polygon"],
        walls=walls(),
        rooms=[
            dict(code=nm, kind=k, polygon=poly(p), center=anchor(p))
            for nm, k, p in areas
        ],
        hypothetical=True,
    )


def init(b, l):
    global B, ID, lv, areas, foot
    B = b
    ID = b["id"]
    lv = l
    areas = []
    foot = local(Polygon(b["polygon"]))


def term(name):
    if type(name) == tuple:
        return name
    if name.startswith(("Info ", "PH", "Bio ", "Géo ", "TP Chimie", "EAD")):
        return name, "lab"
    if name.startswith("SR "):
        return name, "service"
    return name, "class"


def rectangle(names, counts, vertical=False, corr=2.55, center=None):
    # Group rooms in paired rows. The cross-hall makes a front-to-back route.
    x, y, X, Y = foot.bounds
    if vertical:
        x, y, X, Y = y, x, Y, X
    X0 = (x + X) * 0.5
    Y0 = (y + Y) * 0.5 if center is None else center
    a = Y0 - corr * 0.5
    b = Y0 + corr * 0.5

    def region(x, y, X, Y):
        return grid(box(y, x, Y, X) if vertical else box(x, y, X, Y))

    cross = 1.30 if X - x > 24 else 0
    hall = region(x - 1, a, X + 1, b)
    if cross:
        hall = hall.union(region(X0 - cross, y - 1, X0 + cross, Y + 1))
    add("Circulation", "hall", hall)
    names = list(names)
    serial = 1
    for z, (low, high) in enumerate([(y - 1, a), (b, Y + 1)]):
        n = counts[z]
        i0 = x
        if B["levels"] > 1 and z == 0:
            stairw = min(4.4, max(3.35, (X - x) * 0.12))
            add("Escalier", "stairs", region(x - 1, low, x + stairw, high))
            i0 += stairw
        start = i0 if i0 != x else x - 1
        if cross:
            l = max(1, min(n - 1, round(n * (X0 - i0 - cross) / (X - i0 - 2 * cross))))
            groups = [(start, X0 - cross, l), (X0 + cross, X + 1, n - l)]
        else:
            groups = [(start, X + 1, n)]
        for i, j, cnt in groups:
            for k in range(cnt):
                nm, kind = (
                    term(names.pop(0)) if names else ("Salle %02d" % serial, "class")
                )
                serial += 1
                add(
                    nm,
                    kind,
                    region(
                        i + (j - i) * k / cnt, low, i + (j - i) * (k + 1) / cnt, high
                    ),
                )
    assert not names, (ID, names)


def block15():
    names = [q for q in group("Série E") if q[1] == str(lv)]
    rectangle(names, (7, 8), corr=3.05)


def verify(floor):
    """Contrôles sur les points exportés, après arrondis et rotation inverse."""
    rooms = floor["rooms"]
    outlines = [Polygon(r["polygon"]) for r in rooms]
    shell = Polygon(floor["outline"])
    segments = [LineString([w[:2], w[2:4]]) for w in floor["walls"]]
    for p, r in zip(outlines, rooms):
        assert p.is_valid and p.contains(Point(r["center"])), (
            floor["building"],
            r["code"],
        )
    assert shell.symmetric_difference(union_all(outlines)).area < 0.01
    assert abs(sum(w.length for w in segments) - union_all(segments).length) < 0.001
    assert min(w.length for w in segments) > 0.01
    halls = [p for p, r in zip(outlines, rooms) if r["kind"] == "hall"]
    assert len(halls) == 1
    doors = []
    for line, w in zip(segments, floor["walls"]):
        if w[-1] in ("door", "entrance"):
            m = line.interpolate(0.5, normalized=True)
            assert line.length > 0.85
            assert halls[0].boundary.distance(m) < 0.00003
            if w[-1] == "entrance":
                assert floor["level"] == 0 and shell.boundary.distance(m) < 0.00003
            else:
                doors.append(m)
    for p, r in zip(outlines, rooms):
        if r["kind"] != "hall":
            assert any(p.boundary.distance(m) < 0.00003 for m in doors), (
                floor["building"],
                r["code"],
            )


def block16():
    # Continuous corridor through both wings and central bar, with two stairwells.
    hall = grid(
        union_all(
            [
                box(81.7, 150, 85.1, 222),
                box(63, 220, 153.6, 223.7),
                box(150, 150, 153.6, 239),
            ]
        )
    )
    add("Circulation", "hall", hall)
    info = group("Informatique")[lv * 6 : lv * 6 + 6]

    def row(x, X, yy, items):
        assert len(yy) == len(items) + 1
        for a, b, t in zip(yy, yy[1:], items):
            reg(*term(t), x, a, X, b)

    row(60, 81.7, [150, 181, 194, 207, 220], info[:4])
    row(
        85.1,
        101,
        [150, 188, 205, 211, 220],
        info[4:] + [("Escalier Ouest", "stairs"), ("Atelier", "lab")],
    )
    for q in range(3):
        reg(f"TD {q + 1:02}", "class", 101 + 13 * q, 202, 114 + 13 * q, 220)
    row(
        140,
        150,
        [150, 178, 194, 205, 211, 220],
        [
            ("Bureau 1", "service"),
            ("Bureau 2", "service"),
            ("Bureau 3", "service"),
            ("Escalier Est", "stairs"),
            ("Local", "service"),
        ],
    )
    row(
        153.6,
        180,
        [150, 185, 209, 245],
        [(v, "lecture") for v in "ABC"]
        if not lv
        else [(f"Recherche {q}", "lab") for q in [1, 2, 3]],
    )
    reg(
        "Séminaire" if not lv else "Recherche 4",
        "lecture" if not lv else "lab",
        42,
        223.7,
        85,
        264,
    )
    for q in range(5):
        reg(f"Atelier {q + 1}", "lab", 85 + 13 * q, 223.7, 98 + 13 * q, 239)


def distribute():
    if ID == "01":
        reg("Circulation", "hall", 150, 57, 225, 61)
        reg("Buvette", "dining", 150, 15, 175, 57)
        reg("Distribution", "dining", 175, 15, 198, 57)
        reg("Cuisine", "service", 198, 15, 225, 57)
        reg("Restaurant 1", "dining", 150, 61, 190, 80)
        reg("Restaurant 2", "dining", 190, 61, 225, 80)
    elif ID == "02":
        rectangle([], (3, 4))
    elif ID == "03":
        rectangle(
            [v for v in group("Sans préfixe") if v[0] == str(lv + 1)], (3, 4), True
        )
    elif ID == "04":
        reg("G Amphi", "lecture", 105, 40, 145, 58)
        reg("Circulation", "hall", 105, 58, 145, 61.5)
        reg("Accueil", "service", 105, 61.5, 145, 68)
    elif ID == "05":
        rectangle([], (3, 4), True)
    elif ID == "06":
        rectangle(
            [("Conf 3", "lecture"), "EAD1", "EAD2"] if not lv else [], (1, 2), True
        )
    elif ID == "07":
        rectangle([], (2, 2), True)
    elif ID == "08":
        rectangle(
            [v for v in group("Géologie") if v[4] == str(lv + 1)]
            + (["Géo Labo"] if not lv else []),
            (3, 3),
            center=53.73,
        )
    elif ID == "09":
        rectangle(
            [
                ("Lecture", "library"),
                ("Périodiques", "library"),
                ("Collections", "library"),
                ("Prêt", "service"),
            ]
            if not lv
            else [
                ("Étude", "library"),
                ("Archives", "library"),
                ("Documentation", "library"),
                ("Consultation", "library"),
            ],
            (2, 2),
            True,
            corr=3.3,
        )
    elif ID == "10":
        rectangle([], (2, 2))
    elif ID == "11":
        rectangle(
            ["SR Mathématiques"] if not lv else [], (2, 2), center=78.2, corr=2.25
        )
    elif ID == "12":
        rectangle(
            group("Biologie")[lv * 6 : lv * 6 + 6 if lv < 2 else 19]
            + (["SR Bio"] if not lv else []),
            (3, 4),
            True,
        )
    elif ID == "13":
        rectangle(
            group("Physique")[lv * 12 : lv * 12 + 12] + (["SR PHYS"] if not lv else []),
            (6, 7),
        )
    elif ID == "14":
        rectangle(
            [["TP Chimie 07", "SR CH"], ["CH104"], ["Info Chimie"]][lv], (3, 4), True
        )
    elif ID == "15":
        block15()
    elif ID == "16":
        block16()
    elif ID == "17":
        rectangle(
            ["S1", "S2", "S3"] if not lv else ["S4", "S6", "S7"], (1, 2), center=173
        )
    elif ID == "18":
        reg("D", "lecture", 99, 238, 123.55, 268)
        reg("E", "lecture", 152.75, 238, 175, 268)
        reg("Circulation", "hall", 123.55, 238, 152.75, 254.3)
        reg("Prépa 1", "class", 123.55, 254.3, 138, 268)
        reg("Prépa 2", "class", 138, 254.3, 152.75, 268)
    elif ID == "19":
        rectangle([("Bureau", "service"), ("Réserve", "service")], (1, 1))
    elif ID == "20":
        rectangle(
            [("Bureau", "service"), ("Archives", "service"), ("Étude", "library")],
            (2, 3),
            center=275.6,
            corr=2.1,
        )
    elif ID == "21":
        reg("Atelier", "lab", 41, 205, 72, 220.4)
        reg("Circulation", "hall", 41, 220.4, 72, 223.1)
        reg("Séminaire", "class", 41, 223.1, 72, 235)
    else:
        raise ValueError(ID)


def main():
    out = []
    for b in CAMP["buildings"]:
        stairs = None
        for l in range(b["levels"]):
            init(b, l)
            distribute()
            d = output()
            current = [r["polygon"] for r in d["rooms"] if r["kind"] == "stairs"]
            if b["levels"] > 1:
                assert current and (stairs is None or current == stairs)
            stairs = current
            verify(d)
            out.append(d)
    count = collections.Counter(r["code"] for f in out for r in f["rooms"])
    assert all(count[v] == 1 for v in KNOWN), [
        (v, count[v]) for v in KNOWN if count[v] != 1
    ]
    assert not count["TEMP"]
    print(len(out), "plateaux,", len(KNOWN), "codes,", sum(count.values()), "espaces")
    print(collections.Counter(w[-1] for f in out for w in f["walls"]))
    (FOLDER / "floors.json").write_text(
        json.dumps(out, ensure_ascii=False, separators=(",", ":")), encoding="utf-8"
    )


if __name__ == "__main__":
    main()
