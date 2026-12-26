"""Build the mushroom, raw or cooked, and export it for the game.

    blender --background --factory-startup --python art_source/characters/build_mushroom.py

Its body and its face are made here, and all the rest in `ingredient.py`, that the four
ingredients share.
"""

import math
import sys
from pathlib import Path

from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).resolve().parent))
from ingredient import (  # noqa: E402
    EYE, Character, add_limbs, ball, lathe, oval, patch, run, smile, smooth,
)

RAW = {
    "cap": "D9342B",
    "patch": "FFF4DF",
    "gills": "E8BF88",
    "gills_light": "FBE6C4",
    "stem": "FBE9CB",
    "cheek": "F6A98F",
}
COOKED = {
    "cap": "D98A22",
    "patch": "8A4A17",
    "gills": "A86420",
    "gills_light": "C98638",
    "lid": "D9984A",
    "stem": "EFBE72",
    "cheek": "D98645",
}
WHITE, BLACK, MOUTH, TONGUE = "FFFFFF", "17120F", "5A1717", "E8705F"

# How much outline the eyes have, over the one of the body.
THIN = 0.3

# Outline of the stem and of the cap, as (radius, height).
STEM = [(0.0, 0.150), (0.10, 0.153), (0.172, 0.190), (0.205, 0.265), (0.200, 0.36),
        (0.180, 0.46), (0.166, 0.56), (0.160, 0.67)]
CAP_TOP = [(0.0, 1.000), (0.09, 0.994), (0.19, 0.962), (0.285, 0.893), (0.348, 0.800),
           (0.376, 0.710), (0.366, 0.645), (0.330, 0.617)]
CAP_UNDER = [(0.330, 0.617), (0.290, 0.622), (0.220, 0.640), (0.130, 0.650)]


def add_face(who: Character, surface, colors, is_cooked: bool) -> None:
    for side, tag in ((-1, "l"), (1, "r")):
        eye = f"eye_{tag}"
        center = Vector((0.066 * side, 0.158, 0.482))
        turn = Quaternion((0, 0, 1), -0.24 * side)
        size = (0.055, 0.040, 0.076)
        white = ball(center, size, turn)
        who.add(*white, WHITE, eye, THIN)
        # Both look ahead, a bit towards each other: following the turn of each eye, they part.
        ahead = Vector((0, 1, 0))
        look = center + Vector((-0.007 * side, 0, -0.006 if not is_cooked else -0.014))
        pupil = patch(BVHTree.FromPolygons(*white), look, ahead, oval(0.027, 0.040), 0.004)
        who.add(*pupil, BLACK, eye, 0.0)
        light = look + Vector((0.010, 0, 0.016))
        shine = patch(BVHTree.FromPolygons(*white), light, ahead, oval(0.0095, 0.012), 0.008)
        who.add(*shine, WHITE, eye, 0.0)
        if is_cooked:
            # Tired: the lid covers the upper part of the eye.
            lid, faces = ball(center, (0.060, 0.0475, 0.082), turn)
            tilt = 0.25 * side
            limit = [center.z + 0.012 - tilt * (v.x - center.x) for v in lid]
            lid = [Vector((v.x, v.y, max(v.z, h))) for v, h in zip(lid, limit)]
            who.add(lid, faces, colors["lid"], eye, THIN)
        brow_tilt = 0.16 * side if not is_cooked else 0.45 * side
        height = 0.590 if not is_cooked else 0.583
        brow = Quaternion((0, 0, 1), -0.35 * side) @ Quaternion((0, 1, 0), brow_tilt)
        who.add(*ball((0.072 * side, 0.166, height), (0.037, 0.013, 0.0105), brow, 14, 8), BLACK, "body", 0.0)
        out = Vector((math.sin(0.80) * side, math.cos(0.80), 0))
        cheek = patch(surface, Vector((0, 0, 0.375)), out, oval(0.030, 0.021), 0.004)
        who.add(*cheek, colors["cheek"], "body", 0.0)
    front, middle = Vector((0, 1, 0)), Vector((0, 0, 0.352))
    if is_cooked:
        who.add(*patch(surface, middle, front, oval(0.022, 0.026), 0.003), MOUTH, "body", 0.0)
        return
    who.add(*patch(surface, middle, front, smile(0.064, 0.056), 0.003), MOUTH, "body", 0.0)
    who.add(*patch(surface, middle + Vector((0, 0, -0.027)), front, oval(0.031, 0.018), 0.007), TONGUE, "body", 0.0)


def build(colors, is_cooked: bool) -> Character:
    who = Character()
    stem, stem_faces = lathe(smooth(STEM), 48)
    who.add(stem, stem_faces, colors["stem"], "body")
    surface = BVHTree.FromPolygons(stem, stem_faces)

    def wobble(v, angle):
        # Not perfectly round.
        k = 1 + 0.030 * math.cos(2 * angle + 0.9) + 0.016 * math.cos(3 * angle)
        return Vector((v.x * k, v.y * k, v.z + 0.010 * math.cos(3 * angle + 0.5) * (v.xy.length / 0.37) ** 2))

    outside = smooth(CAP_TOP)
    whole, whole_faces = lathe(outside + smooth(CAP_UNDER)[1:], 64, wobble)
    cap = BVHTree.FromPolygons(whole, whole_faces)

    def cap_color(face):
        if face < (len(outside) - 1) * 64:
            return colors["cap"]
        return colors["gills"] if face % 4 < 2 else colors["gills_light"]

    pieces = [(whole, whole_faces, cap_color)]
    heart = Vector((0, 0, 0.72))
    if is_cooked:
        # The marks of the pan.
        for x, length in ((-0.20, 0.075), (0.0, 0.105), (0.20, 0.075)):
            out = Vector((x * 1.9, 0.90, 0.52)).normalized()
            pieces.append((*patch(cap, heart, out, oval(0.021, length, 3.0), 0.005), colors["patch"]))
        for angle, lift, size in ((2.3, 0.5, 0.055), (3.9, 0.7, 0.07), (3.1, 0.15, 0.04)):
            out = Vector((math.sin(angle), math.cos(angle), lift))
            pieces.append((*patch(cap, heart, out, oval(size, size * 0.8), 0.004), colors["patch"]))
    else:
        for angle, lift, size in (
            (0.12, 1.05, 0.082), (0.95, 0.42, 0.058), (-0.80, 0.38, 0.066), (0.10, 0.17, 0.040),
            (1.85, 0.85, 0.064), (2.45, 0.22, 0.060), (-1.75, 0.95, 0.060), (-2.15, 0.25, 0.052),
            (3.15, 0.80, 0.075), (1.62, 0.12, 0.034),
        ):
            out = Vector((math.sin(angle), math.cos(angle), lift))
            pieces.append((*patch(cap, heart, out, oval(size, size * 0.92), 0.011), colors["patch"]))
    # A hat a bit to one side.
    tilt = Matrix.Translation((0, 0, 0.62)) @ Matrix.Rotation(math.radians(5), 4, "Y")
    tilt = tilt @ Matrix.Rotation(math.radians(4), 4, "X") @ Matrix.Translation((0, 0, -0.62))
    for vertices, faces, color in pieces:
        # The patches are drawn inside the outline of the cap.
        outline = 1.0 if vertices is whole else 0.0
        who.add([tilt @ v for v in vertices], faces, color, "cap", outline)
    add_face(who, surface, colors, is_cooked)
    # The outline of the arms starts out of the body.
    add_limbs(who, lambda v: max(0.0, min(1.0, (abs(v.x) - 0.185) / 0.04)))
    return who


run(build, (("sk_mushroom_raw", 1.0, RAW, False), ("sk_mushroom_cooked", 0.85, COOKED, True)), turns_faces=True)
