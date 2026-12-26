"""Build the steak, raw, with its back cooked or cooked, and export it for the game.

    blender --background --factory-startup --python art_source/characters/build_steak.py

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

RAW, SEARED, FAT, GOLDEN = "EC7284", "9A5530", "FBEBD0", "E9BE6E"
MARBLE, GRILL = "F9CFC8", "5A2E17"
BAND, BUTTER, BUTTER_LIGHT, SHINE = "3E7CC4", "FFDD55", "FFEB94", "FFFFFF"
WHITE, BLACK, MOUTH, TONGUE = "FFFFFF", "17120F", "5A1717", "E8705F"
CHEEK = "D94F68"

# How much outline the eyes have, over the one of the body.
THIN = 0.3

# From the front to the back, as (part of the way to the edge, depth). The edge is the fat.
SLAB = [(0.0, 0.150), (0.30, 0.150), (0.60, 0.146), (0.78, 0.138), (0.87, 0.128), (0.90, 0.122),
        (0.95, 0.108), (0.99, 0.070), (1.0, 0.020), (1.0, -0.030), (0.99, -0.080), (0.95, -0.118),
        (0.90, -0.132), (0.87, -0.138), (0.78, -0.148), (0.60, -0.156), (0.30, -0.160), (0.0, -0.160)]
# The rings of faces that are fat, and the first one of the back.
FAT_RINGS, BACK = range(5, 12), 9
SEGMENTS = 64
MIDDLE = Vector((0.0, -0.012, 0.515))


def front(surface, x: float, z: float) -> float:
    place, _normal, _face, _distance = surface.ray_cast(Vector((x, 2, z)), Vector((0, -1, 0)))
    return place.y


def axis(z: float):
    """The middle of the body at a height."""
    return Vector((0.0, MIDDLE.y, z))


def slab(v, angle):
    """Turns the points of a lathe into a thick steak that stands, seen from the front."""
    x, z = math.sin(angle), math.cos(angle)
    k = (abs(x / 0.292) ** 2.5 + abs(z / 0.372) ** 2.5) ** (-1 / 2.5)
    # Wide shoulders, narrow below, and the notch that every good steak has.
    k *= 1 + 0.030 * math.cos(3 * angle + 0.6) + 0.018 * math.cos(5 * angle)
    k *= 1 - 0.14 * math.exp(-(((angle - math.radians(296)) / 0.24) ** 2))
    part = v.xy.length
    side = x * k * part
    height = z * k * part
    side *= 1 + 0.16 * height / 0.37
    return MIDDLE + Vector((side, v.z, height))


def soft(vertex) -> dict[str, float]:
    """The top follows the movements of a hat, but little: the body is almost rigid."""
    t = max(0.0, min(1.0, (vertex.z - 0.60) / 0.28))
    share = 0.35 * t * t * (3 - 2 * t)
    return {"body": 1 - share, "cap": share} if share > 0 else {"body": 1.0}


def out_of(surface):
    """The outline of what comes out of the body grows with the distance to it."""
    def outline(vertex):
        place, normal, _face, _distance = surface.find_nearest(vertex)
        if normal.dot(place - axis(max(0.30, min(0.75, place.z)))) < 0:
            normal = -normal
        return max(0.0, min(1.0, ((vertex - place).dot(normal) - 0.008) / 0.03))
    return outline


def turned(shape, degrees):
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))

    def edge(angle):
        x, y = shape(angle)
        return x * c - y * s, x * s + y * c
    return edge


def add_vein(who: Character, surface, points, radius, color, way) -> None:
    """A thin line over the front (way 1) or the back (way -1)."""
    line = []
    for x, z in points:
        place, _n, _f, _d = surface.ray_cast(Vector((x, 2 * way, z)), Vector((0, -way, 0)))
        line.append(place)
    line = smooth(line, 5)
    last = len(line) - 1
    radii = [max(0.0008, radius * min(1.0, 6 * i / last, 6 * (1 - i / last))) for i in range(last + 1)]
    who.add(*tube(line, radii, 6), color, soft, 0.0)


def add_meat(who: Character, surface, is_seared: bool, way: int) -> None:
    """The marbling of a raw side, or the lines of the pan on a cooked one."""
    if is_seared:
        for shift in (-0.30, -0.15, 0.0, 0.15, 0.30):
            points = []
            for i in range(9):
                t = i / 8 * 2 - 1
                x, z = shift + 0.22 * t, 0.53 + 0.30 * t
                place, _n, _f, _d = surface.ray_cast(Vector((x, 2 * way, z)), Vector((0, -way, 0)))
                if place is not None and abs(place.y - MIDDLE.y) > 0.125:
                    points.append((x, z))
            if len(points) > 2:
                add_vein(who, surface, points, 0.011, GRILL, way)
        return
    for points, radius in (
        ([(-0.205, 0.735), (-0.14, 0.775), (-0.06, 0.770), (0.02, 0.795)], 0.0095),
        ([(0.10, 0.765), (0.165, 0.740), (0.215, 0.680)], 0.0085),
        ([(0.225, 0.600), (0.205, 0.545), (0.215, 0.480)], 0.0075),
        ([(-0.170, 0.300), (-0.115, 0.262), (-0.05, 0.250)], 0.0080),
        ([(0.06, 0.225), (0.125, 0.255), (0.165, 0.310)], 0.0080),
        ([(-0.05, 0.700), (0.0, 0.690), (0.05, 0.705)], 0.0060),
    ):
        add_vein(who, surface, points, radius, MARBLE, way)
    if way < 0:
        for points in ([(-0.15, 0.62), (-0.06, 0.56), (0.03, 0.58), (0.13, 0.52)],
                       [(-0.13, 0.44), (-0.03, 0.40), (0.08, 0.42)]):
            add_vein(who, surface, points, 0.0095, MARBLE, way)


def add_band(who: Character, surface) -> None:
    """For the forehead of who trains to push others."""
    line, sides, steps = [], [], 60
    for i in range(steps + 1):
        angle = math.tau * i / steps
        z = 0.690 + 0.012 * math.sin(angle)
        out = Vector((math.sin(angle) * 0.9, math.cos(angle) * 0.5, 0)).normalized()
        place, _normal, _face, _distance = surface.ray_cast(axis(z), out)
        line.append(place + out * 0.008)
        sides.append(Vector((0, 0, 1)))
    vertices, faces = [], []
    for i in range(steps):
        out = (line[i] - axis(line[i].z)).normalized()
        for up, far in ((-0.031, -0.006), (-0.026, 0.006), (0.026, 0.006), (0.031, -0.006)):
            vertices.append(line[i] + Vector((0, 0, up)) + out * far)
    for i in range(steps):
        n = (i + 1) % steps
        for s in range(4):
            m = (s + 1) % 4
            faces.append((i * 4 + s, i * 4 + m, n * 4 + m, n * 4 + s))
    who.add(vertices, faces, BAND, soft, 0.5)


def add_face(who: Character, surface, cooked: int) -> None:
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
        look = center + Vector((-0.007 * side, 0, -0.006))
        pupil = patch(BVHTree.FromPolygons(*white), look, ahead, oval(0.027, 0.040), 0.004)
        who.add(*pupil, BLACK, eye, 0.0, ahead)
        light = look + Vector((0.010, 0, 0.016))
        shine = patch(BVHTree.FromPolygons(*white), light, ahead, oval(0.0095, 0.012), 0.008)
        who.add(*shine, WHITE, eye, 0.0, ahead)
        # Raw, a lid cuts the eyes: it is always ready to run. Cooked, they are tired.
        if cooked != 1:
            lid, faces = ball(center, (0.060, 0.0475, 0.082), turn)
            tilt = (-0.42 if cooked == 0 else 0.22) * side
            limit = [center.z + (0.034 if cooked == 0 else 0.020) - tilt * (v.x - center.x) for v in lid]
            lid = [Vector((v.x, v.y, max(v.z, h))) for v, h in zip(lid, limit)]
            who.add(lid, faces, RAW if cooked == 0 else SEARED, eye, THIN)
        tilt, height = ((-0.34, 0.575), (0.40, 0.598), (0.30, 0.590))[cooked]
        x = 0.070 * side
        brow = Quaternion((0, 0, 1), -0.25 * side) @ Quaternion((0, 1, 0), tilt * side)
        place = (x, front(surface, x, height) + 0.010, height)
        who.add(*ball(place, (0.050, 0.016, 0.0165), brow, 14, 8), BLACK, "body", 0.0)
        cheek_at = Vector((0.150 * side, 0, 0.392))
        who.add(*patch(surface, cheek_at, ahead, oval(0.028, 0.018), 0.004), CHEEK if cooked < 2 else "C9683A",
                "body", 0.0, ahead)
    middle = Vector((0, 0, 0.350))
    if cooked == 0:
        # Sure of itself, to one side.
        grin = turned(smile(0.080, 0.050), 9)
        who.add(*patch(surface, middle, ahead, grin, 0.003), MOUTH, "body", 0.0, ahead)
        teeth = middle + Vector((0, 0, 0.0065))
        who.add(*patch(surface, teeth, ahead, turned(oval(0.062, 0.0105, 3.2), 9), 0.007), WHITE, "body", 0.0, ahead)
    elif cooked == 1:
        # It bites hard: its back burns.
        who.add(*patch(surface, middle, ahead, oval(0.062, 0.030, 3.5), 0.003), MOUTH, "body", 0.0, ahead)
        for x in (-0.042, -0.014, 0.014, 0.042):
            for z in (-0.0125, 0.0125):
                tooth = patch(surface, middle + Vector((x, 0, z)), ahead, oval(0.0125, 0.0112, 4.0), 0.007, 3, 16)
                who.add(*tooth, WHITE, "body", 0.0, ahead)
    else:
        # A tongue out.
        line = [Vector((x, front(surface, x, middle.z + 0.9 * x * x) + 0.001, middle.z - 2.2 * x * x + 0.008))
                for x in (-0.066, -0.044, -0.022, 0.0, 0.022, 0.044, 0.066)]
        who.add(*tube(smooth(line, 3), 0.0065, 8), MOUTH, "body", 0.0)
        out = middle + Vector((0.024, 0, -0.014))
        who.add(*patch(surface, out, ahead, oval(0.021, 0.028, 2.6), 0.010), TONGUE, "body", 0.0, ahead)


def add_butter(who: Character, surface) -> None:
    """Served: a piece of butter that melts on its head."""
    top = surface.ray_cast(Vector((0.02, MIDDLE.y, 2)), Vector((0, 0, -1)))[0]

    def loose(vertex):
        return {"body": 0.4, "cap": 0.6}

    piece, faces = ball(top + Vector((0, 0, 0.034)), (1, 1, 1), None, 24, 12)
    middle = top + Vector((0, 0, 0.034))
    turn = Quaternion((0, 0, 1), 0.35)
    made = []
    for v in piece:
        v = v - middle
        k = (abs(v.x) ** 6 + abs(v.y) ** 6 + abs(v.z) ** 6) ** (-1 / 6)
        made.append(middle + turn @ Vector((v.x * k * 0.075, v.y * k * 0.060, v.z * k * 0.026)))
    who.add(made, faces, BUTTER_LIGHT, loose, 0.7)
    # What has melted follows the edge and falls to the front.
    for x, length, width in ((-0.058, 0.040, 0.034), (-0.008, 0.020, 0.036), (0.045, 0.120, 0.032), (0.092, 0.030, 0.028)):
        line = []
        for i in range(8):
            t = i / 7
            out = Vector((0, math.sin(t * 1.35), math.cos(t * 1.35)))
            origin = Vector((x, MIDDLE.y, top.z - 0.150))
            place, _n, _f, _d = surface.ray_cast(origin + out * 0.6, -out)
            line.append(place)
        low = line[-1].z
        line.append(Vector((x, front(surface, x, low - length * 0.4), low - length * 0.4)))
        radii = [width] * (len(line) - 1) + [width * 0.8]
        who.add(*tube(line, radii, 10), BUTTER, soft, 0.0)
        who.add(*ball(line[-1], (width * 1.0, width * 0.55, width * 1.2), None, 12, 8), BUTTER, soft, 0.0)


def build(cooked: int) -> Character:
    """`cooked` is 0 raw, 1 with its back cooked and 2 cooked."""
    who = Character()
    # It goes from the back to the front: the lathe wants to go up.
    body, faces = lathe([(r, y) for r, y in reversed(SLAB)], SEGMENTS, slab)
    rings = len(SLAB) - 1

    def color(face):
        ring = rings - 1 - face // SEGMENTS
        is_seared = cooked == 2 or (cooked == 1 and ring >= BACK)
        if ring in FAT_RINGS:
            return GOLDEN if is_seared else FAT
        return SEARED if is_seared else RAW

    who.add(body, faces, color, soft)
    surface = BVHTree.FromPolygons(body, faces)
    add_meat(who, surface, cooked == 2, 1)
    add_meat(who, surface, cooked >= 1, -1)
    add_face(who, surface, cooked)
    if cooked == 2:
        add_butter(who, surface)
    else:
        add_band(who, surface)
    add_limbs(who, out_of(surface))
    return who


run(build, (("sk_steak_raw", 1.0, 0), ("sk_steak_half", 0.93, 1), ("sk_steak_cooked", 0.85, 2)))
