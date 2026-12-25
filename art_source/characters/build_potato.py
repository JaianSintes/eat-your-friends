"""Build the potato, raw or cooked, and export it for the game.

    blender --background --factory-startup --python art_source/characters/build_potato.py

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
LIMB, GLOVE, SHOE = "2B3A55", "FFFAF0", "7A4326"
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
    add_limbs(who, surface)
    return who


def main() -> None:
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for name, colors, size in (("sk_potato_raw", RAW, 1.0), ("sk_potato_cooked", COOKED, 0.85)):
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
