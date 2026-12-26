"""Build the chef and export it for the game.

    blender --background --factory-startup --python art_source/characters/build_chef.py

It has its own skeleton and its own animations. How the meshes are made and exported is in
`ingredient.py`. Real metres: it is 2.2 m high with its hat.
"""

import math
import sys
from pathlib import Path

from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from ingredient import (  # noqa: E402
    Character, ball, ease, lathe, limb_weights, mirror, oval, patch, run, smooth, tube, wave,
)

WHITE, BLACK, CLOTH, FOLD = "FFFFFF", "17120F", "F1EBDF", "BDB6AA"
APRON, STRING, TROUSERS, SCARF = "2B3A55", "1D2942", "7C8596", "D9442F"
SKIN, NOSE, CHEEK, HAIR = "F2B48C", "E88467", "EB8F74", "3B2216"
SHOE, SOLE, MOUTH, TOOTH = "2A2320", "EFE7DA", "5A1717", "FFFDF4"

THIN = 0.3
SEGMENTS = 40
DEPTH = 0.92

SHOULDER, ELBOW, WRIST = Vector((0.340, 0, 1.360)), Vector((0.510, 0, 1.090)), Vector((0.590, 0.040, 0.800))
HIP, KNEE, ANKLE = Vector((0.185, 0, 0.600)), Vector((0.200, 0.025, 0.350)), Vector((0.205, 0, 0.110))
EYE = Vector((0.074, 0.172, 1.745))

# Half of the width of the jacket, as (radius, height): a barrel with a belly.
JACKET = [(0.0, 0.545), (0.230, 0.550), (0.375, 0.590), (0.450, 0.690), (0.482, 0.830), (0.478, 0.970),
          (0.445, 1.110), (0.392, 1.240), (0.330, 1.350), (0.245, 1.440), (0.150, 1.490), (0.0, 1.500)]
HEAD = [(0.0, 1.455), (0.120, 1.465), (0.196, 1.510), (0.228, 1.580), (0.222, 1.660), (0.202, 1.745),
        (0.180, 1.830), (0.120, 1.900), (0.0, 1.915)]
BAND = [(0.0, 1.845), (0.196, 1.850), (0.202, 1.900), (0.206, 1.965), (0.150, 1.975)]
PUFF = [(0.150, 1.965), (0.206, 1.968), (0.262, 2.010), (0.292, 2.070), (0.276, 2.135), (0.205, 2.180),
        (0.100, 2.196), (0.0, 2.192)]


def bones() -> list:
    """Name, parent, start and end."""
    found = [
        ("root", None, Vector(), Vector((0, 0, 0.2))),
        ("body", "root", Vector((0, 0, 0.60)), Vector((0, 0, 1.15))),
        ("chest", "body", Vector((0, 0, 1.15)), Vector((0, 0, 1.47))),
        ("head", "chest", Vector((0, 0, 1.47)), Vector((0, 0, 1.85))),
        ("hat", "head", Vector((0, 0, 1.90)), Vector((0, 0, 2.18))),
    ]
    for side, tag in ((-1, "l"), (1, "r")):
        eye = mirror(EYE, side)
        arm = [mirror(p, side) for p in (SHOULDER, ELBOW, WRIST)]
        leg = [mirror(p, side) for p in (HIP, KNEE, ANKLE)]
        found += [
            (f"eye_{tag}", "head", eye, eye + Vector((0, 0, 0.08))),
            (f"brow_{tag}", "head", eye + Vector((0, 0.03, 0.09)), eye + Vector((0, 0.03, 0.15))),
            (f"moustache_{tag}", "head", Vector((0.02 * side, 0.21, 1.62)), Vector((0.20 * side, 0.17, 1.62))),
            (f"upper_arm_{tag}", "chest", arm[0], arm[1]),
            (f"lower_arm_{tag}", f"upper_arm_{tag}", arm[1], arm[2]),
            (f"hand_{tag}", f"lower_arm_{tag}", arm[2], arm[2] + (arm[2] - arm[1]).normalized() * 0.15),
            (f"upper_leg_{tag}", "root", leg[0], leg[1]),
            (f"lower_leg_{tag}", f"upper_leg_{tag}", leg[1], leg[2]),
            (f"foot_{tag}", f"lower_leg_{tag}", leg[2], leg[2] + Vector((0, 0.15, 0))),
        ]
    return found


def belly(v, angle):
    """Less deep than wide, and out in front."""
    y = v.y * DEPTH
    if y > 0:
        y *= 1 + 0.16 * math.exp(-(((v.z - 0.84) / 0.22) ** 2))
    return Vector((v.x, y, v.z))


def torso(vertex) -> dict[str, float]:
    share = ease((vertex.z - 1.02) / 0.28)
    return {"body": 1 - share, "chest": share}


def front(surface, x: float, z: float) -> float:
    return surface.ray_cast(Vector((x, 2, z)), Vector((0, -1, 0)))[0].y


def add_clothes(who: Character):
    jacket, faces = lathe(smooth(JACKET, 3), SEGMENTS, belly)
    who.add(jacket, faces, CLOTH, torso)
    surface = BVHTree.FromPolygons(jacket, faces)
    ahead = Vector((0, 1, 0))
    # The fold of the jacket, and two lines of buttons.
    heights = [0.985 + 0.045 * i for i in range(10)]
    fold = [Vector((0.105 - 0.02 * (z - 0.98), 0, z)) for z in heights]
    fold = [Vector((v.x, front(surface, v.x, v.z) + 0.001, v.z)) for v in fold]
    who.add(*tube(fold, [0.001, *[0.0055] * 8, 0.001], 8), FOLD, torso, 0.0)
    for x in (-0.085, 0.060):
        for z in (1.060, 1.165, 1.270):
            place = Vector((x, front(surface, x, z) + 0.004, z))
            who.add(*ball(place, (0.021, 0.013, 0.021), None, 10, 6), BLACK, torso, 0.0)
    # The apron of a French cook: from the waist to the knees, all around but the back.
    rings, columns = 7, 34
    vertices, faces = [], []
    for r in range(rings + 1):
        z = 0.965 - 0.60 * r / rings
        for c in range(columns + 1):
            angle = math.radians(-128 + 256 * c / columns)
            way = Vector((math.sin(angle), math.cos(angle), 0))
            wide = surface.ray_cast(Vector((0, 0, max(z, 0.80))), way)[0]
            radius = Vector((wide.x, wide.y)).length * (1 - 0.10 * ease((0.80 - z) / 0.45))
            radius += 0.014 + 0.010 * math.sin(angle * 9) * (r / rings) ** 2
            vertices.append(Vector((way.x * radius, way.y * radius, z)))
    inside = [Vector((v.x * 0.975, v.y * 0.975, v.z)) for v in vertices]
    count, wide = len(vertices), columns + 1
    for r in range(rings):
        for c in range(columns):
            a, b = r * wide + c, (r + 1) * wide + c
            faces += [(a, a + 1, b + 1, b), (count + b, count + b + 1, count + a + 1, count + a)]
    edge = [c for c in range(wide)] + [r * wide + columns for r in range(1, rings + 1)]
    edge += [rings * wide + c for c in range(columns - 1, -1, -1)] + [r * wide for r in range(rings - 1, 0, -1)]
    faces += [(a, count + a, count + b, b) for a, b in zip(edge, edge[1:] + edge[:1])]
    who.add(vertices + inside, faces, APRON, "body")
    belt = [math.tau * i / 32 for i in range(33)]
    belt = [surface.ray_cast(Vector((0, 0, 0.965)), Vector((math.sin(a), math.cos(a), 0)))[0] * 1.012 for a in belt]
    belt = [Vector((v.x, v.y, 0.965)) for v in belt]
    who.add(*tube(belt, 0.017, 6), STRING, "body", 0.4)
    back = Vector((0, min(v.y for v in belt) - 0.012, 0.965))
    who.add(*ball(back, (0.035, 0.026, 0.030)), STRING, "body", 0.6)
    for side in (-1, 1):
        loop = smooth([back, back + Vector((0.09 * side, -0.02, 0.05)), back + Vector((0.13 * side, -0.02, -0.01)), back], 5)
        who.add(*tube(loop, 0.013, 6), STRING, "body", 0.6)
        tail = smooth([back, back + Vector((0.04 * side, -0.03, -0.08)), back + Vector((0.06 * side, -0.02, -0.19))], 5)
        who.add(*tube(tail, 0.014, 6), STRING, "body", 0.6)
    # The scarf hides where the head meets the body.
    ring = [math.tau * i / 32 for i in range(33)]
    ring = [Vector((0.195 * math.sin(a), 0.180 * math.cos(a) + 0.006, 1.462 - 0.022 * math.cos(a))) for a in ring]
    who.add(*tube(ring, 0.043, 8), SCARF, "chest")
    knot = Vector((0.0, front(surface, 0.0, 1.405) + 0.012, 1.405))
    who.add(*ball(knot, (0.040, 0.032, 0.036)), SCARF, "chest")
    for side in (-1, 1):
        turn = Quaternion((0, 1, 0), 0.50 * side)
        who.add(*ball(knot + Vector((-0.040 * side, 0.034, -0.072)), (0.032, 0.014, 0.070), turn, 14, 8), SCARF, "chest")


def add_face(who: Character) -> None:
    head, faces = lathe(smooth(HEAD, 2), 32, lambda v, angle: Vector((v.x, v.y * 0.93 + 0.012, v.z)))
    who.add(head, faces, SKIN, "head")
    surface = BVHTree.FromPolygons(head, faces)
    ahead = Vector((0, 1, 0))
    who.add(*ball((0, -0.056, 1.665), (0.224, 0.168, 0.150), None, 18, 8), HAIR, "head", 0.7)
    who.add(*ball((0, 0.238, 1.668), (0.063, 0.062, 0.054)), NOSE, "head", 0.7)
    for side, tag in ((-1, "l"), (1, "r")):
        eye = f"eye_{tag}"
        center = mirror(EYE, side)
        turn = Quaternion((0, 0, 1), -0.24 * side)
        white = ball(center, (0.056, 0.042, 0.070), turn, 16, 9)
        who.add(*white, WHITE, eye, THIN)
        ball_tree = BVHTree.FromPolygons(*white)
        look = center + Vector((-0.010 * side, 0, -0.012))
        who.add(*patch(ball_tree, look, ahead, oval(0.023, 0.032), 0.004, 3, 20), BLACK, eye, 0.0, ahead)
        light = look + Vector((0.009, 0, 0.013))
        who.add(*patch(ball_tree, light, ahead, oval(0.008, 0.010), 0.008, 2, 12), WHITE, eye, 0.0, ahead)
        # Its lids are half closed and lean to the nose: it is never in a good mood.
        lid, lid_faces = ball(center, (0.0605, 0.0480, 0.0755), turn, 16, 8)
        limit = [center.z + 0.022 + 0.34 * side * (v.x - center.x) for v in lid]
        lid = [Vector((v.x, v.y, max(v.z, h))) for v, h in zip(lid, limit)]
        who.add(lid, lid_faces, SKIN, eye, THIN)
        brow = Quaternion((0, 0, 1), -0.35 * side) @ Quaternion((0, 1, 0), -0.38 * side)
        place = Vector((0.082 * side, 0.200, 1.822))
        who.add(*ball(place, (0.066, 0.024, 0.024), brow, 16, 8), HAIR, f"brow_{tag}", 0.4)
        cheek = patch(surface, Vector((0.150 * side, 0, 1.655)), Vector((0.75 * side, 1, 0)), oval(0.036, 0.025), 0.004, 3, 18)
        who.add(*cheek, CHEEK, "head", 0.0, ahead)
        who.add(*ball((0.222 * side, 0.0, 1.690), (0.028, 0.040, 0.054)), SKIN, "head", 0.6)
        # A moustache with the ends curled up.
        line = [(0.004, 0.232, 1.622), (0.070, 0.246, 1.592), (0.145, 0.222, 1.578), (0.212, 0.180, 1.602),
                (0.245, 0.160, 1.655), (0.224, 0.165, 1.700), (0.186, 0.180, 1.692), (0.190, 0.185, 1.664)]
        radii = [0.024, 0.038, 0.037, 0.030, 0.021, 0.015, 0.011, 0.002]
        line = smooth([mirror(p, side) for p in line], 4)
        thick = [radii[min(i // 4, 7)] + (radii[min(i // 4 + 1, 7)] - radii[min(i // 4, 7)]) * (i % 4) / 4 for i in range(len(line))]
        thick[0] = 0.012
        who.add(*tube(line, thick, 10), HAIR, f"moustache_{tag}", 0.6)
    grin = patch(surface, Vector((0, 0, 1.545)), ahead, oval(0.088, 0.034, 2.4), 0.003, 4, 24)
    who.add(*grin, MOUTH, "head", 0.0, ahead)
    for x in (-0.057, -0.019, 0.019, 0.057):
        size = oval(0.0175, 0.017 if abs(x) < 0.03 else 0.014, 4.0)
        who.add(*patch(surface, Vector((x, 0, 1.556)), ahead, size, 0.007, 2, 12), TOOTH, "head", 0.0, ahead)


def add_hat(who: Character) -> None:
    def pleats(v, angle):
        far = min(1.0, v.xy.length / 0.25) * ease((v.z - 1.985) / 0.06)
        k = 1 + 0.055 * math.cos(9 * angle) * far
        return Vector((v.x * k, v.y * k, v.z + 0.012 * math.cos(2 * angle + 0.6) * far))

    tilt = Matrix.Translation((0, 0.004, 1.90)) @ Matrix.Rotation(math.radians(-5), 4, "Y")
    tilt = tilt @ Matrix.Rotation(math.radians(3), 4, "X") @ Matrix.Translation((0, 0, -1.90))
    puff, faces = lathe(smooth(PUFF, 2), 45, pleats)
    who.add([tilt @ v for v in puff], faces, WHITE, "hat")
    band, faces = lathe(BAND, 32)
    who.add([tilt @ v for v in band], faces, CLOTH, "head")


def add_limbs(who: Character) -> None:
    for side, tag in ((-1, "l"), (1, "r")):
        arm = [mirror(p, side) for p in (SHOULDER, ELBOW, WRIST)]
        names = [f"upper_arm_{tag}", f"lower_arm_{tag}"]
        weight = limb_weights(arm, names, 0.07)
        inside = arm[0] + Vector((-0.09 * side, 0, 0.03))
        forearm = smooth([arm[1].lerp(arm[2], k) for k in (-0.10, 0.12, 0.40, 0.75, 1.05)], 4)
        radii = [0.066, 0.070, 0.074, 0.079, 0.084, 0.088, 0.090, 0.090, 0.088, 0.085, 0.081, 0.076, 0.071,
                 0.066, 0.062, 0.058, 0.056]
        who.add(*tube(forearm, radii, 14), SKIN, weight)
        # Rolled up over the elbow.
        sleeve = smooth([inside, arm[0], arm[0].lerp(arm[1], 0.55), arm[0].lerp(arm[1], 1.02)], 4)
        radii = [0.100, 0.108, 0.114, 0.118, 0.120, 0.118, 0.115, 0.112, 0.108, 0.105, 0.102, 0.100, 0.098]
        who.add(*tube(sleeve, radii, 16), CLOTH, weight, lambda v: ease((abs(v.x) - 0.36) / 0.05))
        end = arm[0].lerp(arm[1], 0.99)
        way = (arm[1] - arm[0]).normalized()
        turn = Vector((0, 0, 1)).rotation_difference(way)
        who.add(*ball(end, (0.113, 0.113, 0.034), turn, 16, 6), FOLD, weight)
        who.add(*ball(arm[0], (0.119, 0.112, 0.112), None, 14, 8), CLOTH, f"upper_arm_{tag}",
                lambda v: ease((abs(v.x) - 0.36) / 0.05))
        hand = f"hand_{tag}"
        way = (arm[2] - arm[1]).normalized()
        turn = Vector((0, 0, -1)).rotation_difference(way)
        palm = arm[2] + way * 0.095
        who.add(*ball(palm, (0.070, 0.100, 0.102), turn), SKIN, hand)
        for spread in (-0.066, 0.0, 0.066):
            tip = palm + turn @ Vector((-0.012 * side, spread, -0.102))
            who.add(*ball(tip, (0.038, 0.038, 0.072), turn, 10, 7), SKIN, hand)
        thumb = palm + turn @ Vector((-0.028 * side, 0.106, -0.018))
        lean = turn @ Quaternion((1, 0, 0), math.radians(55))
        who.add(*ball(thumb, (0.036, 0.036, 0.066), lean, 10, 7), SKIN, hand)

        leg = [mirror(p, side) for p in (HIP, KNEE, ANKLE)]
        names = [f"upper_leg_{tag}", f"lower_leg_{tag}"]
        line = smooth([leg[0] + Vector((0, 0, 0.06)), leg[0], leg[1], leg[2]], 4)
        radii = [0.150, 0.150, 0.149, 0.147, 0.144, 0.140, 0.135, 0.130, 0.126, 0.122, 0.119, 0.118, 0.118]
        who.add(*tube(line, radii, 16), TROUSERS, limb_weights(leg, names, 0.06))
        foot = f"foot_{tag}"
        shoe, faces = ball(leg[2] + Vector((0.006 * side, 0.060, -0.022)), (0.112, 0.190, 0.092))
        who.add([Vector((v.x, v.y, max(v.z, 0.024))) for v in shoe], faces, SHOE, foot)
        sole, faces = ball(leg[2] + Vector((0.006 * side, 0.062, -0.088)), (0.118, 0.198, 0.028), None, 16, 6)
        who.add([Vector((v.x, v.y, max(v.z, 0.0))) for v in sole], faces, SOLE, foot)


def build() -> Character:
    who = Character()
    add_limbs(who)
    add_clothes(who)
    add_face(who)
    add_hat(who)
    return who


def arm(pose, side: int, upper, lower, hand=None) -> None:
    """Points an arm. The ways are the ones of the right one, in the axes of the chest."""
    tag = "r" if side > 0 else "l"
    before = Quaternion()
    for name, way in ((f"upper_arm_{tag}", upper), (f"lower_arm_{tag}", lower), (f"hand_{tag}", hand or lower)):
        bone = pose.rig.data.bones[name]
        rest = bone.matrix_local.to_quaternion()
        now = (bone.tail_local - bone.head_local).normalized()
        whole = now.rotation_difference(mirror(way, side).normalized())
        turn = before.inverted() @ whole
        pose.rig.pose.bones[name].rotation_quaternion = rest.inverted() @ turn @ rest
        before = whole


def mix(a, b, t: float):
    return Vector(a).lerp(Vector(b), t)


# Arms, as the ways of its three parts.
REST = (Vector((0.42, 0.10, -0.90)), Vector((0.12, 0.30, -0.95)), Vector((0.0, 0.25, -0.97)))
HOLD = (Vector((0.02, 0.80, -0.60)), Vector((-0.12, 0.98, -0.12)), Vector((-0.45, 0.88, -0.10)))
CLAWS = (Vector((0.60, 0.62, 0.10)), Vector((0.10, 0.75, 0.66)), Vector((-0.20, 0.90, -0.40)))
OPEN = (Vector((0.95, 0.30, 0.15)), Vector((0.62, 0.72, 0.30)), Vector((0.30, 0.90, 0.30)))
SHUT = (Vector((0.10, 0.95, -0.30)), Vector((-0.45, 0.88, -0.10)), Vector((-0.80, 0.58, -0.10)))


def arms(pose, a, b=None, t: float = 0.0) -> None:
    for side in (-1, 1):
        arm(pose, side, *(mix(x, y, t) for x, y in zip(a, b or a)))


def blink(pose, t: float, when: float) -> None:
    closed = max(0.0, 1 - abs(t - when) / 0.04)
    for tag in "lr":
        pose.rig.pose.bones[f"eye_{tag}"].scale = (1, 1 - 0.9 * closed, 1)


def whiskers(pose, angle: float) -> None:
    for side, tag in ((-1, "l"), (1, "r")):
        pose.turn(f"moustache_{tag}", y=-side * angle)


def stomp(pose, t: float, angle: float, knee: float) -> None:
    for side, tag, shift in ((-1, "l", 0.0), (1, "r", 0.5)):
        swing = wave(t, 1, shift)
        bend = max(0.0, math.cos(math.tau * (t + shift)))
        pose.turn(f"upper_leg_{tag}", x=angle * swing + 12 * bend, y=-side * 3)
        pose.turn(f"lower_leg_{tag}", x=-6 - knee * bend)
        pose.turn(f"foot_{tag}", x=-angle * 0.4 * swing + 14 * bend)


def idle(pose, t: float) -> None:
    pose.stretch("body", 1 + 0.014 * wave(t, 2))
    pose.turn("body", y=1.4 * wave(t))
    pose.turn("chest", x=1.5 * wave(t, 2, -0.1))
    pose.turn("head", x=-1.5 * wave(t, 2, -0.15), z=9 * wave(t))
    pose.turn("hat", y=2.5 * wave(t, 1, -0.12))
    whiskers(pose, 4 * wave(t, 4) * max(0.0, wave(t, 1, 0.1)))
    sway = 0.05 * wave(t, 2, -0.1)
    arms(pose, [way + Vector((sway, 0, 0)) for way in REST])
    blink(pose, t, 0.62)


def march(pose, t: float) -> None:
    """Heavy and fast: the belly goes first."""
    stomp(pose, t, 44, 58)
    bounce = abs(wave(t, 1, 0.25))
    pose.move("body", z=0.045 * bounce)
    pose.stretch("body", 0.975 + 0.045 * bounce)
    pose.turn("body", x=-7, y=5 * wave(t, 1, 0.25), z=8 * wave(t))
    pose.turn("chest", x=-4, z=5 * wave(t))
    pose.turn("head", x=8 - 3 * bounce, z=-10 * wave(t))
    pose.turn("hat", x=6 * wave(t, 2, 0.05), y=-6 * wave(t, 1, 0.12))
    whiskers(pose, 7 * wave(t, 2, 0.1))


def walk(pose, t: float) -> None:
    march(pose, t)
    for side, shift in ((-1, 0.5), (1, 0.0)):
        swing = wave(t, 1, shift)
        arm(pose, side, (0.50, 0.75 * swing, -0.80), (0.10, 0.55 + 0.75 * swing, -0.60 + 0.35 * swing))


def sneak(pose, t: float) -> None:
    """Claws up, as a monster of cartoons. A cook of that size cannot hide."""
    for side, shift in ((-1, 0.0), (1, 0.5)):
        lift = 0.12 * wave(t, 2, shift)
        arm(pose, side, CLAWS[0] + Vector((0, 0, lift)), CLAWS[1] + Vector((0, 0, lift)), CLAWS[2])
    pose.turn("head", x=9)
    for side, tag in ((-1, "l"), (1, "r")):
        pose.move(f"brow_{tag}", z=-0.012)


def crouch(pose, t: float) -> None:
    pose.turn("body", x=-9, z=7 * wave(t))
    pose.stretch("body", 1 + 0.012 * wave(t, 2))
    sneak(pose, t)
    for side, tag in ((-1, "l"), (1, "r")):
        pose.turn(f"upper_leg_{tag}", x=26, y=-side * 7)
        pose.turn(f"lower_leg_{tag}", x=-44)
        pose.turn(f"foot_{tag}", x=18)


def crouch_walk(pose, t: float) -> None:
    stomp(pose, t, 30, 82)
    bounce = abs(wave(t, 1, 0.25))
    pose.move("body", z=0.050 * bounce)
    pose.turn("body", x=-11, y=6 * wave(t, 1, 0.25), z=6 * wave(t))
    pose.turn("hat", x=5 * wave(t, 2, 0.05))
    sneak(pose, t)


def grab(pose, t: float) -> None:
    """Open, and shut."""
    reach = ease(t / 0.35)
    close = ease((t - 0.35) / 0.25)
    pose.turn("body", x=-16 * reach + 6 * close)
    pose.turn("chest", x=-10 * reach)
    pose.turn("head", x=14 * reach)
    pose.turn("hat", x=-10 * reach + 14 * close)
    pose.turn("upper_leg_r", x=26 * reach)
    pose.turn("upper_leg_l", x=-18 * reach)
    whiskers(pose, 14 * reach)
    if t < 0.35:
        arms(pose, REST, OPEN, reach)
    else:
        arms(pose, OPEN, HOLD, close)


def miss(pose, t: float) -> None:
    """It hugs the air, falls forward a bit, and looks at its hands."""
    reach, shut = ease(t / 0.16), ease((t - 0.14) / 0.12)
    lost, back = ease((t - 0.34) / 0.16), ease((t - 0.86) / 0.14)
    lean = reach * (1 - lost)
    pose.turn("body", x=-24 * lean - 3 * lost * (1 - back))
    pose.turn("chest", x=-12 * lean)
    pose.turn("head", x=16 * lean - 22 * lost * (1 - back), z=12 * wave(t, 3) * lost * (1 - back))
    pose.turn("hat", x=22 * math.sin(math.pi * min(1.0, t / 0.5)))
    pose.turn("upper_leg_r", x=30 * lean)
    pose.turn("upper_leg_l", x=-24 * lean)
    whiskers(pose, -16 * lost * (1 - back))
    for tag in "lr":
        pose.move(f"brow_{tag}", z=0.022 * lost * (1 - back))
    look = (Vector((0.35, 0.60, -0.70)), Vector((-0.15, 0.90, 0.35)), Vector((0.10, 0.75, 0.65)))
    if t < 0.14:
        arms(pose, REST, OPEN, reach)
    elif t < 0.34:
        arms(pose, OPEN, SHUT, shut)
    elif t < 0.86:
        arms(pose, SHUT, look, lost)
    else:
        arms(pose, look, REST, back)


def carry(pose, t: float) -> None:
    """What it holds fights, and it laughs."""
    laugh = abs(wave(t, 3))
    pose.turn("body", x=5, y=2.5 * wave(t))
    pose.stretch("body", 1 + 0.016 * laugh)
    pose.turn("head", x=5 + 3 * laugh, y=4 * wave(t))
    pose.turn("hat", y=5 * wave(t, 1, -0.1))
    whiskers(pose, 8 * laugh)
    shake = 0.05 * wave(t, 2)
    for side in (-1, 1):
        arm(pose, side, *(way + Vector((0, 0, shake * side)) for way in HOLD))


def carry_walk(pose, t: float) -> None:
    march(pose, t)
    pose.turn("body", x=4, y=5 * wave(t, 1, 0.25), z=3 * wave(t))
    pose.turn("chest")
    pose.turn("head", x=4, z=-3 * wave(t))
    shake = 0.05 * wave(t, 2, 0.1)
    for side in (-1, 1):
        arm(pose, side, *(way + Vector((0, 0, shake)) for way in HOLD))


def place(pose, t: float) -> None:
    """It leaves it there and dusts its hands."""
    down, clean = ease(t / 0.25), ease((t - 0.30) / 0.15)
    end = ease((t - 0.85) / 0.15)
    pose.turn("body", x=-18 * down * (1 - clean))
    pose.turn("chest", x=-10 * down * (1 - clean) + 5 * clean * (1 - end))
    pose.turn("head", x=10 * down * (1 - clean) - 6 * clean * (1 - end))
    pose.turn("hat", x=8 * wave(t, 2) * (1 - end))
    whiskers(pose, 12 * clean * (1 - end))
    low = (Vector((0.15, 0.75, -0.75)), Vector((-0.05, 0.90, -0.45)), Vector((-0.2, 0.90, -0.30)))
    if t < 0.30:
        arms(pose, HOLD, low, down)
        return
    rub = 0.30 * wave((t - 0.45) / 0.40, 3) * (1 - end)
    for side in (-1, 1):
        dust = (Vector((0.42, 0.62, -0.62)), Vector((-0.62, 0.72, 0.22 + rub * side)), Vector((-0.62, 0.60, 0.45 + rub * side)))
        arm(pose, side, *(mix(mix(a, b, clean), c, end) for a, b, c in zip(low, dust, REST)))


def smell(pose, t: float) -> None:
    """Its nose goes up, and it fills itself with air."""
    sniff = abs(wave(t, 4))
    pose.stretch("body", 1.02 + 0.035 * sniff)
    pose.turn("chest", x=9 + 3 * sniff)
    pose.turn("head", x=17 + 5 * sniff, z=30 * wave(t))
    pose.turn("hat", x=-9 - 5 * sniff)
    whiskers(pose, 13 * sniff)
    pose.move("chest", z=0.012 * sniff)
    for tag in "lr":
        pose.rig.pose.bones[f"eye_{tag}"].scale = (1, 0.25, 1)
    back = (Vector((0.62, -0.42, -0.72)), Vector((0.30, -0.10, -0.95)), Vector((0.55, 0.10, -0.75)))
    arms(pose, back, REST, 0.25 * sniff)


def fall(pose, t: float) -> None:
    pose.turn("body", x=6, y=5 * wave(t))
    pose.turn("head", x=-10)
    pose.turn("hat", x=10 + 6 * wave(t, 2))
    whiskers(pose, 24)
    for side, tag, shift in ((-1, "l", 0.0), (1, "r", 0.35)):
        arm(pose, side, (0.95, 0.35 * wave(t, 1, shift), 0.35), (0.70, 0.4 * wave(t, 1, shift + 0.2), 0.75))
        pose.turn(f"upper_leg_{tag}", x=14 + 24 * wave(t, 1, shift * 1.43), y=-side * 8)
        pose.turn(f"lower_leg_{tag}", x=-36 + 16 * wave(t, 1, shift * 1.43 + 0.25))


# Name, function, frames, and whether it repeats.
ANIMATIONS = (
    ("idle", idle, 90, True),
    ("walk", walk, 18, True),
    ("crouch", crouch, 90, True),
    ("crouch_walk", crouch_walk, 26, True),
    ("fall", fall, 20, True),
    ("grab", grab, 11, False),
    ("miss", miss, 24, False),
    ("carry", carry, 60, True),
    ("carry_walk", carry_walk, 18, True),
    ("place", place, 36, False),
    ("smell", smell, 60, True),
)

if __name__ == "__main__":
    run(build, (("sk_chef", 1.0),), True, bones(), ANIMATIONS)
