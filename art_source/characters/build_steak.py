"""Build the steak, raw, with its back cooked or cooked, and export it for the game.

    blender --background --factory-startup --python art_source/characters/build_steak.py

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

RAW, SEARED, FAT, GOLDEN = "EC7284", "9A5530", "FBEBD0", "E9BE6E"
MARBLE, GRILL = "F9CFC8", "5A2E17"
BAND, BUTTER, BUTTER_LIGHT, SHINE = "3E7CC4", "FFDD55", "FFEB94", "FFFFFF"
LIMB, GLOVE, SHOE = "2B3A55", "FFFAF0", "7A4326"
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
    add_limbs(who, surface)
    return who


def main() -> None:
    OUTPUT.mkdir(parents=True, exist_ok=True)
    looks = (("sk_steak_raw", 1.0), ("sk_steak_half", 0.93), ("sk_steak_cooked", 0.85))
    for cooked, (name, size) in enumerate(looks):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.scene.render.fps = FPS
        rig, body = finish(build(cooked), name, size)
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
