"""Build the carrot, raw or cooked, and export it for the game.

    blender --background --factory-startup --python art_source/characters/build_carrot.py

Its body and its face are made here, and all the rest in `ingredient.py`, that the four
ingredients share.
"""

import math
import sys
from pathlib import Path

from mathutils import Quaternion, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from ingredient import (  # noqa: E402
    EYE, Character, add_limbs, ball, lathe, oval, patch, run, smile, smooth, tube,
)

RAW = {
    "skin": "F07F1E",
    "groove": "B04A0C",
    "cheek": "E8553A",
    "stalk": "7FB03A",
    "leaf": "4FA65A",
}
COOKED = {
    "flesh": "F58A34",
    "flesh_light": "FA9C4A",
    "skin": "C2500F",
    "core": "FFD27A",
    "cheek": "F2694A",
    "shine": "FFFFFF",
}
WHITE, BLACK, MOUTH, TONGUE = "FFFFFF", "17120F", "5A1717", "E8705F"
FRAME = "2B3A55"

# How much outline the eyes have, over the one of the body.
THIN = 0.3

# Half of the width of the body, as (radius, height): wide shoulders and a round point below.
BODY = [(0.0, 0.140), (0.066, 0.144), (0.122, 0.168), (0.158, 0.222), (0.180, 0.300),
        (0.200, 0.390), (0.222, 0.480), (0.243, 0.570), (0.257, 0.650), (0.256, 0.715),
        (0.226, 0.768), (0.160, 0.796), (0.085, 0.797), (0.040, 0.782), (0.0, 0.778)]
# Without the stalk: a flat cut.
CUT = [*BODY[:8], (0.250, 0.650), (0.252, 0.700), (0.246, 0.722), (0.232, 0.730), (0.120, 0.731),
       (0.0, 0.731)]
DEPTH = 0.92
SEGMENTS = 64
FACETS = 8

# The lines of the skin, as (angle from the front, height, half of the length).
GROOVES = [(-0.75, 0.690, 0.070), (0.55, 0.655, 0.050), (1.45, 0.600, 0.075), (-1.55, 0.560, 0.060),
           (2.50, 0.690, 0.070), (-2.60, 0.640, 0.080), (3.05, 0.520, 0.060), (2.05, 0.440, 0.055),
           (-2.10, 0.400, 0.060), (-0.62, 0.270, 0.040), (0.75, 0.235, 0.036), (2.80, 0.330, 0.050),
           (1.45, 0.330, 0.036), (-1.20, 0.650, 0.034)]


def front(surface, x: float, z: float) -> float:
    place, _normal, _face, _distance = surface.ray_cast(Vector((x, 2, z)), Vector((0, -1, 0)))
    return place.y


def axis(z: float):
    """The middle of the body at a height: a bit bent, as nothing from the garden is straight."""
    return Vector((0.05 * math.sin(3.2 * (z - 0.42)) - 0.004, -0.012, z))


def shape_of(is_cooked: bool):
    """Turns the points of a lathe into a carrot: with soft rings or, peeled, with flat faces."""
    def change(v, angle):
        z = v.z
        k = 1 + 0.012 * math.cos(3 * angle + 0.5) + 0.010 * math.sin(38 * z + 1.2 * math.sin(angle))
        if is_cooked:
            sector = math.tau / FACETS
            flat = math.cos(sector / 2) / math.cos(angle % sector - sector / 2)
            k = 0.55 + 0.45 * flat
            angle += 0.35 * (z - 0.5)
        radius = v.xy.length * k
        return Vector((math.sin(angle) * radius, math.cos(angle) * radius * DEPTH, 0)) + axis(z)
    return change


def soft(vertex) -> dict[str, float]:
    """The top follows the movements of a hat, but little: the body is almost rigid."""
    t = max(0.0, min(1.0, (vertex.z - 0.56) / 0.25))
    share = 0.35 * t * t * (3 - 2 * t)
    return {"body": 1 - share, "cap": share} if share > 0 else {"body": 1.0}


def out_of(surface):
    """The outline of what comes out of the body grows with the distance to it."""
    def outline(vertex):
        place, normal, _face, _distance = surface.find_nearest(vertex)
        if normal.dot(place - axis(max(0.25, min(0.70, place.z)))) < 0:
            normal = -normal
        return max(0.0, min(1.0, ((vertex - place).dot(normal) - 0.008) / 0.03))
    return outline


def on(surface, angle: float, z: float, lift: float = 0.0):
    """A point of the surface and the way out of it."""
    out = Vector((math.sin(angle), math.cos(angle) * DEPTH, 0)).normalized()
    place, normal, _face, _distance = surface.ray_cast(axis(z), out)
    if normal.dot(out) < 0:
        normal = -normal
    return place + normal * lift, normal


def spot(surface, angle, z, shape, height, segments=28, rings=5):
    place, normal = on(surface, angle, z)
    return patch(surface, place, normal, shape, height, rings, segments)


def turned(shape, degrees):
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))

    def edge(angle):
        x, y = shape(angle)
        return x * c - y * s, x * s + y * c
    return edge


def ribbon(line, sides, widths, thickness):
    """A strip of peel. `sides` gives the way across and `widths`, its size, in each point.

    The faces of each step are the inside, an edge, the outside and the other edge.
    """
    line = [Vector(p) for p in line]
    vertices, faces = [], []
    last = len(line) - 1
    for i, point in enumerate(line):
        way = (line[min(i + 1, last)] - line[max(i - 1, 0)]).normalized()
        across = (sides[i] - way * sides[i].dot(way)).normalized()
        out = way.cross(across)
        # Both ends are narrow.
        half = widths[i] * 0.5 * min(1.0, 0.15 + 5 * (1 - i / last), 0.3 + 6 * i / last)
        for a, b in ((-half, 0.5), (half, 0.5), (half, -0.5), (-half, -0.5)):
            vertices.append(point + across * a + out * b * thickness)
    for i in range(last):
        for s in range(4):
            n = (s + 1) % 4
            faces.append((i * 4 + s, i * 4 + n, i * 4 + 4 + n, i * 4 + 4 + s))
    faces += [(0, 1, 2, 3), tuple(last * 4 + s for s in range(4))]
    return vertices, faces


def add_glasses(who: Character, surface, is_cooked: bool) -> None:
    """The one that sees best is the one with glasses. Cooked, they hang to one side."""
    lean = Quaternion((0, 1, 0), 0.16 if is_cooked else 0.0)
    middle = Vector((0, front(surface, 0, EYE.z) + 0.030, EYE.z - (0.012 if is_cooked else 0.0)))

    def put(x, y, z):
        return middle + lean @ Vector((x, y, z))

    for side in (-1, 1):
        ring = []
        for i in range(33):
            angle = math.tau * i / 32
            x, z = oval(0.066, 0.086, 2.4)(angle)
            ring.append(put(side * 0.076 + x, -0.030 * abs(side * 0.076 + x) / 0.14, z))
        who.add(*tube(ring, 0.0085, 8), FRAME, "body", THIN)
        # The arm goes back to where an ear would be.
        start = put(side * 0.141, -0.030, 0.02)
        ear, out = on(surface, 1.62 * side, EYE.z + 0.045)
        bend, away = on(surface, 1.05 * side, EYE.z + 0.03)
        who.add(*tube(smooth([start, bend + away * 0.022, ear + out * 0.004], 6), 0.0075, 8), FRAME, "body", THIN)
    bridge = [put(-0.012, 0.002, 0.012), put(0.0, 0.006, 0.020), put(0.012, 0.002, 0.012)]
    who.add(*tube(smooth(bridge, 4), 0.0085, 10), FRAME, "body", THIN)


def add_face(who: Character, surface, colors, is_cooked: bool) -> None:
    ahead = Vector((0, 1, 0))
    for side, tag in ((-1, "l"), (1, "r")):
        eye = f"eye_{tag}"
        # As deep in the body as the ones of the mushroom. The bone stays: they only blink.
        center = EYE.copy()
        center.x *= side
        center.y = front(surface, center.x, center.z) - 0.004
        turn = Quaternion((0, 0, 1), -0.24 * side)
        white = ball(center, (0.055, 0.040, 0.076), turn)
        who.add(*white, WHITE, eye, THIN)
        look = center + Vector((-0.007 * side, 0, -0.006 if not is_cooked else -0.014))
        pupil = patch(BVHTree.FromPolygons(*white), look, ahead, oval(0.027, 0.040), 0.004)
        who.add(*pupil, BLACK, eye, 0.0, ahead)
        light = look + Vector((0.010, 0, 0.016))
        shine = patch(BVHTree.FromPolygons(*white), light, ahead, oval(0.0095, 0.012), 0.008)
        who.add(*shine, WHITE, eye, 0.0, ahead)
        # Raw, both up: it has seen something. Cooked, worried.
        tilt, height = (0.42 * side, 0.598) if is_cooked else (-0.10 * side, 0.618)
        x = 0.074 * side
        brow = Quaternion((0, 0, 1), -0.35 * side) @ Quaternion((0, 1, 0), tilt)
        place = (x, front(surface, x, height) + 0.004, height)
        who.add(*ball(place, (0.037, 0.013, 0.0115), brow, 14, 8), BLACK, "body", 0.0)
        cheek = spot(surface, 0.80 * side, 0.372, oval(0.030, 0.021), 0.004)
        who.add(*cheek, colors["cheek"], "body", 0.0, ahead)
    middle = Vector((0, 0, 0.345))
    if is_cooked:
        # It has no skin on, and everybody is looking.
        small = middle + Vector((0, 0, -0.004))
        who.add(*patch(surface, small, ahead, turned(smile(0.036, 0.034), 180), 0.003), MOUTH, "body", 0.0, ahead)
        return
    who.add(*patch(surface, middle, ahead, smile(0.066, 0.058), 0.003), MOUTH, "body", 0.0, ahead)
    tongue = middle + Vector((0, 0, -0.034))
    who.add(*patch(surface, tongue, ahead, oval(0.028, 0.013), 0.006), TONGUE, "body", 0.0, ahead)
    # The teeth of who eats carrots.
    for x in (-0.0145, 0.0145):
        tooth = patch(surface, middle + Vector((x, 0, -0.004)), ahead, oval(0.0138, 0.0185, 4.0), 0.008)
        who.add(*tooth, WHITE, "body", 0.0, ahead)


def add_skin(who: Character, surface, colors) -> None:
    """Raw: the lines of the skin and a plume of leaves."""
    for angle, z, half in GROOVES:
        _place, normal = on(surface, angle, z)
        line = turned(oval(half, 0.0105), 5 * math.sin(9 * angle))
        who.add(*spot(surface, angle, z, line, 0.002, 16, 2), colors["groove"], soft, 0.0, normal)
    top = Vector((axis(0.78).x, axis(0.78).y, 0.770))

    def loose(vertex):
        share = 0.35 + 0.65 * max(0.0, min(1.0, (vertex.z - 0.78) / 0.12))
        return {"body": 1 - share, "cap": share}

    for turn, open_by, length in ((0.3, 0.12, 0.185), (1.5, 0.80, 0.19), (2.8, 0.95, 0.18), (4.0, 0.75, 0.20),
                                  (5.3, 0.90, 0.18)):
        out = Vector((math.sin(turn), math.cos(turn), 0))
        way = (Vector((0, 0, 1)) + out * open_by).normalized()
        line = smooth([top + out * 0.018, top + out * 0.03 + way * length * 0.5,
                       top + out * (0.03 + 0.16 * open_by) + way * length], 6)
        who.add(*tube(line, [0.013 - 0.007 * i / (len(line) - 1) for i in range(len(line))], 8),
                colors["stalk"], loose, 0.5)
        across = way.cross(out).normalized()
        for i, size in ((6, 0.75), (9, 0.80)):
            for side in (-1, 1):
                leaf = (way + across * side * 1.1).normalized()
                lean = Vector((0, 0, 1)).rotation_difference(leaf)
                who.add(*ball(line[i] + leaf * 0.030 * size, (0.020 * size, 0.020 * size, 0.040 * size), lean, 9, 6),
                        colors["leaf"], loose, 0.6)
        lean = Vector((0, 0, 1)).rotation_difference(way)
        who.add(*ball(line[-1] + way * 0.020, (0.020, 0.020, 0.034), lean, 9, 6), colors["leaf"], loose, 0.6)


def add_peel(who: Character, surface, colors) -> None:
    """Cooked: what the knife left. The heart in the cut, and a strip of its skin as a skirt."""
    top = Vector((axis(0.731).x, axis(0.731).y, 0))
    up = Vector((0, 0, 1))

    def star(angle):
        k = 0.105 * (1 + 0.16 * math.cos(6 * angle))
        return math.cos(angle) * k, math.sin(angle) * k * DEPTH

    vertices = [top + up * 0.7345]
    for s in range(60):
        x, y = star(math.tau * s / 60)
        vertices.append(top + Vector((x, y, 0.7335)))
    who.add(vertices, [(0, 1 + s, 1 + (s + 1) % 60) for s in range(60)], colors["core"], soft, 0.0, up)
    line, steps = [], 72
    for i in range(steps + 1):
        t = i / steps
        line.append(on(surface, -2.6 + (math.tau + 0.9) * t, 0.262 + 0.030 * t, 0.007 + 0.016 * t))
    sides = [up - normal * normal.z for _place, normal in line]
    points = [place for place, _normal in line]
    # The end comes off and hangs.
    end, out = line[-1]
    way = (points[-1] - points[-2]).normalized()
    for i in range(1, 9):
        t = i / 8
        points.append(end + way * 0.060 * t + out * 0.045 * math.sin(2.4 * t) + up * -0.045 * t * t)
        sides.append(sides[-1])
    widths = [0.085 + 0.012 * math.sin(i * 0.7) for i in range(len(points))]
    made, faces = ribbon(points, sides, widths, 0.010)
    who.add(made, faces, lambda face: colors["skin"] if face % 4 != 0 else colors["flesh_light"], "body",
            out_of(surface))
    for angle, z, shape in ((2.50, 0.600, turned(oval(0.026, 0.060, 1.7), 12)), (-1.75, 0.560, oval(0.016, 0.046, 1.6)),
                            (1.30, 0.660, turned(oval(0.014, 0.034, 1.7), -15))):
        _place, normal = on(surface, angle, z)
        who.add(*spot(surface, angle, z, shape, 0.006), colors["skin"], soft, 0.0, normal)
    for angle, z, shape in ((-0.72, 0.672, turned(oval(0.013, 0.030), 14)), (-0.80, 0.612, oval(0.010, 0.012))):
        _place, normal = on(surface, angle, z)
        who.add(*spot(surface, angle, z, shape, 0.003), colors["shine"], soft, 0.0, normal)


def build(colors, is_cooked: bool) -> Character:
    who = Character()
    body, faces = lathe(smooth(CUT if is_cooked else BODY, 2), SEGMENTS, shape_of(is_cooked))

    def color(face):
        if not is_cooked:
            return colors["skin"]
        stroke = (face % SEGMENTS) // (SEGMENTS // FACETS)
        return colors["flesh_light"] if stroke in (1, 4, 6) else colors["flesh"]

    who.add(body, faces, color, soft)
    surface = BVHTree.FromPolygons(body, faces)
    add_face(who, surface, colors, is_cooked)
    add_glasses(who, surface, is_cooked)
    if is_cooked:
        add_peel(who, surface, colors)
    else:
        add_skin(who, surface, colors)
    add_limbs(who, out_of(surface))
    return who


run(build, (("sk_carrot_raw", 1.0, RAW, False), ("sk_carrot_cooked", 0.85, COOKED, True)))
