"""Build the carrot, raw or cooked, and export it for the game.

    blender --background --factory-startup --python art_source/characters/build_carrot.py

Everything is made here: the meshes, the skeleton, the weights and the animations. The limbs, the
eyes, the skeleton and the animations are the ones of `build_mushroom.py`, which runs when it is
imported: what is between the marks SHARED is a copy of it. Metres, looking to +Y in Blender,
which is the forward of the game (-Z) after the export.
"""

import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
OUTPUT = HERE.parents[1] / "assets" / "art" / "characters"
FPS = 30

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
LIMB, GLOVE, SHOE = "2B3A55", "FFFAF0", "7A4326"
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

# SHARED: a copy of build_mushroom.py, with few changes.

SHOULDER, ELBOW, WRIST = Vector((0.185, 0, 0.415)), Vector((0.275, 0, 0.345)), Vector((0.335, 0.01, 0.255))
HIP, KNEE, ANKLE = Vector((0.088, 0, 0.215)), Vector((0.095, 0.012, 0.135)), Vector((0.10, 0, 0.055))
EYE = Vector((0.066, 0.158, 0.482))


def linear(code: str) -> tuple[float, float, float, float]:
    values = [int(code[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return (*(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in values), 1.0)


def smooth(points: list, steps: int = 4) -> list:
    """Catmull-Rom through every point."""
    points = [Vector(p) for p in points]
    ends = [points[0] * 2 - points[1], *points, points[-1] * 2 - points[-2]]
    line = []
    for i in range(1, len(ends) - 2):
        a, b, c, d = ends[i - 1:i + 3]
        for k in range(steps):
            t = k / steps
            line.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t
                               + (3 * b - a - 3 * c + d) * t ** 3))
    return [*line, points[-1]]


class Character:
    """Gathers the parts in one mesh: positions, faces with their colour, and weights."""

    def __init__(self) -> None:
        self.vertices: list[Vector] = []
        self.faces: list[tuple[int, ...]] = []
        self.colors: list[str] = []
        self.weights: list[dict[str, float]] = []
        self.outlines: list[float] = []

    def add(self, vertices, faces, color, weight, outline=1.0, outwards=None) -> None:
        """`color` is a value or a function of a face index; weight and outline, of a position.

        The faces have to look out: of the part itself or, if it is open, to `outwards`.
        """
        start = len(self.vertices)
        vertices = [Vector(v) for v in vertices]
        turned_in = looks_in(vertices, faces, outwards)
        self.vertices += vertices
        for index, face in enumerate(faces):
            corners = tuple(start + i for i in face)
            self.faces.append(corners[::-1] if turned_in else corners)
            self.colors.append(color(index) if callable(color) else color)
        for vertex in vertices:
            self.weights.append(weight(vertex) if callable(weight) else {weight: 1.0})
            self.outlines.append(outline(vertex) if callable(outline) else outline)


def looks_in(vertices, faces, outwards) -> bool:
    middle = sum(vertices, Vector()) / len(vertices)
    total = 0.0
    for face in faces:
        for b, c in zip(face[1:], face[2:]):
            corner = vertices[face[0]]
            normal = (vertices[b] - corner).cross(vertices[c] - corner)
            total += normal.dot(outwards if outwards else corner - middle)
    return total < 0


def lathe(profile, segments: int, change=lambda v, angle: v):
    vertices, faces = [], []
    rings = []
    for radius, height in profile:
        if radius < 1e-5:
            rings.append([len(vertices)])
            vertices.append(change(Vector((0, 0, height)), 0.0))
            continue
        ring = []
        for s in range(segments):
            angle = math.tau * s / segments
            ring.append(len(vertices))
            point = Vector((math.sin(angle) * radius, math.cos(angle) * radius, height))
            vertices.append(change(point, angle))
        rings.append(ring)
    for lower, upper in zip(rings, rings[1:]):
        for s in range(segments):
            n = (s + 1) % segments
            corners = [lower[s % len(lower)], lower[n % len(lower)], upper[n % len(upper)], upper[s % len(upper)]]
            corners = list(dict.fromkeys(corners))
            faces.append(tuple(corners))
    return vertices, faces


def ball(center, size, rotation=None, segments=18, rings=10):
    profile = [(math.sin(math.pi * i / rings), -math.cos(math.pi * i / rings)) for i in range(rings + 1)]
    profile[0], profile[-1] = (0.0, -1.0), (0.0, 1.0)
    vertices, faces = lathe(profile, segments)
    turn = (rotation or Quaternion()).to_matrix()
    scale = Matrix.Diagonal(Vector(size))
    return [Vector(center) + turn @ (scale @ v) for v in vertices], faces


def tube(line, radius, segments=12):
    """Along the points, with one radius or one for each point."""
    line = [Vector(p) for p in line]
    radii = radius if isinstance(radius, list) else [radius] * len(line)
    vertices, faces = [], []
    side = Vector((0, 1, 0))
    for i, point in enumerate(line):
        way = (line[min(i + 1, len(line) - 1)] - line[max(i - 1, 0)]).normalized()
        u = way.cross(side).normalized()
        v = way.cross(u)
        for s in range(segments):
            angle = math.tau * s / segments
            vertices.append(point + (u * math.cos(angle) + v * math.sin(angle)) * radii[i])
    for i in range(len(line) - 1):
        for s in range(segments):
            n = (s + 1) % segments
            a, b = i * segments, (i + 1) * segments
            faces.append((a + s, a + n, b + n, b + s))
    return vertices, faces


def patch(surface, center, outwards, shape, height, rings=5, segments=28):
    """A thin piece stuck to a surface. `shape` gives the edge, as (right, up), of an angle."""
    outwards = Vector(outwards).normalized()
    right = outwards.cross(Vector((0, 0, 1))).normalized() * -1
    up = right.cross(outwards) * -1
    if up.z < 0:
        up = -up
    spots = [(0.0, 0.0, 0.0)]
    for r in range(1, rings + 1):
        for s in range(segments):
            x, y = shape(math.tau * s / segments)
            spots.append((x * r / rings, y * r / rings, r / rings))
    vertices = []
    for x, y, edge in spots:
        origin = Vector(center) + right * x + up * y + outwards * 0.5
        place, normal, _face, _distance = surface.ray_cast(origin, -outwards)
        if place is None:
            raise ValueError("the patch is out of the surface")
        if normal.dot(outwards) < 0:
            normal = -normal
        vertices.append(place + normal * (height * (1 - edge ** 4) - (0.004 if edge == 1.0 else 0.0)))
    faces = [(0, 1 + (s + 1) % segments, 1 + s) for s in range(segments)]
    for r in range(rings - 1):
        a, b = 1 + r * segments, 1 + (r + 1) * segments
        faces += [(a + s, a + (s + 1) % segments, b + (s + 1) % segments, b + s) for s in range(segments)]
    return vertices, faces


def oval(width, height, power=2.0):
    def edge(angle):
        c, s = math.cos(angle), math.sin(angle)
        k = (abs(c) ** power + abs(s) ** power) ** (-1 / power)
        return c * k * width, s * k * height
    return edge


def smile(width, height):
    """Flat above and round below, with the corners up."""
    def edge(angle):
        c, s = math.cos(angle), math.sin(angle)
        lift = 0.35 * height * c * c
        return c * width, (s * height if s < 0 else s * height * 0.18) + lift
    return edge


def limb_weights(points, names):
    """Each joint bends a bit before and after its place."""
    lengths = [(b - a).length for a, b in zip(points, points[1:])]

    def weight(vertex):
        best = (1e9, 0, 0.0)
        for i, (a, b) in enumerate(zip(points, points[1:])):
            t = max(0.0, min(1.0, (vertex - a).dot(b - a) / (b - a).length_squared))
            distance = (vertex - (a + (b - a) * t)).length
            if distance < best[0] - 1e-6:
                best = (distance, i, t)
        _distance, i, t = best
        along, soft = t * lengths[i], 0.03
        if i > 0 and along < soft:
            share = 0.5 + 0.5 * along / soft
            return {names[i]: share, names[i - 1]: 1 - share}
        if i < len(names) - 1 and lengths[i] - along < soft:
            share = 0.5 + 0.5 * (lengths[i] - along) / soft
            return {names[i]: share, names[i + 1]: 1 - share}
        return {names[i]: 1.0}
    return weight


def mirror(point, side):
    return Vector((point[0] * side, point[1], point[2]))


def add_limbs(who: Character, surface) -> None:
    """The same for the four ingredients."""
    for side, tag in ((-1, "l"), (1, "r")):
        arm = [mirror(p, side) for p in (SHOULDER, ELBOW, WRIST)]
        inside = arm[0] + Vector((-0.05 * side, 0, 0.01))
        names = [f"upper_arm_{tag}", f"lower_arm_{tag}"]
        who.add(*tube(smooth([inside, *arm], 6), 0.027), LIMB, limb_weights(arm, names),
                out_of(surface))
        hand = f"hand_{tag}"
        way = (arm[2] - arm[1]).normalized()
        turn = Vector((0, 0, -1)).rotation_difference(way)
        palm = arm[2] + way * 0.042
        who.add(*ball(arm[2] + way * 0.006, (0.041, 0.041, 0.016), turn), GLOVE, hand)
        who.add(*ball(palm, (0.036, 0.048, 0.05), turn), GLOVE, hand)
        for spread in (-0.028, 0.0, 0.028):
            tip = palm + turn @ Vector((0, spread * 1.25, -0.05))
            who.add(*ball(tip, (0.019, 0.019, 0.034), turn, 12, 8), GLOVE, hand)
        thumb = palm + turn @ Vector((-0.012 * side, 0.05, -0.008))
        lean = turn @ Quaternion((1, 0, 0), math.radians(55))
        who.add(*ball(thumb, (0.018, 0.018, 0.032), lean, 12, 8), GLOVE, hand)

        leg = [mirror(p, side) for p in (HIP, KNEE, ANKLE)]
        names = [f"upper_leg_{tag}", f"lower_leg_{tag}"]
        who.add(*tube(smooth(leg, 7), 0.033), LIMB, limb_weights(leg, names))
        foot = f"foot_{tag}"
        shoe, faces = ball(leg[2] + Vector((0.004 * side, 0.03, -0.008)), (0.052, 0.088, 0.047))
        # A flat sole.
        shoe = [Vector((v.x, v.y, max(v.z, 0.012))) for v in shoe]
        who.add(shoe, faces, SHOE, foot)
        sole, faces = ball(leg[2] + Vector((0.004 * side, 0.032, -0.043)), (0.056, 0.093, 0.014))
        who.add([Vector((v.x, v.y, max(v.z, 0.0))) for v in sole], faces, GLOVE, foot)


def bones() -> list:
    """Name, parent, start and end."""
    up = Vector((0, 0, 0.1))
    found = [
        ("root", None, Vector(), up),
        ("body", "root", Vector((0, 0, 0.2)), Vector((0, 0, 0.6))),
        ("cap", "body", Vector((0, 0, 0.62)), Vector((0, 0, 0.95))),
    ]
    for side, tag in ((-1, "l"), (1, "r")):
        eye = mirror(EYE, side)
        arm = [mirror(p, side) for p in (SHOULDER, ELBOW, WRIST)]
        leg = [mirror(p, side) for p in (HIP, KNEE, ANKLE)]
        found += [
            (f"eye_{tag}", "body", eye, eye + Vector((0, 0, 0.06))),
            (f"upper_arm_{tag}", "body", arm[0], arm[1]),
            (f"lower_arm_{tag}", f"upper_arm_{tag}", arm[1], arm[2]),
            (f"hand_{tag}", f"lower_arm_{tag}", arm[2], arm[2] + (arm[2] - arm[1]).normalized() * 0.08),
            (f"upper_leg_{tag}", "root", leg[0], leg[1]),
            (f"lower_leg_{tag}", f"upper_leg_{tag}", leg[1], leg[2]),
            (f"foot_{tag}", f"lower_leg_{tag}", leg[2], leg[2] + Vector((0, 0.08, 0))),
        ]
    return found


def finish(who: Character, name: str, size: float):
    """The mesh with its skeleton."""
    data = bpy.data.armatures.new("Skeleton")
    rig = bpy.data.objects.new("Rig", data)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for bone, parent, start, end in bones():
        made = data.edit_bones.new(bone)
        made.head, made.tail = start * size, end * size
        made.parent = data.edit_bones[parent] if parent else None
    bpy.ops.object.mode_set(mode="OBJECT")

    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([v * size for v in who.vertices], [], who.faces)
    colors = mesh.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    for polygon, color in zip(mesh.polygons, who.colors):
        polygon.use_smooth = True
        for corner in polygon.loop_indices:
            red, green, blue, _alpha = linear(color)
            outline = who.outlines[mesh.loops[corner].vertex_index]
            colors.data[corner].color = (red, green, blue, outline)
    mesh.color_attributes.active_color = colors
    body = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(body)
    material = bpy.data.materials.new("Toon")
    mesh.materials.append(material)
    for bone in data.bones:
        body.vertex_groups.new(name=bone.name)
    for index, weights in enumerate(who.weights):
        for bone, share in weights.items():
            body.vertex_groups[bone].add([index], share, "REPLACE")
    body.parent = rig
    body.modifiers.new("Armature", "ARMATURE").object = rig
    return rig, body


class Pose:
    """Turns in the axes of the character: +X to its right, +Y forwards, +Z up."""

    def __init__(self, rig, size: float) -> None:
        self.rig, self.size = rig, size

    def turn(self, name, x=0.0, y=0.0, z=0.0) -> None:
        rest = self.rig.data.bones[name].matrix_local.to_3x3()
        wanted = (
            Matrix.Rotation(math.radians(z), 3, "Z")
            @ Matrix.Rotation(math.radians(y), 3, "Y")
            @ Matrix.Rotation(math.radians(x), 3, "X")
        )
        self.rig.pose.bones[name].rotation_quaternion = (rest.inverted() @ wanted @ rest).to_quaternion()

    def move(self, name, x=0.0, y=0.0, z=0.0) -> None:
        rest = self.rig.data.bones[name].matrix_local.to_3x3()
        self.rig.pose.bones[name].location = rest.inverted() @ (Vector((x, y, z)) * self.size)

    def stretch(self, name, height: float) -> None:
        """The bones that use it point up: Y is their length. The volume stays."""
        width = 1 / math.sqrt(height)
        self.rig.pose.bones[name].scale = (width, height, width)


def wave(t: float, turns: float = 1.0, shift: float = 0.0) -> float:
    return math.sin(math.tau * (t * turns + shift))


def idle(pose: Pose, t: float) -> None:
    pose.stretch("body", 1 + 0.018 * wave(t, 2))
    pose.turn("body", y=2.0 * wave(t))
    pose.move("body", x=0.006 * wave(t))
    pose.turn("cap", x=-2.0 * wave(t, 2, -0.12), y=3.0 * wave(t, 1, -0.12))
    for side, tag in ((-1, "l"), (1, "r")):
        pose.turn(f"upper_arm_{tag}", x=4 * wave(t, 2, 0.1), y=side * (6 + 4 * wave(t, 2, -0.1)))
        pose.turn(f"lower_arm_{tag}", x=14 + 5 * wave(t, 2, 0.05))
        # It blinks once.
        closed = max(0.0, 1 - abs(t - 0.62) / 0.045)
        pose.rig.pose.bones[f"eye_{tag}"].scale = (1, 1 - 0.9 * closed, 1)


def stride(pose: Pose, t: float, angle: float, knee: float) -> None:
    for tag, shift in (("l", 0.0), ("r", 0.5)):
        swing = wave(t, 1, shift)
        # The knee bends while the leg comes forward.
        bend = max(0.0, math.cos(math.tau * (t + shift)))
        pose.turn(f"upper_leg_{tag}", x=angle * swing + 10 * bend)
        pose.turn(f"lower_leg_{tag}", x=-8 - knee * bend)
        pose.turn(f"foot_{tag}", x=-angle * 0.35 * swing + 14 * bend)


def walk(pose: Pose, t: float) -> None:
    stride(pose, t, 36, 55)
    bounce = abs(wave(t, 1, 0.25))
    pose.move("body", z=0.024 * bounce, x=0.012 * wave(t, 1, 0.25))
    pose.stretch("body", 0.975 + 0.045 * bounce)
    pose.turn("body", x=-5, y=5 * wave(t, 1, 0.25), z=6 * wave(t))
    pose.turn("cap", x=4 * wave(t, 2, 0.05), y=-6 * wave(t, 1, 0.12))
    for side, tag, shift in ((-1, "l", 0.5), (1, "r", 0.0)):
        pose.turn(f"upper_arm_{tag}", x=38 * wave(t, 1, shift), y=side * 8)
        pose.turn(f"lower_arm_{tag}", x=30 + 14 * wave(t, 1, shift))


def sprint(pose: Pose, t: float) -> None:
    """It runs for its life, waving its arms below the cap."""
    stride(pose, t, 58, 80)
    bounce = abs(wave(t, 1, 0.25))
    pose.move("body", z=0.045 * bounce)
    pose.stretch("body", 0.95 + 0.09 * bounce)
    pose.turn("body", x=-14, y=6 * wave(t, 1, 0.25), z=8 * wave(t))
    pose.turn("cap", x=10 + 9 * wave(t, 2, 0.05), y=-7 * wave(t, 1, 0.12))
    for side, tag, shift in ((-1, "l", 0.0), (1, "r", 0.5)):
        pose.turn(f"upper_arm_{tag}", x=14 * wave(t, 2, shift), y=-side * (52 + 16 * wave(t, 2, shift)))
        pose.turn(f"lower_arm_{tag}", x=18 * wave(t, 2, shift + 0.2), y=-side * (28 + 24 * wave(t, 2, shift + 0.25)))
        pose.turn(f"hand_{tag}", y=-side * 25 * wave(t, 2, shift + 0.4))


ANIMATIONS = (("idle", idle, 90), ("walk", walk, 24), ("sprint", sprint, 16))


def animate(rig, size: float) -> None:
    """A key in every frame. The game knows by its name that an animation repeats."""
    pose = Pose(rig, size)
    rig.animation_data_create()
    for name, change, frames in ANIMATIONS:
        action = bpy.data.actions.new(f"{name}-loop")
        action.use_fake_user = True
        rig.animation_data.action = action
        for bone in rig.pose.bones:
            bone.rotation_mode = "QUATERNION"
            bone.matrix_basis = Matrix.Identity(4)
        for frame in range(frames + 1):
            change(pose, frame / frames)
            for bone in rig.pose.bones:
                for channel in ("location", "rotation_quaternion", "scale"):
                    bone.keyframe_insert(channel, frame=frame)
        slot = rig.animation_data.action_slot
        track = rig.animation_data.nla_tracks.new()
        track.name = f"{name}-loop"
        strip = track.strips.new(track.name, 0, action)
        strip.action_slot = slot
        track.mute = True
    rig.animation_data.action = None
    for bone in rig.pose.bones:
        bone.matrix_basis = Matrix.Identity(4)

# End of SHARED.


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

    for turn, open_by, length in ((0.3, 0.10, 0.27), (1.5, 0.52, 0.22), (2.8, 0.62, 0.21), (4.0, 0.50, 0.23),
                                  (5.3, 0.60, 0.21)):
        out = Vector((math.sin(turn), math.cos(turn), 0))
        way = (Vector((0, 0, 1)) + out * open_by).normalized()
        line = smooth([top + out * 0.018, top + out * 0.03 + way * length * 0.5,
                       top + out * (0.03 + 0.16 * open_by) + way * length], 6)
        who.add(*tube(line, [0.013 - 0.007 * i / (len(line) - 1) for i in range(len(line))], 8),
                colors["stalk"], loose, 0.5)
        across = way.cross(out).normalized()
        for i, size in ((5, 0.80), (8, 1.0), (10, 0.80)):
            for side in (-1, 1):
                leaf = (way + across * side * 1.1).normalized()
                lean = Vector((0, 0, 1)).rotation_difference(leaf)
                who.add(*ball(line[i] + leaf * 0.030 * size, (0.020 * size, 0.020 * size, 0.040 * size), lean, 9, 6),
                        colors["leaf"], loose, 0.6)
        lean = Vector((0, 0, 1)).rotation_difference(way)
        who.add(*ball(line[-1] + way * 0.020, (0.022, 0.022, 0.042), lean, 9, 6), colors["leaf"], loose, 0.6)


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
    add_limbs(who, surface)
    return who


def main() -> None:
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for name, colors, size in (("sk_carrot_raw", RAW, 1.0), ("sk_carrot_cooked", COOKED, 0.85)):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.scene.render.fps = FPS
        rig, body = finish(build(colors, colors is COOKED), name, size)
        animate(rig, size)
        body.data.calc_loop_triangles()
        print(f"MODEL {name}: {len(body.data.loop_triangles)} triangles, {len(rig.data.bones)} bones")
        bpy.ops.wm.save_as_mainfile(filepath=str(HERE / f"{name}.blend"), compress=True)
        bpy.ops.export_scene.gltf(
            filepath=str(OUTPUT / f"{name}.glb"),
            export_format="GLB",
            export_animation_mode="NLA_TRACKS",
            export_vertex_color="ACTIVE",
            export_all_vertex_colors=False,
            export_yup=True,
            export_optimize_animation_size=True,
        )


try:
    main()
except Exception:
    import traceback

    traceback.print_exc()
    sys.exit(1)
