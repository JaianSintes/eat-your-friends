"""Build the second version of the veteran, an old onion, and export it for the game. The first one
stays in the folder above, to compare them.

    blender --background --factory-startup --python art_source/characters/veteran_v2/build_veteran.py

It has the limbs of the ingredients and the first bones of their skeleton, from `ingredient.py`.
The rest is its own: what it wears, its face, its cane and its animations.

The origin is where it stands, out of its cupboard. The door is one more bone, that moves nothing
here: the game turns the door of the cupboard as much as it, so that the hand never lets it go.
"""

import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
import ingredient  # noqa: E402
from ingredient import (  # noqa: E402
    EYE, GLOVE, SHOE, Character, add_limbs, ball, bones, ease, mirror, oval, patch, run, smile, smooth, tube, wave,
)

ingredient.HERE = HERE
ingredient.OUTPUT = ingredient.OUTPUT / "veteran_v2"
# It is wider than the others: with their shoulders, that would be 10 cm inside of it, the arms would
# come out of another place of the skin with each move.
SHOULDER, ELBOW, WRIST = Vector((0.283, 0, 0.425)), Vector((0.360, 0, 0.350)), Vector((0.408, 0.01, 0.255))
ingredient.SHOULDER, ingredient.ELBOW, ingredient.WRIST = SHOULDER, ELBOW, WRIST

SKIN, SKIN_LIGHT, VEIN = "93365F", "A5436D", "6B2145"
# What is below the skin that has come off, and the dry edge of the skin.
LAYER, LAYER_VEIN, PAPER, PAPER_EDGE = "F1D3DF", "D79CB8", "B9785A", "D9A882"
SPOT, WRINKLE, NOSE, CHEEK = "6E3A35", "5A1B3A", "B9486F", "D0607F"
HAIR, HAIR_SHADE = "F7F4EC", "D8D3C8"
BRASS, WOOD, WOOD_DARK, RUBBER = "D2A03C", "8A5530", "5E371E", "2A2422"
SLIPPER, SPROUT, SPROUT_TIP, STRAW = "3F7A5C", "8FBF4A", "B9D977", "CDA77C"
# The dry neck and its stalks, with their lines and what is seen inside of them.
DRY, DRY_LIGHT, DRY_LINE, HOLLOW = "B98A56", "CFA46E", "8A5F38", "4A2E1C"
WHITE, BLACK, MOUTH, TONGUE = "FFFFFF", "17120F", "5A1717", "E8705F"

# Where the long stalk starts to bend.
TIP = Vector((0.060, -0.010, 0.955))
# How much outline the small parts have, over the one of the body.
THIN = 0.3
DEPTH = 0.92

# The bulb, as (radius, height), and the dry neck, as (middle, radius): cut, and open above.
BULB = [(0.0, 0.152), (0.075, 0.150), (0.160, 0.168), (0.232, 0.215), (0.276, 0.285), (0.292, 0.365),
        (0.287, 0.445), (0.264, 0.525), (0.226, 0.598), (0.176, 0.660)]
NECK = [((0.002, -0.019, 0.705), 0.132), ((0.004, -0.021, 0.745), 0.099), ((0.005, -0.022, 0.785), 0.080),
        ((0.004, -0.022, 0.825), 0.071), ((0.002, -0.021, 0.862), 0.070)]
# Each vein is a narrow face, and two wide ones go up to the next.
VEINS, PARTS = 16, (0.0, 0.15, 0.575)
SEGMENTS = VEINS * len(PARTS)

# Where the skin has come off, as (angle from the front, height, width, height of it, turn).
TEARS = [(0.80, 0.622, 0.056, 0.092, -20), (-1.28, 0.470, 0.056, 0.092, 8), (2.62, 0.440, 0.092, 0.130, -6),
         (-2.35, 0.585, 0.050, 0.070, 12), (1.75, 0.300, 0.050, 0.062, 0)]

# The cupboard, in metres of the game over the size of the ingredients. The door turns around
# HINGE, and HANDLE is the one that it has inside, from there and with the door shut.
SIZE = 0.65
HINGE = Vector((-0.35 / SIZE, -0.36 / SIZE, 0.0))
# The same as in `build_cupboard.py`.
HANDLE = Vector((0.340 / SIZE, -0.055 / SIZE, 0.360 / SIZE))
DOOR_OPEN = 1.75
CRACK = 0.62
# Until here its hand goes with the door, and from here the door goes alone.
SHOVE, LET_GO = 1.28, 1.52
# Inside, on the wood of its floor.
INSIDE = Vector((0.07, -0.93, 0.097 / SIZE))

# The hook of the cane is where the right hand rests.
GRIP = Vector((0.372, 0.120, 0.300))


def middle_of(z: float) -> Vector:
    return Vector((0.0, -0.016 + 0.02 * max(0.0, 0.5 - z), z))


def mix(one: str, other: str, share: float) -> str:
    share = max(0.0, min(1.0, share))
    pairs = [(int(one[i:i + 2], 16), int(other[i:i + 2], 16)) for i in (0, 2, 4)]
    return "".join(f"{round(a + (b - a) * share):02X}" for a, b in pairs)


def chance(number: float) -> float:
    """From 0 to 1, always the same for each number."""
    return math.sin(number * 12.9898 + 4.1) * 43758.5453 % 1.0


def skin(group: int, part: int, height: float) -> str:
    dry = (height - 0.650 - 0.080 * chance(group + 3)) / 0.110
    fresh = VEIN if part == 0 else SKIN_LIGHT if group % 3 == 1 else SKIN
    straw = DRY_LINE if part == 0 else DRY_LIGHT if group % 3 == 1 else DRY
    return mix(fresh, straw, dry)


def fade_neck(mesh) -> None:
    """From the skin to the straw without steps: the other parts have one colour in each face."""
    colors = mesh.color_attributes["Color"].data
    rings = (len(BULB) + len(NECK) - 1) * 2
    for index in range(rings * SEGMENTS):
        group, part = divmod(index % SEGMENTS, len(PARTS))
        for corner in mesh.polygons[index].loop_indices:
            height = mesh.vertices[mesh.loops[corner].vertex_index].co.z
            red, green, blue, _alpha = ingredient.linear(skin(group, part, height))
            colors[corner].color = (red, green, blue, colors[corner].color[3])


def finish(*what):
    rig, body = shared_finish(*what)
    fade_neck(body.data)
    return rig, body


shared_finish, ingredient.finish = ingredient.finish, finish


def add_body(who: Character):
    """The bulb and its neck, in one piece with veins from end to end. Above it dries, further in some
    veins than in others."""
    centers = [middle_of(z) for _r, z in BULB] + [Vector(place) for place, _r in NECK]
    radii = [r for r, _z in BULB] + [r for _place, r in NECK]
    centers = smooth(centers, 2)
    radii = [max(0.0, v.x) for v in smooth([Vector((r, 0, 0)) for r in radii], 2)]
    # The edge, broken, and the inside.
    count = len(centers)
    centers += [centers[-1] - Vector((0, 0, 0.004)), centers[-1] - Vector((0, 0, 0.034))]
    radii += [radii[-1] * 0.80, radii[-1] * 0.66]
    vertices, faces, colors = [], [], []
    for i, (center, radius) in enumerate(zip(centers, radii)):
        dry = ease((center.z - 0.70) / 0.12)
        for s in range(SEGMENTS):
            group, part = divmod(s, len(PARTS))
            angle = math.tau * (group + PARTS[part]) / VEINS
            k = 1 + (0.016 + 0.05 * dry) * math.sin(math.pi * max(0.0, (PARTS[part] - 0.075) / 0.925))
            k *= 1 + 0.014 * math.cos(2 * angle + 0.6) + 0.010 * math.cos(3 * angle)
            point = Vector((math.sin(angle) * radius * k, math.cos(angle) * radius * k * DEPTH, 0))
            if i >= count - 1 and i < len(centers) - 1:
                point.z = 0.026 * (chance(group) - 0.5) + (0.008 if part == 2 else -0.004)
            vertices.append(center + point)
    for i in range(len(centers) - 1):
        for s in range(SEGMENTS):
            n = (s + 1) % SEGMENTS
            a, b = i * SEGMENTS, (i + 1) * SEGMENTS
            faces.append((a + s, a + n, b + n, b + s))
            group, part = divmod(s, len(PARTS))
            # `fade_neck` gives the one of the neck, corner by corner.
            colors.append(HOLLOW if i >= count else DRY_LIGHT if i == count - 1 else skin(group, part, 0.0))
    last = (len(centers) - 1) * SEGMENTS
    faces.append(tuple(last + s for s in range(SEGMENTS)))
    colors.append(HOLLOW)
    who.add(vertices, faces, lambda face: colors[face], soft)
    # Without the first ring, that is a point, and without the inside of the neck.
    return BVHTree.FromPolygons(vertices, faces[SEGMENTS:(count - 1) * SEGMENTS])


def soft(vertex) -> dict[str, float]:
    """The neck moves like a hat."""
    cap = ease((vertex.z - 0.62) / 0.18)
    return {"body": 1 - cap, "cap": cap} if cap > 0 else {"body": 1.0}


def front(surface, x: float, z: float) -> float:
    place, _normal, _face, _distance = surface.ray_cast(Vector((x, 2, z)), Vector((0, -1, 0)))
    return place.y


def on(surface, angle: float, z: float, lift: float = 0.0):
    """A point of the surface and the way out of it."""
    out = Vector((math.sin(angle), math.cos(angle) * DEPTH, 0)).normalized()
    place, normal, _face, _distance = surface.ray_cast(middle_of(z), out)
    if normal.dot(out) < 0:
        normal = -normal
    return place + normal * lift, normal


def turned(shape, degrees):
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))

    def edge(angle):
        x, y = shape(angle)
        return x * c - y * s, x * s + y * c
    return edge


def out_of(surface):
    """The outline of what comes out of the body grows with the distance to it."""
    def outline(vertex):
        place, normal, _face, _distance = surface.find_nearest(vertex)
        if normal.dot(place - middle_of(max(0.25, min(0.62, place.z)))) < 0:
            normal = -normal
        return max(0.0, min(1.0, ((vertex - place).dot(normal) - 0.008) / 0.03))
    return outline


def strand(who, line, radii, color, weight, outline=1.0, segments=8, steps=3) -> None:
    """A tube through a few points, with one radius for each."""
    points = smooth(line, steps)
    sizes = [max(0.0008, v.x) for v in smooth([Vector((r, 0, 0)) for r in radii], steps)]
    who.add(*tube(points, sizes, segments), color, weight, outline)


def torn(width: float, height: float, seed: float):
    """The skin of an onion breaks along its veins: with points above and below."""
    def edge(angle):
        c, s = math.cos(angle), math.sin(angle)
        k = 1 + 0.13 * math.cos(3 * angle + seed) + 0.08 * math.cos(5 * angle + 2.1 * seed)
        k += 0.26 * abs(s) ** 6
        return c * width * k, s * height * k
    return edge


def add_tear(who: Character, surface, angle, z, width, height, lean, seed) -> None:
    """The first layer, and around it the thick edge of the skin that is left."""
    _place, out = on(surface, angle, z)
    shape = turned(torn(width, height, seed), lean)
    segments = 24
    # The same axes as `patch`.
    right = Vector((0, 0, 1)).cross(out).normalized()
    up = out.cross(right).normalized()
    if up.z < 0:
        up = -up

    def put(x, y, lift):
        origin = _place + right * x + up * y + out * 0.3
        place, normal, _face, _distance = surface.ray_cast(origin, -out)
        if normal.dot(out) < 0:
            normal = -normal
        return place + normal * lift

    # From outside: it comes off the body, bends over its edge and goes down to the layer.
    rings = ((1.24, -0.003), (1.13, 0.006), (1.03, 0.0125), (0.97, 0.0115), (0.95, 0.002))
    vertices = []
    for k, lift in rings:
        for s in range(segments):
            x, y = shape(math.tau * s / segments)
            vertices.append(put(x * k, y * k, lift))
    faces, colors = [], []
    for r in range(len(rings) - 1):
        for s in range(segments):
            n = (s + 1) % segments
            a, b = r * segments, (r + 1) * segments
            faces.append((a + s, a + n, b + n, b + s))
            colors.append((SKIN, SKIN, PAPER, PAPER_EDGE)[r])
    who.add(vertices, faces, lambda face: colors[face], soft, 0.0, out)
    inner = lambda a: tuple(1.05 * v for v in shape(a))
    who.add(*patch(surface, _place, out, inner, 0.0045, 3, segments), LAYER, soft, 0.0, out)
    for x, k in ((-0.5, 0.52), (0.0, 0.70), (0.5, 0.52)):
        spot = put(x * width, 0, 0)
        line = turned(oval(0.0032, height * k), lean)
        who.add(*patch(surface, spot, out, line, 0.0075, 2, 8), LAYER_VEIN, soft, 0.0, out)
    # A strip that still hangs, and curls.
    x, y = shape(math.radians(118))
    base, way = put(x * 1.0, y * 1.0, 0.007), (right * 0.45 - up).normalized()
    add_curl(who, base, out, way, width * 0.62, height * 1.05)


def add_curl(who: Character, base, out, way, width, length, look=(SKIN_LIGHT, PAPER_EDGE, PAPER)) -> None:
    """A strip of paper that goes away from the body and rolls up."""
    side = way.cross(out).normalized()
    line, point, steps = [], base - way * 0.012, 7
    for i in range(steps + 1):
        t = i / steps
        line.append(point.copy())
        bend = 0.25 + 3.9 * t * t
        point += (way * math.cos(bend) + out * math.sin(bend)) * length / steps
    vertices, faces, colors = [], [], []
    for i, place in enumerate(line):
        t = i / steps
        along = (line[min(i + 1, steps)] - line[max(i - 1, 0)]).normalized()
        thick = side.cross(along).normalized() * 0.0028
        half = side * width * 0.5 * (1 - 0.86 * t)
        vertices += [place - half + thick, place + half + thick, place + half - thick, place - half - thick]
    for i in range(steps):
        for s in range(4):
            n = (s + 1) % 4
            faces.append((i * 4 + s, i * 4 + n, i * 4 + 4 + n, i * 4 + 4 + s))
            colors.append((look[0], look[1], look[2], look[1])[s])
    faces += [(0, 1, 2, 3), tuple(steps * 4 + s for s in range(4))]
    colors += [look[2], look[1]]
    who.add(vertices, faces, lambda face: colors[face], soft, 0.35)


def add_age(who: Character, surface) -> None:
    """What has come off, spots, wrinkles and roots."""
    for seed, (angle, z, width, height, lean) in enumerate(TEARS):
        add_tear(who, surface, angle, z, width, height, lean, seed * 1.7 + 0.4)
    for angle, z, size in ((-0.52, 0.655, 0.014), (-0.70, 0.628, 0.009), (-0.36, 0.672, 0.007), (0.22, 0.682, 0.010),
                           (-0.95, 0.560, 0.012), (1.30, 0.455, 0.013), (1.18, 0.420, 0.008), (1.60, 0.520, 0.011),
                           (-2.00, 0.330, 0.016), (-1.75, 0.300, 0.009), (3.05, 0.640, 0.015), (2.05, 0.600, 0.013)):
        _place, normal = on(surface, angle, z)
        shape = turned(oval(size, size * 0.74), 40 * math.sin(7 * angle))
        who.add(*patch(surface, _place, normal, shape, 0.0025, 2, 8), SPOT, soft, 0.0, normal)
    for z, half, sag in ((0.640, 0.30, 0.010), (0.664, 0.22, 0.008)):
        line = [on(surface, half * x / 6 - 0.04, z - sag * math.cos(x / 6 * math.pi), 0.0005)[0] for x in range(-6, 7)]
        who.add(*tube(line, [0.001, *[0.0042] * 11, 0.001], 5), WRINKLE, soft, 0.0)
    for side in (-1, 1):
        for turn in (-0.30, 0.0, 0.30):
            line = [on(surface, side * (0.74 + 0.045 * k), 0.500 + turn * (0.035 + 0.045 * k), 0.0005)[0] for k in range(4)]
            who.add(*tube(line, [0.0036, 0.0036, 0.003, 0.0008], 5), WRINKLE, "body", 0.0)
    for i in range(7):
        angle = math.tau * i / 7 + 0.2
        out = Vector((math.sin(angle), math.cos(angle), 0))
        start = Vector((0, -0.01, 0.160)) + out * 0.045
        strand(who, [start, start + out * 0.022 + Vector((0, 0, -0.036)),
                     start + out * (0.030 + 0.014 * math.sin(5 * angle)) + Vector((0, 0, -0.072))],
               [0.008, 0.006, 0.001], STRAW, "body", 0.4, 5, 2)


# The dry stalks, as (points from the middle of the cut, radius, how much its end hangs): the long one
# goes up and falls to its right, and the others have broken near the neck.
STALKS = [
    ([(0.030, 0.004, -0.045), (0.036, 0.008, 0.040), (0.062, 0.012, 0.112), (0.118, 0.014, 0.150),
      (0.180, 0.014, 0.128), (0.216, 0.012, 0.066), (0.232, 0.010, -0.002)], 0.0235, 1.0),
    ([(0.030, -0.034, -0.045), (0.040, -0.044, 0.030), (0.068, -0.056, 0.064), (0.104, -0.064, 0.050),
      (0.116, -0.066, 0.016)], 0.021, 0.4),
    ([(-0.034, 0.012, -0.045), (-0.040, 0.016, 0.022), (-0.062, 0.024, 0.056), (-0.096, 0.030, 0.054),
      (-0.114, 0.032, 0.022)], 0.0235, 0.4),
    ([(-0.022, -0.036, -0.045), (-0.030, -0.044, 0.040), (-0.052, -0.054, 0.078), (-0.086, -0.062, 0.070)], 0.020, 0.4),
    ([(0.004, 0.034, -0.045), (0.006, 0.040, 0.012), (0.012, 0.050, 0.044)], 0.021, 0.0),
]


def add_stalk(who: Character, line, radius: float, hang: float, seed: int) -> None:
    """A dry leaf, rolled up like a straw: with lines, dents and its end open."""
    top = Vector(NECK[-1][0])
    points = smooth([top + Vector(p) for p in line], 4 if hang == 1.0 else 3)
    count, sides = len(points), 8
    radii = [radius * (1.12 - 0.24 * i / (count - 1) + 0.07 * math.sin(2.3 * i + seed)) for i in range(count)]
    # Its end opens a bit, and goes in again.
    radii[-1] *= 1.16
    way = (points[-1] - points[-2]).normalized()
    points += [points[-1] - way * 0.001, points[-1] - way * 0.020]
    radii += [radii[-1] * 0.68, radii[-1] * 0.50]
    vertices, faces, colors = [], [], []
    for i, point in enumerate(points):
        along = way if i >= count - 1 else (points[i + 1] - points[max(i - 1, 0)]).normalized()
        across = along.cross(Vector((0, 1, 0))).normalized()
        out = along.cross(across)
        for s in range(sides):
            angle = math.tau * s / sides
            k = radii[i] * (1.0 if s % 2 else 0.90)
            broken = 0.007 * (chance(s + 7 * seed) - 0.3) if i in (count - 1, count) else 0.0
            vertices.append(point + (across * math.cos(angle) + out * math.sin(angle) * 0.86) * k + along * broken)
    for i in range(len(points) - 1):
        for s in range(sides):
            n = (s + 1) % sides
            a, b = i * sides, (i + 1) * sides
            faces.append((a + s, a + n, b + n, b + s))
            dry = (DRY_LIGHT, DRY, DRY_LINE, DRY)[(s + seed) % 4]
            colors.append(HOLLOW if i >= count else DRY_LIGHT if i == count - 1 else mix(dry, DRY_LINE, 0.25 * i / count))
    last = (len(points) - 1) * sides
    faces.append(tuple(last + s for s in range(sides)))
    colors.append(HOLLOW)
    base = points[0]

    def weight(vertex):
        tip = hang * ease(((vertex - base).length - 0.07) / 0.12)
        return {"cap": 1 - tip, "tip": tip} if tip > 0 else {"cap": 1.0}
    who.add(vertices, faces, lambda face: colors[face], weight, lambda v: 0.75 if v.z > top.z - 0.01 or hang == 1.0 else 0.0)


def add_top(who: Character, surface) -> None:
    """What is left of its leaves, the only one that is still alive, and the paper that comes off."""
    for seed, (line, radius, hang) in enumerate(STALKS):
        add_stalk(who, line, radius, hang, seed)
    top = Vector(NECK[-1][0])
    # It comes out of the middle, and its end is flat like a leaf.
    line = [top + Vector(p) for p in ((-0.006, 0.0, -0.040), (-0.008, 0.004, 0.040), (-0.014, 0.012, 0.096),
                                      (-0.044, 0.022, 0.130), (-0.088, 0.030, 0.126))]
    strand(who, line, [0.013, 0.013, 0.016, 0.017, 0.001], SPROUT, "cap", 0.7, 8, 3)
    line = [top + Vector(p) for p in ((0.012, 0.012, -0.040), (0.014, 0.014, 0.030), (0.022, 0.020, 0.066))]
    strand(who, line, [0.010, 0.010, 0.001], SPROUT_TIP, "cap", 0.6, 7, 3)
    for angle, z, width, length in ((-0.55, 0.800, 0.040, 0.075), (1.75, 0.790, 0.044, 0.085), (-1.95, 0.770, 0.050, 0.090),
                                    (2.95, 0.800, 0.046, 0.085)):
        base, out = on(surface, angle, z, 0.004)
        add_curl(who, base, out, (Vector((0, 0, -1)) + out * out.z).normalized(), width, length, (DRY, DRY_LIGHT, DRY_LINE))


def add_eyes(who: Character, surface) -> None:
    ahead = Vector((0, 1, 0))
    for side, tag in ((-1, "l"), (1, "r")):
        eye, look = f"eye_{tag}", f"look_{tag}"
        center = eye_place(surface, side)
        turn = Quaternion((0, 0, 1), -0.24 * side)
        white = ball(center, (0.055, 0.040, 0.076), turn, 16, 9)
        who.add(*white, WHITE, eye, THIN)
        spot = center + Vector((-0.007 * side, 0, -0.012))
        tree = BVHTree.FromPolygons(*white)
        who.add(*patch(tree, spot, ahead, oval(0.026, 0.037), 0.004, 3, 22), BLACK, look, 0.0, ahead)
        who.add(*patch(tree, spot + Vector((0.010, 0, 0.015)), ahead, oval(0.0095, 0.012), 0.008, 2, 14), WHITE, look, 0.0,
                ahead)
        # Its lids weigh, more on the outside, and below it has bags.
        lid, faces = ball(center, (0.060, 0.0475, 0.082), turn, 14, 8)
        lid = [Vector((v.x, v.y, max(v.z, center.z + 0.026 - 0.22 * side * (v.x - center.x)))) for v in lid]
        who.add(lid, faces, SKIN_LIGHT, eye, THIN)
        bag, faces = ball(center, (0.059, 0.0465, 0.084), turn, 14, 8)
        bag = [Vector((v.x, v.y, min(v.z, center.z - 0.050))) for v in bag]
        who.add(bag, faces, VEIN, eye, THIN)
        # Shut of joy: they are inside the body until it is happy.
        arc = []
        for i in range(9):
            t = -1 + i / 4
            x, z = center.x + 0.046 * t, center.z - 0.022 + 0.044 * (1 - t * t)
            arc.append(Vector((x, front(surface, x, z) + 0.006, z)))
        who.add(*tube(arc, [0.002, *[0.0095] * 7, 0.002], 6), BLACK, f"joy_{tag}", 0.0)
        brow = [Vector((side * x, front(surface, side * x, z) + 0.020, z))
                for x, z in ((0.012, 0.580), (0.032, 0.592), (0.066, 0.606), (0.104, 0.600), (0.142, 0.568))]
        strand(who, brow, [0.002, 0.017, 0.022, 0.018, 0.001], HAIR, f"brow_{tag}", 0.6)
        # Some hairs that go their own way.
        for x, z, dx, dz in ((0.050, 0.610, 0.020, 0.032), (0.092, 0.606, 0.034, 0.024)):
            start = Vector((side * x, front(surface, side * x, z) + 0.020, z))
            strand(who, [start, start + Vector((side * dx * 0.6, 0.010, dz * 0.8)),
                         start + Vector((side * dx * 1.3, 0.012, dz))], [0.011, 0.007, 0.001], HAIR, f"brow_{tag}", 0.5, 6, 2)
        cheek, normal = on(surface, 0.62 * side, 0.392)
        who.add(*patch(surface, cheek, normal, oval(0.033, 0.024), 0.007, 3, 20), CHEEK, f"cheek_{tag}", 0.0, normal)


def eye_place(surface, side: int) -> Vector:
    return Vector((EYE.x * side, front(surface, EYE.x * side, EYE.z) - 0.004, EYE.z))


def add_glasses(who: Character, surface) -> None:
    """Round and of brass, a bit fallen."""
    middle = Vector((0, front(surface, 0, EYE.z) + 0.036, EYE.z - 0.010))
    for side in (-1, 1):
        ring = []
        for i in range(21):
            angle = math.tau * i / 20
            x, z = side * 0.083 + 0.074 * math.cos(angle), 0.080 * math.sin(angle)
            ring.append(middle + Vector((x, -0.040 * abs(x) / 0.157 + 0.10 * z * 0.3, z)))
        who.add(*tube(ring, 0.0082, 6), BRASS, "body", THIN)
        start = middle + Vector((side * 0.156, -0.040, 0.012))
        ear, out = on(surface, 1.50 * side, EYE.z + 0.030)
        bend, away = on(surface, 0.98 * side, EYE.z + 0.015)
        strand(who, [start, bend + away * 0.016, ear + out * 0.004], [0.007] * 3, BRASS, "body", THIN, 6, 4)
    bridge = [middle + Vector((x, y, z)) for x, y, z in ((-0.012, -0.002, 0.012), (0, 0.004, 0.022), (0.012, -0.002, 0.012))]
    strand(who, bridge, [0.0078] * 3, BRASS, "body", THIN, 8, 4)


def add_beard(who: Character, surface):
    """One piece from ear to ear, with a point in each of its locks. Gives back the surface that the
    mouth has below."""
    locks, parts, rows, back = 9, 6, 9, 2
    columns = locks * parts
    vertices, faces, colors = [], [], []
    for c in range(columns + 1):
        a = -1 + 2 * c / columns
        angle = 1.12 * a
        # 0 between two locks and 1 in the middle of one.
        ridge = abs(math.sin(math.pi * c / parts))
        top = 0.336 + 0.120 * abs(a) ** 2.4
        length = (0.232 - 0.120 * abs(a) ** 1.5) * (0.72 + 0.28 * ridge ** 1.3)
        end = 1 - max(0.0, (abs(a) - 0.90) / 0.10)
        line = []
        for r in range(rows + 1):
            t = r / rows
            z = top - length * t
            place, out = on(surface, angle, max(z, 0.235), 0.0)
            flat = Vector((out.x, out.y, 0)).normalized()
            thick = 0.036 * math.sin(math.pi * min(1.0, 0.04 + 0.72 * t)) * (0.62 + 0.38 * ridge * min(1.0, 2.2 * t))
            place = Vector((place.x, place.y, z)) + flat * (thick * (0.35 + 0.65 * end) + 0.022 * t * t - 0.004 * (t == 0))
            # The points come together below.
            line.append(place + Vector((-0.050 * a * t * t, 0, 0)))
        tip = line[-1]
        behind = on(surface, angle, max(0.235, top - length * 0.25), -0.012)[0]
        for r in range(1, back + 1):
            line.append(tip.lerp(Vector((behind.x, behind.y, top - length * 0.25)), r / back))
        vertices += line
    size = rows + back + 1
    for c in range(columns):
        for r in range(size - 1):
            a, b = c * size + r, (c + 1) * size + r
            faces.append((a, b, b + 1, a + 1))
            colors.append(HAIR_SHADE if r >= rows or (c % parts in (0, parts - 1) and r > 2) else HAIR)
    who.add(vertices, faces, lambda face: colors[face], "beard",
            lambda v: max(0.0, min(1.0, (0.40 - v.z) / 0.08)) * 0.9 + 0.1, None)
    # Called after the body: until now there is nothing else.
    return BVHTree.FromPolygons(who.vertices, who.faces[SEGMENTS:])


def add_mouth(who: Character, surface, beard) -> None:
    ahead = Vector((0, 1, 0))
    nose = Vector((0, front(surface, 0, 0.412) + 0.022, 0.412))
    who.add(*ball(nose, (0.043, 0.040, 0.037), None, 14, 8), NOSE, "nose", THIN)
    who.add(*ball(nose + Vector((-0.012, 0.030, 0.014)), (0.010, 0.006, 0.007), None, 8, 5), CHEEK, "nose", 0.0)
    middle = Vector((0, 0, 0.336))
    who.add(*patch(beard, middle, ahead, smile(0.074, 0.060), 0.008, 4, 24), MOUTH, "mouth", 0.0, ahead)
    who.add(*patch(beard, middle + Vector((0, 0, -0.035)), ahead, oval(0.028, 0.013), 0.012, 2, 16), TONGUE, "mouth", 0.0, ahead)
    # The only one that it has left.
    tooth = patch(beard, middle + Vector((0.017, 0, -0.004)), ahead, oval(0.013, 0.016, 4.0), 0.014, 3, 16)
    who.add(*tooth, WHITE, "mouth", 0.0, ahead)
    for side, tag in ((-1, "l"), (1, "r")):
        line = []
        for x, z, lift in ((0.0, 0.380, 0.026), (0.046, 0.366, 0.030), (0.096, 0.348, 0.028), (0.142, 0.356, 0.026),
                           (0.164, 0.386, 0.026), (0.150, 0.406, 0.028)):
            line.append(Vector((side * x, front(surface, side * x, z) + lift, z)))
        strand(who, line, [0.012, 0.031, 0.030, 0.019, 0.010, 0.001], HAIR, f"moustache_{tag}", 0.8, 8, 3)


def add_cane(who: Character) -> None:
    """Its hook, crooked as all of it, and the rubber of the end."""
    x, y, z = GRIP
    shaft = [Vector((x + dx, y, h)) for dx, h in ((0.004, 0.012), (-0.004, 0.090), (0.006, 0.170), (0.0, 0.250))]
    hook = [Vector((x, y - 0.052 + 0.052 * math.cos(a), z - 0.024 + 0.040 * math.sin(a))) for a in
            (0.0, 0.8, 1.57, 2.35, 3.14, 3.7)]
    line = [*shaft, *hook]
    who.add(*tube(smooth(line, 3), [0.0135] * ((len(line) - 1) * 3) + [0.010], 8), WOOD, "cane", 0.7)
    for h, dx in ((0.105, -0.003), (0.185, 0.006)):
        who.add(*ball((x + dx, y, h), (0.0185, 0.0185, 0.010), None, 10, 6), WOOD_DARK, "cane", 0.5)
    who.add(*tube([(x, y, 0.226), (x, y, 0.246)], 0.0168, 12), BRASS, "cane", 0.4)
    who.add(*ball((x + 0.004, y, 0.014), (0.021, 0.021, 0.014), None, 12, 6), RUBBER, "cane", 0.5)


def add_slippers(who: Character) -> None:
    who.colors = [SLIPPER if color == SHOE else color for color in who.colors]
    for side, tag in ((-1, "l"), (1, "r")):
        who.add(*ball((0.104 * side, 0.100, 0.066), (0.021, 0.021, 0.019), None, 10, 7), GLOVE, f"foot_{tag}", 0.5)


def hold_shoulders(who: Character, first: int) -> None:
    """The start of each arm belongs to the body: it always comes out of the same place."""
    for side, tag in ((-1, "l"), (1, "r")):
        start, way = mirror(SHOULDER, side), (mirror(ELBOW, side) - mirror(SHOULDER, side)).normalized()
        for index in range(first, len(who.vertices)):
            share = who.weights[index].get(f"upper_arm_{tag}", 0.0)
            still = share * (1 - ease(((who.vertices[index] - start).dot(way) + 0.012) / 0.040))
            if still > 0:
                who.weights[index] = who.weights[index] | {f"upper_arm_{tag}": share - still, "body": still}


def build() -> Character:
    who = Character()
    surface = add_body(who)
    beard = add_beard(who, surface)
    add_age(who, surface)
    add_top(who, surface)
    add_eyes(who, surface)
    add_glasses(who, surface)
    add_mouth(who, surface, beard)
    add_cane(who)
    first = len(who.vertices)
    add_limbs(who, out_of(surface))
    hold_shoulders(who, first)
    add_slippers(who)
    return who


def skeleton() -> list:
    """The one of the ingredients, and its own."""
    up = Vector((0, 0, 0.05))
    found = [*bones(), ("tip", "cap", TIP, TIP + up),
             ("door", None, HINGE, HINGE + up), ("cane", "root", GRIP, GRIP + up)]
    face = {"nose": (0, 0.250, 0.412), "mouth": (0, 0.256, 0.350), "beard": (0, 0.215, 0.310)}
    for side, tag in ((-1, "l"), (1, "r")):
        face |= {
            f"joy_{tag}": (0.066 * side, 0.235, 0.470), f"brow_{tag}": (0.075 * side, 0.225, 0.595),
            f"cheek_{tag}": (0.155 * side, 0.200, 0.392), f"moustache_{tag}": (0.0, 0.275, 0.374),
        }
    found += [(name, "body", Vector(place), Vector(place) + up) for name, place in face.items()]
    # In the middle of each eye: the pupil turns around it.
    for side, tag in ((-1, "l"), (1, "r")):
        place = Vector((EYE.x * side, 0.234, EYE.z))
        found.append((f"look_{tag}", f"eye_{tag}", place, place + up))
    return found


# From here, how it moves. The ways are the ones of the character: +X to its right, +Y forwards.

def scale(pose, name: str, x: float = 1.0, up: float = 1.0) -> None:
    """The bones of the face point up."""
    pose.rig.pose.bones[name].scale = (x, up, x)


def there_and_back(t: float, start: float, end: float, soft_by: float) -> float:
    return ease((t - start) / soft_by) * (1 - ease((t - end + soft_by) / soft_by))


def carried_by(pose, name: str, place) -> Vector:
    """Where a point of the rest pose goes with that bone."""
    bone = pose.rig.pose.bones[name]
    return bone.matrix @ bone.bone.matrix_local.inverted() @ Vector(place)


def reach(pose, side: int, wrist: Vector, hand: Vector, elbow: Vector) -> None:
    """The arm goes to that point, and stretches if it is far. `elbow` is where it bends to."""
    tag = "r" if side > 0 else "l"
    bpy.context.view_layer.update()
    rest = [mirror(p, side) for p in (SHOULDER, ELBOW, WRIST)]
    upper, lower = (rest[1] - rest[0]).length, (rest[2] - rest[1]).length
    start = carried_by(pose, "body", rest[0])
    way = wrist - start
    far = way.length
    stretch = max(1.0, far / ((upper + lower) * 0.985))
    a, b = upper * stretch, lower * stretch
    far = max(far, abs(a - b) * 1.05)
    along = (a * a - b * b + far * far) / (2 * far)
    way.normalize()
    aside = (elbow - way * elbow.dot(way)).normalized()
    bend = start + way * along + aside * math.sqrt(max(0.0, a * a - along * along))
    end = start + way * far
    for name, place, look in ((f"upper_arm_{tag}", start, bend - start), (f"lower_arm_{tag}", bend, end - bend),
                              (f"hand_{tag}", end, hand)):
        bone = pose.rig.pose.bones[name]
        local = bone.bone.matrix_local
        now = (bone.bone.tail_local - bone.bone.head_local).normalized()
        turn = now.rotation_difference(look.normalized()) @ local.to_quaternion()
        size = Matrix.Diagonal((1, 1 if name.startswith("hand") else stretch, 1, 1))
        bone.matrix = Matrix.Translation(place) @ turn.to_matrix().to_4x4() @ size
        bpy.context.view_layer.update()


def hold_cane(pose, offset=(0, 0, 0), lean_x: float = 0.0, lean_y: float = 0.0) -> None:
    """The cane goes there, and the hand with it."""
    pose.move("cane", *offset)
    pose.turn("cane", x=lean_x, y=lean_y)
    bpy.context.view_layer.update()
    grip = carried_by(pose, "cane", GRIP + Vector((-0.008, -0.052, 0.050)))
    down = carried_by(pose, "cane", GRIP + Vector((-0.008, 0.010, 0.0))) - grip
    reach(pose, 1, grip, down, Vector((1.0, -0.6, 0.1)))


# The left hand, on the back that hurts: the wrist, in the axes of the body, and the way of the hand.
BACK = (Vector((-0.318, -0.110, 0.300)), Vector((0.75, -0.55, -0.25)))


def on_the_back(pose) -> tuple[Vector, Vector]:
    bpy.context.view_layer.update()
    place = carried_by(pose, "body", BACK[0])
    return place, carried_by(pose, "body", BACK[0] + BACK[1]) - place


def handle_at(angle: float) -> Vector:
    return HINGE + Matrix.Rotation(angle, 3, "Z") @ HANDLE


def left_hand(pose, door_share: float = 0.0, angle: float = DOOR_OPEN) -> None:
    """On its back, on the handle of the door, or on its way."""
    place, way = on_the_back(pose)
    if door_share > 0:
        handle = handle_at(angle)
        shoulder = carried_by(pose, "body", mirror(SHOULDER, -1))
        to_door = (handle - shoulder).normalized()
        # Around the body, and without going through the door.
        arch = Vector((0.0, 0.10, 0.02)) * math.sin(math.pi * door_share)
        place = place.lerp(handle - to_door * 0.055, door_share) + arch
        way = way.normalized().lerp(to_door, door_share)
    reach(pose, -1, place, way, Vector((-1.0, -0.5, -0.35 + 0.2 * door_share)))


def door(pose, angle: float) -> None:
    pose.turn("door", z=math.degrees(angle))


def face(pose, joy: float = 0.0, fright: float = 0.0, blink: float = 0.0, look: float = 0.0, whiskers: float = 0.0) -> None:
    """`joy` shuts its eyes and opens its mouth, `fright` opens its eyes, and `look` is to its left."""
    for side, tag in ((-1, "l"), (1, "r")):
        shut = ease(joy * 1.6)
        height = (1 + 0.20 * fright) * (1 - 0.9 * max(0.0, min(1.0, blink)))
        scale(pose, f"eye_{tag}", 1 + 0.10 * fright - 0.55 * shut, height * (1 - 0.92 * shut))
        pose.move(f"eye_{tag}", y=-0.060 * shut)
        pose.turn(f"look_{tag}", z=20 * look)
        scale(pose, f"joy_{tag}", max(0.02, shut), max(0.02, shut))
        pose.move(f"joy_{tag}", y=0.036 * shut - 0.060 * (1 - shut))
        pose.move(f"brow_{tag}", z=0.034 * fright + 0.022 * joy)
        pose.turn(f"brow_{tag}", y=side * (-10 * fright + 8 * joy))
        scale(pose, f"cheek_{tag}", 1 + 0.35 * joy, 1 + 0.35 * joy)
        pose.move(f"cheek_{tag}", z=0.014 * joy)
        pose.turn(f"moustache_{tag}", y=-side * (14 * joy + whiskers - 7 * fright))
    # At rest, only a small grin is seen below its moustache.
    scale(pose, "mouth", 0.55 + 0.45 * joy + 0.05 * fright, 0.36 + 0.64 * joy + 0.30 * fright)


def body(pose, lean: float = 0.0, aside: float = 0.0, turn: float = 0.0, stretch: float = 1.0) -> None:
    """Over its posture: the years bend it forwards."""
    pose.turn("body", x=-5 + lean, y=aside, z=turn)
    pose.stretch("body", stretch)


def idle(pose, t: float) -> None:
    """It breathes three times, and looks at one side and at the other."""
    air = wave(t, 3, -0.25)
    left, right = there_and_back(t, 0.44, 0.64, 0.055), there_and_back(t, 0.64, 0.85, 0.060)
    side = left - right
    # The eyes go first.
    ahead = there_and_back(t, 0.42, 0.62, 0.030) - there_and_back(t, 0.625, 0.83, 0.030)
    late = there_and_back(t, 0.46, 0.665, 0.060) - there_and_back(t, 0.665, 0.875, 0.060)
    body(pose, lean=1.6 * air, aside=1.2 * wave(t), turn=30 * side, stretch=1 + 0.022 * air)
    pose.turn("cap", x=-1.5 * wave(t, 3, -0.35), y=7 * (side - late), z=9 * (late - side))
    pose.turn("tip", y=4 * wave(t, 3, -0.42) + 10 * (side - late))
    pose.turn("beard", x=2.4 * wave(t, 3, -0.38), y=6 * (side - late))
    blink = max(1 - abs(t - when) / 0.014 for when in (0.13, 0.30, 0.43, 0.635, 0.90))
    twitch = there_and_back(t, 0.20, 0.27, 0.015) * wave(t, 40)
    face(pose, blink=blink, look=ahead, whiskers=7 * twitch + 2 * air)
    for tag in "lr":
        pose.move(f"brow_{tag}", z=0.012 * abs(ahead))
    hold_cane(pose)
    left_hand(pose)
    door(pose, DOOR_OPEN)


def nod(pose, t: float) -> None:
    """Somebody speaks to it: two nods."""
    dip = abs(math.sin(math.tau * t)) * (1 - 0.35 * t)
    body(pose, lean=-11 * dip, stretch=1 - 0.02 * dip)
    late = abs(math.sin(math.tau * max(0.0, t - 0.07))) * (1 - t)
    pose.turn("cap", x=9 * (late - dip * 0.4))
    pose.turn("tip", x=8 * late)
    pose.turn("beard", x=13 * late)
    face(pose, whiskers=9 * dip)
    for tag in "lr":
        pose.move(f"brow_{tag}", z=0.018 * math.sin(math.pi * t))
    hold_cane(pose)
    left_hand(pose)
    door(pose, DOOR_OPEN)


def happy(pose, t: float) -> None:
    """Two small hops, as high as its back lets it, with the cane up."""
    joy = ease(t / 0.12) * (1 - ease((t - 0.86) / 0.14))
    hop, crouched = 0.0, 0.0
    for start, end, height in ((0.16, 0.44, 0.105), (0.52, 0.76, 0.070)):
        if start < t < end:
            k = (t - start) / (end - start)
            hop = height * 4 * k * (1 - k)
        for when in (start - 0.03, end + 0.03):
            crouched = max(crouched, 1 - abs(t - when) / 0.065)
    late = 0.0
    for start, end, height in ((0.20, 0.50, 1.0), (0.56, 0.84, 0.7)):
        if start < t < end:
            late = height * math.sin(math.tau * (t - start) / (end - start))
    pose.move("root", z=hop)
    body(pose, lean=11 * joy, aside=4 * wave(t, 2) * joy, stretch=1 - 0.085 * crouched + 0.55 * hop)
    pose.turn("cap", x=-8 * late)
    pose.turn("tip", x=-6 * late, y=-20 * late)
    pose.turn("beard", x=5 * joy - 16 * late)
    face(pose, joy=joy, whiskers=8 * late)
    for side, tag in ((-1, "l"), (1, "r")):
        bend = 26 * crouched + 210 * hop
        pose.turn(f"upper_leg_{tag}", x=bend, y=-side * 80 * hop)
        pose.turn(f"lower_leg_{tag}", x=-1.8 * bend)
        pose.turn(f"foot_{tag}", x=0.8 * bend * (1 - 6 * hop))
    # The feet stay on the floor when the legs bend.
    if hop <= 0:
        pose.move("root", z=-0.018 * crouched)
    shake = 5 * wave(t, 4) * joy
    hold_cane(pose, (0.050 * joy, 0.070 * joy, 0.235 * joy), 24 * joy, 26 * joy + shake)
    place, way = on_the_back(pose)
    bpy.context.view_layer.update()
    fist = carried_by(pose, "body", (-0.435, 0.080, 0.530 + 0.030 * wave(t, 4)))
    arch = Vector((-0.10, 0.03, 0)) * math.sin(math.pi * joy)
    reach(pose, -1, place.lerp(fist, joy) + arch, way.normalized().lerp(Vector((-0.25, 0.15, 1)), joy), Vector((-1, -0.4, -0.5)))
    door(pose, DOOR_OPEN)


def shuffle(pose, t: float, steps: float, amount: float) -> None:
    """Short and quick steps."""
    if amount <= 0:
        return
    for tag, shift in (("l", 0.0), ("r", 0.5)):
        swing, bend = wave(t, steps, shift), max(0.0, math.cos(math.tau * (t * steps + shift)))
        pose.turn(f"upper_leg_{tag}", x=(30 * swing + 14 * bend) * amount)
        pose.turn(f"lower_leg_{tag}", x=(-6 - 48 * bend) * amount)
        pose.turn(f"foot_{tag}", x=(-10 * swing + 14 * bend) * amount)


def over_the_step(way: float) -> float:
    """How high the floor is on that part of the way in, with a hop over the edge."""
    return INSIDE.z * ease((way - 0.42) / 0.30) + 0.045 * math.sin(math.pi * max(0.0, min(1.0, (way - 0.30) / 0.50)))


def shut(pose, t: float) -> None:
    """It has seen the chef: a start, a hand to the door, and it pulls backwards until it is shut."""
    fright = ease(t / 0.08) * (1 - 0.5 * ease((t - 0.85) / 0.15))
    start = math.sin(math.pi * min(1.0, t / 0.18)) if t < 0.18 else 0.0
    grip = ease((t - 0.06) / 0.17)
    pull = ease((t - 0.25) / 0.57)
    # The door follows, and gains speed until it slams.
    angle = DOOR_OPEN * (1 - max(0.0, min(1.0, (t - 0.27) / 0.55)) ** 1.55)
    slam = max(0.0, 1 - abs(t - 0.86) / 0.07)
    effort = there_and_back(t, 0.22, 0.88, 0.12)
    toward = grip * (1 - pull)
    way = Vector((-0.115 * toward, -0.02 * toward, 0)) + Vector((INSIDE.x, INSIDE.y, 0)) * pull
    pose.move("root", way.x, way.y, 0.075 * start + over_the_step(pull))
    body(pose, lean=9 * start - 4 * toward + 25 * effort, aside=-9 * toward, turn=26 * toward + 12 * effort * (1 - pull),
         stretch=1 + 0.10 * start - 0.09 * slam)
    pose.turn("cap", x=-13 * effort + 14 * slam - 10 * start)
    pose.turn("tip", x=-10 * effort + 16 * slam, y=-22 * start)
    pose.turn("beard", x=-14 * effort + 12 * slam - 18 * start)
    face(pose, fright=fright, look=0.7 * toward, blink=slam * 0.9, whiskers=6 * wave(t, 6) * effort)
    shuffle(pose, t - 0.25, 5.5, there_and_back(t, 0.25, 0.82, 0.08))
    # The cane goes in the air, as in a race.
    hurry = there_and_back(t, 0.05, 0.97, 0.12)
    hold_cane(pose, (-0.020 * hurry, 0.060 * hurry, 0.060 * hurry), 26 * hurry + 8 * wave(t, 5) * effort, -6 * hurry)
    left_hand(pose, grip * (1 - ease((t - 0.90) / 0.10)), angle)
    door(pose, angle)


def through(t: float, *keys) -> float:
    """From one (time, value) to the next, slow at both."""
    value = keys[0][1]
    for (start, _low), (end, high) in zip(keys, keys[1:]):
        value += (high - value) * ease((t - start) / (end - start)) if t > start else 0.0
    return value


def open_up(pose, t: float) -> None:
    """It opens a crack, looks, goes out with its hand on the door all the way, and ends with a small
    shove: the door does the last part alone, and bounces."""
    shove = max(0.0, min(1.0, (t - 0.800) / 0.105))
    angle = through(t, (0.08, 0.0), (0.17, CRACK), (0.43, CRACK), (0.785, SHOVE))
    angle += (DOOR_OPEN - SHOVE) * (1 - (1 - shove) ** 1.8)
    after = max(0.0, (t - 0.905) / 0.095)
    angle -= 0.075 * math.sin(math.pi * min(1.0, after * 1.25)) * (1 - after)
    grip = ease(t / 0.08) * (1 - ease((t - 0.880) / 0.115))
    place_x = through(t, (0.08, INSIDE.x), (0.18, 0.185), (0.45, 0.185), (0.78, 0.075), (0.88, 0.0))
    place_y = through(t, (0.08, INSIDE.y), (0.18, -0.660), (0.44, -0.660), (0.785, -0.215), (0.800, -0.225), (0.885, -0.055),
                      (0.985, 0.0))
    pose.move("root", place_x, place_y, over_the_step(place_y / INSIDE.y))
    peek = there_and_back(t, 0.10, 0.50, 0.09)
    side = there_and_back(t, 0.18, 0.31, 0.035) - there_and_back(t, 0.31, 0.45, 0.035)
    effort = there_and_back(t, 0.43, 0.80, 0.10)
    # It takes a bit of a run-up, and puts its weight in it.
    ready, push = there_and_back(t, 0.755, 0.835, 0.035), there_and_back(t, 0.805, 0.965, 0.055)
    body(pose, lean=-9 * peek - 7 * effort + 6 * ready - 13 * push, aside=6 * peek - 5 * push,
         turn=-12 * peek + 14 * side + 10 * effort + 16 * ready - 20 * push,
         stretch=1 - 0.05 * peek - 0.05 * ready + 0.05 * push)
    pose.turn("cap", x=6 * peek + 7 * effort - 8 * ready + 12 * push, y=6 * side)
    pose.turn("tip", x=8 * effort + 10 * push, y=9 * wave(t, 3) * effort + 16 * wave(t, 6) * push)
    pose.turn("beard", x=8 * effort + 4 * peek + 12 * push, y=6 * side)
    proud = there_and_back(t, 0.88, 1.0, 0.055)
    blink = max(1 - abs(t - 0.46) / 0.03, 1 - abs(t - 0.93) / 0.045)
    face(pose, fright=0.55 * peek * (1 - ready), look=side + 0.5 * (effort + push), blink=blink, whiskers=5 * ready - 7 * push - 5 * proud)
    shuffle(pose, t - 0.46, 5.5, there_and_back(t, 0.45, 0.80, 0.07))
    # One foot stays behind for the shove.
    pose_leg = max(ready, push)
    if t > 0.79:
        pose.turn("upper_leg_l", x=20 * push)
        pose.turn("lower_leg_l", x=-14 * push)
        pose.turn("upper_leg_r", x=-20 * pose_leg)
        pose.turn("foot_r", x=-12 * pose_leg)
    lift = there_and_back(t, 0.42, 0.96, 0.09)
    hold_cane(pose, (-0.010 * lift, 0.040 * lift - 0.05 * push, 0.030 * lift + 0.015 * abs(wave(t, 5)) * effort + 0.03 * push), 14 * lift - 18 * push, 8 * push)
    left_hand(pose, grip, min(angle, LET_GO) if t < 0.905 else LET_GO)
    door(pose, angle)


# Name, function, frames, and whether it repeats.
ANIMATIONS = (
    ("idle", idle, 240, True),
    ("nod", nod, 24, False),
    ("happy", happy, 42, False),
    ("shut", shut, 33, False),
    ("open", open_up, 69, False),
)

if __name__ == "__main__":
    run(build, (("sk_veteran", 1.0),), False, skeleton(), ANIMATIONS)
