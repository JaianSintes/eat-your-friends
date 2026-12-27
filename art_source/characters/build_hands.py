"""Build the hands that each player sees of itself and export them for the game (B4-D12).

    blender --background --factory-startup --python art_source/characters/build_hands.py

One pair with gloves for the four ingredients and another one for the chef. The origin is the
camera. How the meshes are made and exported is in `ingredient.py`.
"""

import math
import sys
from pathlib import Path

from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_chef  # noqa: E402
import ingredient  # noqa: E402
from ingredient import GLOVE, LIMB, Character, ball, ease, limb_weights, mirror, run, smooth, tube, wave  # noqa: E402

# Where the wrist of the right hand is built. The fingers point forwards and the palm, down.
WRIST = Vector((0.20, 0.36, -0.20))
KNUCKLES, BEND, TIPS = 0.098, 0.142, 0.186
FOREARM = 0.40
# Where the elbow is: under the view, so that the arm always comes from there.
ELBOW = Vector((0.34, 0.02, -0.52))
# The meshes are made along +Z. This lays them forwards, with their +Y down.
LAID = Matrix.Rotation(-math.pi / 2, 3, "X")


def bones() -> list:
    found = [("root", None, Vector(), Vector((0, 0, 0.1)))]
    for side, tag in ((-1, "l"), (1, "r")):
        wrist = mirror(WRIST, side)
        ahead = Vector((0, 1, 0))
        thumb = wrist + Vector((-0.040 * side, 0.035, -0.008))
        found += [
            (f"hand_{tag}", "root", wrist, wrist + ahead * KNUCKLES),
            (f"arm_{tag}", f"hand_{tag}", wrist, wrist - ahead * 0.2),
            (f"finger_{tag}", f"hand_{tag}", wrist + ahead * KNUCKLES, wrist + ahead * BEND),
            (f"tip_{tag}", f"finger_{tag}", wrist + ahead * BEND, wrist + ahead * TIPS),
            (f"thumb_{tag}", f"hand_{tag}", thumb, thumb + Vector((-0.035 * side, 0.055, 0))),
        ]
    return found


def capsule(line, radius: float, segments=12):
    """Along the points, with round ends."""
    line = [Vector(p) for p in line]
    first, last = (line[0] - line[1]).normalized(), (line[-1] - line[-2]).normalized()
    steps = ((1.0, 0.02), (0.92, 0.39), (0.71, 0.71), (0.38, 0.92))
    points = [line[0] + first * radius * out for out, _in in steps] + line
    points += [line[-1] + last * radius * out for out, _in in reversed(steps)]
    radii = [radius * width for _out, width in steps]
    return tube(points, radii + [radius] * len(line) + radii[::-1], segments)


def add_hand(who: Character, side: int, tag: str, skin: str, sleeve: str, is_glove: bool) -> None:
    wrist = mirror(WRIST, side)
    fat = 1.0 if is_glove else 1.28

    def add(made, color, weights, outline=1.0) -> None:
        vertices, faces = made
        who.add([wrist + LAID @ v for v in vertices], faces, color, weights, outline)

    hand = f"hand_{tag}"
    add(ball((0, 0, 0.056), (0.052 * fat, 0.035 * fat, 0.062), None, 20, 12), skin, hand)
    line = [wrist, wrist + Vector((0, KNUCKLES, 0)), wrist + Vector((0, BEND, 0)), wrist + Vector((0, TIPS, 0))]
    names = [hand, f"finger_{tag}", f"tip_{tag}"]
    for index, reach in ((-1, -0.006), (0, 0.004), (1, -0.010)):
        x = index * 0.034 * fat
        points = [(x * 0.8, 0.002, 0.070), (x, 0, 0.098), (x * 1.04, 0, 0.120), (x * 1.06, 0, 0.142),
                  (x * 1.06, 0, 0.158 + reach)]
        # Across the fingers all bend at once.
        weight = limb_weights(line, names, 0.018)
        add(capsule(points, 0.0205 * fat), skin, lambda v, w=weight: w(Vector((wrist.x, v.y, wrist.z))))
    thumb = [(-0.026 * side, 0.006, 0.022), (-0.050 * side, 0.010, 0.050), (-0.068 * side, 0.010, 0.084)]
    add(capsule(smooth(thumb, 3), 0.0205 * fat), skin, f"thumb_{tag}")

    arm = f"arm_{tag}"
    if is_glove:
        add(ball((0, 0, -0.004), (0.045, 0.040, 0.017), None, 18, 8), skin, hand)
        # The three seams of the gloves of the old cartoons.
        for x in (-0.020, 0.0, 0.020):
            seam = [(x * 0.85, -0.0335, 0.040), (x, -0.0350, 0.058), (x * 1.1, -0.0310, 0.078)]
            add(capsule(smooth(seam, 3), 0.0032, 6), sleeve, hand, 0.0)
        add(tube([(0, 0, 0.01), (0, 0, -0.06), (0, 0, -FOREARM)], [0.030, 0.031, 0.034], 14), sleeve, arm)
    else:
        ways = [(0, 0, k) for k in (0.03, 0.0, -0.05, -0.11, -0.18, -0.26, -FOREARM)]
        add(tube(ways, [0.040, 0.044, 0.049, 0.059, 0.068, 0.072, 0.072], 16), skin, arm)


def build(is_glove: bool) -> Character:
    who = Character()
    for side, tag in ((-1, "l"), (1, "r")):
        if is_glove:
            add_hand(who, side, tag, GLOVE, LIMB, True)
        else:
            add_hand(who, side, tag, build_chef.SKIN, build_chef.CLOTH, False)
    return who


def hold(pose, side: int, place, tilt=(0.0, 0.0, 0.0), curl=0.25, thumb=0.0) -> None:
    """Puts a hand: its wrist, how much it looks up, in and turns its palm in, in degrees, and from
    0 to 1 how closed it is. All of it is said of the right one."""
    tag = "r" if side > 0 else "l"
    place = Vector(place)
    up, inwards, roll = tilt
    pose.move(f"hand_{tag}", *mirror(place - WRIST, side))
    pose.turn(f"hand_{tag}", x=up, y=roll * side, z=inwards * side)
    pose.turn(f"finger_{tag}", x=-78 * curl)
    pose.turn(f"tip_{tag}", x=-95 * curl)
    pose.turn(f"thumb_{tag}", y=-side * 35 * curl, z=-side * (30 * curl + thumb))
    # The arm goes to the elbow, wherever the hand looks.
    hand = pose.rig.pose.bones[f"hand_{tag}"]
    rest = pose.rig.data.bones[f"hand_{tag}"].matrix_local.to_quaternion()
    whole = rest @ hand.rotation_quaternion @ rest.inverted()
    way = (mirror(ELBOW, side) - mirror(place, side)).normalized()
    turn = whole.inverted() @ Vector((0, -1, 0)).rotation_difference(way)
    rest = pose.rig.data.bones[f"arm_{tag}"].matrix_local.to_quaternion()
    pose.rig.pose.bones[f"arm_{tag}"].rotation_quaternion = rest.inverted() @ turn @ rest


def both(pose, place, tilt=(0.0, 0.0, 0.0), curl=0.25, thumb=0.0) -> None:
    for side in (-1, 1):
        hold(pose, side, place, tilt, curl, thumb)


def mix(a, b, t: float):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def go(pose, keys, t: float) -> None:
    """From one posture of both hands to the next one. Each key is a time, a place, a tilt and
    how closed they are."""
    for before, after in zip(keys, keys[1:]):
        if t <= after[0]:
            share = ease((t - before[0]) / (after[0] - before[0]))
            both(pose, mix(before[1], after[1], share), mix(before[2], after[2], share),
                 before[3] + (after[3] - before[3]) * share)
            return
    both(pose, *keys[-1][1:])


REST = (0.235, 0.37, -0.235)
TILT = (22.0, 14.0, 24.0)


def idle(pose, t: float) -> None:
    for side in (-1, 1):
        sway = wave(t, 2, 0.06 * side)
        hold(pose, side, (REST[0], REST[1], REST[2] + 0.006 * sway), (22 + 2 * sway, 14, 24), 0.28 + 0.04 * sway)


def swing(pose, t: float, far: float, high: float, curl: float) -> None:
    for side in (-1, 1):
        step = wave(t, 1, 0.25 + 0.25 * side)
        place = (REST[0] - 0.02 * abs(step), REST[1] + far * step, REST[2] + high * max(step, -0.4))
        hold(pose, side, place, (24 + 16 * step, 16, 48), curl)


def walk(pose, t: float) -> None:
    swing(pose, t, 0.055, 0.035, 0.45)


def sprint(pose, t: float) -> None:
    swing(pose, t, 0.12, 0.10, 0.85)


def jump(pose, t: float) -> None:
    go(pose, ((0.0, REST, TILT, 0.3), (0.5, (0.27, 0.40, -0.10), (35, -10, 10), 0.0),
              (1.0, (0.28, 0.40, -0.13), (28, -12, 6), 0.05)), t)


def fall(pose, t: float) -> None:
    for side in (-1, 1):
        flap = wave(t, 2, 0.12 * side)
        hold(pose, side, (0.30, 0.42, -0.10 + 0.045 * flap), (16 + 22 * flap, -16, 0), 0.02)


def land(pose, t: float) -> None:
    go(pose, ((0.0, (0.27, 0.42, -0.18), (0, -4, 0), 0.0), (0.4, (0.25, 0.42, -0.27), (18, 0, 0), 0.0),
              (1.0, REST, TILT, 0.28)), t)


def use(pose, t: float) -> None:
    for side in (-1, 1):
        turn = wave(t, 2, 0.25 * side)
        place = (0.105 + 0.02 * turn, 0.43 + 0.025 * wave(t, 2, 0.25 + 0.25 * side), -0.145 + 0.02 * turn)
        hold(pose, side, place, (14 + 10 * turn, 22, 30 + 18 * turn), 0.45 + 0.2 * turn)


def grabbed(pose, t: float) -> None:
    shake = 0.012 * wave(t, 8) * (1 - t)
    go(pose, ((0.0, REST, TILT, 0.3), (0.25, (0.23 + shake, 0.38, -0.02), (62, -6, 0), 0.0),
              (0.8, (0.24 + shake, 0.38, -0.03), (58, -8, 0), 0.0), (1.0, (0.24, 0.40, -0.08), (45, -8, 0), 0.05)), t)


def carried(pose, t: float) -> None:
    for side in (-1, 1):
        beat = wave(t, 2, 0.25 * side)
        hold(pose, side, (0.25, 0.41, -0.09 + 0.06 * beat), (38 + 26 * beat, -6, 10), 0.1)


def marinate(pose, t: float) -> None:
    for side in (-1, 1):
        beat = wave(t, 1, 0.1 * side)
        hold(pose, side, (0.21, 0.40, -0.19 + 0.005 * beat), (6 + 3 * beat, 8, 0), 0.62 + 0.05 * beat)


def rescued(pose, t: float) -> None:
    cheer = 0.03 * abs(wave(t, 1.5))
    go(pose, ((0.0, REST, TILT, 0.3), (0.3, (0.24, 0.40, -0.02 + cheer), (60, 0, 0), 0.9),
              (0.75, (0.24, 0.40, -0.02 + cheer), (60, 0, 0), 0.9), (1.0, REST, TILT, 0.28)), t)


def plant(pose, t: float) -> None:
    pat = 0.03 * abs(wave(t, 1.5))
    go(pose, ((0.0, REST, TILT, 0.3), (0.35, (0.12, 0.44, -0.24 + pat), (-22, 12, 0), 0.1),
              (0.75, (0.12, 0.44, -0.24 + pat), (-22, 12, 0), 0.1), (1.0, REST, TILT, 0.28)), t)


def roll(pose, t: float) -> None:
    both(pose, (0.17, 0.34, -0.17 + 0.008 * wave(t, 2)), (42, 26, 40), 0.95)


def look_far(pose, t: float) -> None:
    hold(pose, -1, REST, TILT, 0.3)
    share = ease(min(t / 0.2, 1.0)) * ease(min((1 - t) / 0.2, 1.0))
    visor = (0.245, 0.33, 0.105 + 0.004 * wave(t, 2))
    hold(pose, 1, mix(REST, visor, share), mix(TILT, (4, 66, 0), share), 0.3 - 0.25 * share)


def dash(pose, t: float) -> None:
    shake = 0.005 * wave(t, 2)
    both(pose, (0.16, 0.46, -0.13 + shake), (12, 10, 20), 1.0)


def carry_item(pose, t: float) -> None:
    """The right hand holds the fuse, and the left one goes free."""
    sway = wave(t)
    hold(pose, -1, (REST[0], REST[1], REST[2] + 0.005 * sway), TILT, 0.3)
    hold(pose, 1, (0.345, 0.455, -0.235), (4, 22, 78), 0.62, 14)


GLOVES = (
    ("idle", idle, 90, True),
    ("walk", walk, 24, True),
    ("sprint", sprint, 16, True),
    ("jump", jump, 12, False),
    ("fall", fall, 20, True),
    ("land", land, 8, False),
    ("use", use, 40, True),
    ("grabbed", grabbed, 14, False),
    ("carried", carried, 24, True),
    ("marinate", marinate, 60, True),
    ("rescued", rescued, 30, False),
    ("plant", plant, 14, False),
    ("roll", roll, 20, True),
    ("look_far", look_far, 48, False),
    ("dash", dash, 10, True),
    ("hold", carry_item, 60, True),
)

# The chef sees more to its sides, and its hands are bigger.
LOW = (0.30, 0.36, -0.27)
AROUND = (0.225, 0.43, -0.325)
HUG = (12.0, 16.0, 74.0)


def chef_idle(pose, t: float) -> None:
    for side in (-1, 1):
        sway = wave(t, 1, 0.06 * side)
        hold(pose, side, (LOW[0], LOW[1], LOW[2] + 0.007 * sway), (28, 18, 34), 0.4 + 0.12 * wave(t, 2))


def chef_walk(pose, t: float) -> None:
    for side in (-1, 1):
        step = wave(t, 1, 0.25 + 0.25 * side)
        place = (LOW[0] - 0.02 * abs(step), LOW[1] + 0.06 * step, LOW[2] + 0.05 * max(step, -0.4))
        hold(pose, side, place, (28 + 14 * step, 18, 50), 0.6)


def chef_fall(pose, t: float) -> None:
    for side in (-1, 1):
        flap = wave(t, 2, 0.12 * side)
        hold(pose, side, (0.38, 0.40, -0.12 + 0.05 * flap), (20 + 20 * flap, -14, 0), 0.05)


def grab(pose, t: float) -> None:
    go(pose, ((0.0, LOW, (28, 18, 34), 0.4), (0.35, (0.36, 0.40, -0.10), (18, 4, 60), 0.0),
              (0.7, (0.20, 0.44, -0.22), (6, 34, 66), 0.35), (1.0, AROUND, HUG, 0.4)), t)


def miss(pose, t: float) -> None:
    """They close on nothing, and it looks at them."""
    go(pose, ((0.0, LOW, (28, 18, 34), 0.4), (0.12, (0.38, 0.40, -0.10), (18, 4, 60), 0.0),
              (0.28, (0.10, 0.44, -0.17), (6, 40, 70), 0.75), (0.45, (0.10, 0.42, -0.17), (10, 40, 70), 0.8),
              (0.62, (0.21, 0.36, -0.19), (34, 20, 165), 0.1), (0.85, (0.21, 0.36, -0.19), (34, 20, 165), 0.25),
              (1.0, LOW, (28, 18, 34), 0.4)), t)


def carry(pose, t: float) -> None:
    beat = 0.006 * wave(t, 2)
    both(pose, (AROUND[0], AROUND[1], AROUND[2] + beat), HUG, 0.4 + 0.05 * wave(t, 2))


def carry_walk(pose, t: float) -> None:
    for side in (-1, 1):
        step = wave(t, 1, 0.25 * side)
        place = (AROUND[0], AROUND[1] + 0.012 * step, AROUND[2] + 0.012 * abs(wave(t)))
        hold(pose, side, place, HUG, 0.42)


def place(pose, t: float) -> None:
    go(pose, ((0.0, AROUND, HUG, 0.4), (0.35, (0.21, 0.50, -0.20), (0, 26, 50), 0.35),
              (0.55, (0.30, 0.48, -0.20), (6, 6, 40), 0.0), (0.72, (0.09, 0.42, -0.19), (30, 34, 80), 0.05),
              (0.80, (0.13, 0.42, -0.19), (30, 34, 80), 0.05), (0.88, (0.09, 0.42, -0.19), (30, 34, 80), 0.05),
              (1.0, LOW, (28, 18, 34), 0.4)), t)


def smell(pose, t: float) -> None:
    """They bring the air to its nose."""
    for side in (-1, 1):
        beat = wave(t, 2, 0.25 * side)
        hold(pose, side, (0.20, 0.36, -0.19 + 0.035 * beat), (44 + 18 * beat, 34, 150), 0.12 + 0.12 * beat)


FISTS = (
    ("idle", chef_idle, 90, True),
    ("walk", chef_walk, 30, True),
    ("fall", chef_fall, 20, True),
    ("grab", grab, 11, False),
    ("miss", miss, 24, False),
    ("carry", carry, 60, True),
    ("carry_walk", carry_walk, 30, True),
    ("place", place, 36, False),
    ("smell", smell, 40, True),
)

if __name__ == "__main__":
    run(build, (("sk_hands_gloves", 1.0, True),), True, bones(), GLOVES)
    run(build, (("sk_hands_chef", 1.45, False),), True, bones(), FISTS)
