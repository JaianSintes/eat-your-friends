"""Build the potato, raw or cooked, and export it for the game.

    blender --background --factory-startup --python art_source/characters/build_potato.py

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
    "skin": "D09A45",
    "dimple": "8A5A22",
    "spot": "A8732F",
    "sprout": "D3DC7C",
    "sprout_tip": "A7BE4B",
    "cheek": "E8825A",
}
COOKED = {
    "flesh": "F7E3A0",
    "flesh_light": "FBECB9",
    "skin": "B97D33",
    "lid": "E3BE6C",
    "cheek": "F49A78",
    "shine": "FFFFFF",
    "water": "A9DDF2",
}
WHITE, BLACK, MOUTH, TONGUE = "FFFFFF", "17120F", "5A1717", "E8705F"

# How much outline the eyes have, over the one of the body.
THIN = 0.3

# Half of the width of the body, as (radius, height). It is less deep than wide.
BODY = [(0.0, 0.150), (0.105, 0.155), (0.186, 0.184), (0.240, 0.245), (0.264, 0.330),
        (0.274, 0.420), (0.283, 0.510), (0.292, 0.600), (0.288, 0.690), (0.264, 0.780),
        (0.212, 0.856), (0.138, 0.906), (0.068, 0.927), (0.0, 0.932)]
DEPTH = 0.82
SEGMENTS = 64
FACETS = 8
# Its middle line bends to one side, like a bean.
BEND = 0.34
HEART = Vector((0.0, -0.01, 0.50))

# The eyes of a potato, as (angle from the front, height, width).
DIMPLES = [(0.40, 0.765, 0.052), (-1.00, 0.680, 0.046), (1.30, 0.585, 0.044), (-0.42, 0.240, 0.040),
           (2.35, 0.720, 0.054), (-2.50, 0.500, 0.054), (3.05, 0.330, 0.046), (1.90, 0.300, 0.040)]



def front(surface, x: float, z: float) -> float:
    place, _normal, _face, _distance = surface.ray_cast(Vector((x, 2, z)), Vector((0, -1, 0)))
    return place.y


def axis(z: float):
    """The middle of the body at a height."""
    return Vector((BEND * (z - 0.48) ** 2 - 0.012, -0.012, z))


def shape_of(is_cooked: bool):
    """Turns the points of a lathe into a potato: leaning, with bumps and dimples."""
    def change(v, angle):
        z = v.z
        k = 1 + 0.022 * math.cos(2 * angle + 0.7) + 0.022 * math.cos(3 * angle - 0.6 + 2.5 * z)
        if is_cooked:
            # The knife leaves flat faces.
            sector = math.tau / FACETS
            flat = math.cos(sector / 2) / math.cos(angle % sector - sector / 2)
            k = (1 + 0.4 * (k - 1)) * (0.25 + 0.75 * flat)
            angle += 0.55 * (z - 0.5)
        radius = v.xy.length * k
        for place, height, width in () if is_cooked else DIMPLES:
            aside = (angle - place + math.pi) % math.tau - math.pi
            far = math.hypot(aside * radius, (z - height) * 1.25) / width
            radius -= 0.42 * width * math.exp(-far * far)
        x, y = math.sin(angle) * radius, math.cos(angle) * radius * DEPTH
        # A bump at each side, at different heights.
        x += 0.020 * math.exp(-(((z - 0.76) / 0.09) ** 2)) * max(0.0, math.sin(angle))
        x -= 0.016 * math.exp(-(((z - 0.36) / 0.09) ** 2)) * max(0.0, -math.sin(angle))
        if y < 0:
            y *= 1 + 0.12 * math.exp(-(((z - 0.52) / 0.24) ** 2))
        return Vector((x, y, 0)) + axis(z + 0.05 * x * max(0.0, z - 0.6) / 0.35)
    return change


def out_of(surface):
    """The outline of what comes out of the body grows with the distance to it."""
    def outline(vertex):
        place, normal, _face, _distance = surface.find_nearest(vertex)
        if normal.dot(place - axis(max(0.25, min(0.80, place.z)))) < 0:
            normal = -normal
        return max(0.0, min(1.0, ((vertex - place).dot(normal) - 0.008) / 0.03))
    return outline


def soft(vertex) -> dict[str, float]:
    """The top follows the movements of a hat, but little: the body is almost rigid."""
    t = max(0.0, min(1.0, (vertex.z - 0.62) / 0.30))
    share = 0.45 * t * t * (3 - 2 * t)
    return {"body": 1 - share, "cap": share} if share > 0 else {"body": 1.0}


def loose(start: float, end: float):
    """Of what stands on the head: from the movement of the body to all the one of a hat."""
    def weight(vertex):
        share = 0.45 + 0.55 * max(0.0, min(1.0, (vertex.z - start) / (end - start)))
        return {"body": 1 - share, "cap": share}
    return weight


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


def drop(width, height):
    """The edge of a drop of water: round below and with a point above."""
    def edge(angle):
        c, s = math.cos(angle), math.sin(angle)
        return c * width * (1 - 0.75 * max(0.0, s)), s * height * (1.45 if s > 0 else 0.9)
    return edge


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
        if is_cooked:
            lid, faces = ball(center, (0.060, 0.0475, 0.082), turn)
            tilt = 0.25 * side
            limit = [center.z + 0.018 - tilt * (v.x - center.x) for v in lid]
            lid = [Vector((v.x, v.y, max(v.z, h))) for v, h in zip(lid, limit)]
            who.add(lid, faces, colors["lid"], eye, THIN)
        # Raw, it lifts one eyebrow.
        if is_cooked:
            brow_tilt, height = 0.45 * side, 0.590
        else:
            brow_tilt, height = (0.30, 0.612) if side > 0 else (0.10, 0.584)
        x = 0.072 * side
        brow = Quaternion((0, 0, 1), -0.35 * side) @ Quaternion((0, 1, 0), brow_tilt)
        place = (x, front(surface, x, height) + 0.004, height)
        who.add(*ball(place, (0.039, 0.013, 0.0125), brow, 14, 8), BLACK, "body", 0.0)
        cheek = spot(surface, 0.72 * side, 0.388, oval(0.034, 0.023), 0.004)
        who.add(*cheek, colors["cheek"], "body", 0.0, ahead)
    middle = Vector((0, 0, 0.352))
    if is_cooked:
        # Ashamed of being naked: a trembling mouth.
        line = [(x * 0.0055, 0.0075 * math.sin(x * math.pi / 4) - 0.00022 * x * x) for x in range(-8, 9)]
        line = [Vector((x, front(surface, x, middle.z + z) + 0.001, middle.z + z)) for x, z in line]
        radii = [0.001, *[0.0065] * (2 * 16 - 1), 0.001]
        who.add(*tube(smooth(line, 2), radii, 8), MOUTH, "body", 0.0)
        return
    grin = turned(smile(0.074, 0.062), 5)
    who.add(*patch(surface, middle, ahead, grin, 0.003), MOUTH, "body", 0.0, ahead)
    tongue = middle + Vector((0.006, 0, -0.033))
    who.add(*patch(surface, tongue, ahead, oval(0.032, 0.016), 0.006), TONGUE, "body", 0.0, ahead)
    for x, z in ((-0.0135, -0.0045), (0.0165, -0.002)):
        tooth = patch(surface, middle + Vector((x, 0, z)), ahead, oval(0.0125, 0.0145, 4.0), 0.007)
        who.add(*tooth, WHITE, "body", 0.0, ahead)


def add_skin(who: Character, surface, colors) -> None:
    """Raw: the eyes of the potato, darker spots and three sprouts."""
    for angle, z, width in DIMPLES:
        _place, normal = on(surface, angle, z)
        lean = 16 * math.sin(9 * angle)
        who.add(*spot(surface, angle, z, turned(oval(width * 0.74, width * 0.28), lean), 0.002),
                colors["dimple"], soft, 0.0, normal)
        # The fold of the skin above it.
        fold = turned(oval(width * 0.46, width * 0.13), lean)
        who.add(*spot(surface, angle + 0.02, z + width * 0.60, fold, 0.002, 16, 2), colors["spot"], soft, 0.0, normal)
    for angle, z, size in (
        (0.15, 0.700, 0.011), (-0.35, 0.715, 0.016), (-0.52, 0.690, 0.008), (0.75, 0.660, 0.014),
        (0.95, 0.700, 0.008), (0.62, 0.262, 0.013), (0.45, 0.240, 0.008), (-0.85, 0.290, 0.015),
        (-1.15, 0.450, 0.010), (1.60, 0.690, 0.015), (1.90, 0.420, 0.012), (2.10, 0.450, 0.008),
        (2.80, 0.560, 0.018), (3.05, 0.590, 0.010), (-2.90, 0.780, 0.014), (-2.00, 0.720, 0.016),
        (-1.75, 0.690, 0.009), (-1.70, 0.340, 0.014), (2.50, 0.260, 0.014), (-0.10, 0.850, 0.012),
    ):
        _place, normal = on(surface, angle, z)
        mark = turned(oval(size, size * 0.72), 40 * math.sin(7 * angle))
        who.add(*spot(surface, angle, z, mark, 0.002, 14, 2), colors["spot"], soft, 0.0, normal)
    top = surface.ray_cast(Vector((-0.03, -0.012, 2)), Vector((0, 0, -1)))[0]
    aside, _normal = on(surface, -1.00, 0.800)
    for base, way, bend, length in (
        (top, Vector((-0.30, 0, 1)), Vector((-0.024, 0, 0.0)), 0.056),
        (top + Vector((0.022, 0.01, 0)), Vector((0.12, 0, 1)), Vector((0.022, 0, 0.0)), 0.074),
        (aside, Vector((-1, 0.30, 0.35)), Vector((0.0, 0, 0.034)), 0.060),
    ):
        way = way.normalized()
        line = smooth([base - way * 0.025, base + way * length * 0.45, base + way * length + bend], 5)
        radii = [0.0145, 0.0145, 0.0140, 0.0135, 0.0130, 0.0130, 0.0135, 0.0145, 0.0140, 0.0105, 0.001]
        made, faces = tube(line, radii, 12)
        tip = len(faces) - 4 * 12
        color = lambda face, tip=tip: colors["sprout"] if face < tip else colors["sprout_tip"]
        who.add(made, faces, color, soft if base is aside else loose(top.z, 1.0), 0.6)


def add_peel(who: Character, surface, colors) -> None:
    """Cooked: what the peeler forgot. Its underpants, some strips and a curl on the head."""
    rings, vertices, faces = 14, [], []
    for r in range(rings + 1):
        for s in range(SEGMENTS):
            angle = math.tau * s / SEGMENTS
            edge = -0.86 + 0.035 * math.sin(5 * angle + 0.6) + 0.025 * math.sin(8 * angle)
            lift = -math.pi / 2 + 0.02 + (edge + math.pi / 2 - 0.02) * min(1.0, r / (rings - 1))
            out = Vector((math.sin(angle) * math.cos(lift), math.cos(angle) * math.cos(lift), math.sin(lift)))
            place, _normal, _face, _distance = surface.ray_cast(HEART, out)
            vertices.append(place + out * (0.010 if r < rings else -0.004))
    for r in range(rings):
        for s in range(SEGMENTS):
            n = (s + 1) % SEGMENTS
            a, b = r * SEGMENTS, (r + 1) * SEGMENTS
            faces.append((a + s, a + n, b + n, b + s))
    who.add(vertices, faces, colors["skin"], "body")
    for angle, z, shape in ((2.55, 0.800, turned(oval(0.030, 0.055, 1.7), 25)), (1.75, 0.560, oval(0.018, 0.050, 1.6))):
        _place, normal = on(surface, angle, z)
        who.add(*spot(surface, angle, z, shape, 0.006), colors["skin"], soft, 0.0, normal)
    # Wet: two clear marks on the forehead, and some drops.
    for angle, z, shape in ((-0.62, 0.815, turned(oval(0.015, 0.042), 38)), (-0.93, 0.742, oval(0.011, 0.014)),
                            (2.20, 0.740, turned(oval(0.016, 0.046), 20))):
        _place, normal = on(surface, angle, z)
        who.add(*spot(surface, angle, z, shape, 0.003), colors["shine"], soft, 0.0, normal)
    for angle, z, size in ((0.62, 0.660, 0.027), (0.95, 0.530, 0.020), (-0.95, 0.510, 0.024), (-0.05, 0.852, 0.021),
                           (-2.60, 0.660, 0.026), (2.30, 0.460, 0.026), (2.90, 0.760, 0.020)):
        _place, normal = on(surface, angle, z)
        who.add(*spot(surface, angle, z, drop(size, size), 0.010, 20, 3), colors["water"], soft, 0.0, normal)
    # A long strip goes round it, from the back to the forehead, and hangs from there in a curl.
    line, steps, last = [], 40, 0.72
    for i in range(steps + 1):
        t = i / steps
        line.append(on(surface, -math.pi + (math.pi + last) * t, 0.300 + 0.570 * t ** 0.85, 0.005))
    sides = [Vector((0, 0, 1)) - normal * normal.z for _place, normal in line]
    line = [place for place, _normal in line]
    start, way = line[-1], (line[-1] - line[-2]).normalized()
    place, out = on(surface, 1.25, 0.75)
    middle = place + out * 0.058

    def curl(t):
        """A corkscrew that hangs."""
        turn, radius = math.radians(62) - math.tau * 2.1 * t, 0.050 - 0.018 * t
        return Vector((middle.x + math.cos(turn) * radius, middle.y + math.sin(turn) * radius, 0.885 - 0.205 * t))

    end, onwards = curl(0), (curl(0.01) - curl(0)).normalized()
    reach = (end - start).length
    for i in range(1, 10):
        t = i / 10
        line.append(start * (2 * t ** 3 - 3 * t * t + 1) + way * reach * (t ** 3 - 2 * t * t + t)
                    + end * (3 * t * t - 2 * t ** 3) + onwards * reach * (t ** 3 - t * t))
    line += [curl(i / 48) for i in range(49)]
    sides += [sides[-1].lerp(Vector((0, 0, 1)), min(1.0, i / 10)) for i in range(1, len(line) - steps)]
    widths = [0.064 - 0.018 * max(0.0, min(1.0, (i - steps) / 14)) for i in range(len(line))]
    made, faces = ribbon(line, sides, widths, 0.010)

    def weight(vertex):
        # The curl moves more than the head.
        far = max(0.0, min(1.0, ((vertex - place).dot(out) + 0.02) / 0.05)) if vertex.z > 0.66 else 0.0
        share = soft(vertex).get("cap", 0.0)
        share += (0.75 - share) * far
        return {"body": 1 - share, "cap": share}

    who.add(made, faces, lambda face: colors["skin"] if face % 4 != 0 else colors["flesh_light"],
            weight, out_of(surface))


def build(colors, is_cooked: bool) -> Character:
    who = Character()
    body, faces = lathe(smooth(BODY, 3), SEGMENTS, shape_of(is_cooked))

    def color(face):
        if not is_cooked:
            return colors["skin"]
        # Each stroke of the peeler, a bit different.
        stroke = (face % SEGMENTS) // (SEGMENTS // FACETS)
        return colors["flesh_light"] if stroke in (1, 4, 6) else colors["flesh"]

    who.add(body, faces, color, soft)
    surface = BVHTree.FromPolygons(body, faces)
    add_face(who, surface, colors, is_cooked)
    if is_cooked:
        add_peel(who, surface, colors)
    else:
        add_skin(who, surface, colors)
    add_limbs(who, out_of(surface))
    return who


run(build, (("sk_potato_raw", 1.0, RAW, False), ("sk_potato_cooked", 0.85, COOKED, True)))
