"""What the four ingredients share: how their meshes are made, the limbs, the skeleton and the
animations (B4-D28). Each `build_<ingredient>.py` makes its body and its face. The chef only uses
how the meshes are made and how all of it is exported.

Metres, looking to +Y in Blender, which is the forward of the game (-Z) after the export.
"""

import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Quaternion, Vector

HERE = Path(__file__).resolve().parent
OUTPUT = HERE.parents[1] / "assets" / "art" / "characters"
FPS = 30

LIMB, GLOVE, SHOE = "2B3A55", "FFFAF0", "7A4326"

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


def limb_weights(points, names, soft=0.03):
    """Each joint bends a bit before and after its place: that many metres."""
    lengths = [(b - a).length for a, b in zip(points, points[1:])]

    def weight(vertex):
        best = (1e9, 0, 0.0)
        for i, (a, b) in enumerate(zip(points, points[1:])):
            t = max(0.0, min(1.0, (vertex - a).dot(b - a) / (b - a).length_squared))
            distance = (vertex - (a + (b - a) * t)).length
            if distance < best[0] - 1e-6:
                best = (distance, i, t)
        _distance, i, t = best
        along = t * lengths[i]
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


def add_limbs(who: Character, outline) -> None:
    """`outline` is the one of the arms, that come out of the body."""
    for side, tag in ((-1, "l"), (1, "r")):
        arm = [mirror(p, side) for p in (SHOULDER, ELBOW, WRIST)]
        inside = arm[0] + Vector((-0.05 * side, 0, 0.01))
        names = [f"upper_arm_{tag}", f"lower_arm_{tag}"]
        who.add(*tube(smooth([inside, *arm], 6), 0.027), LIMB, limb_weights(arm, names),
                outline)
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


def finish(who: Character, name: str, size: float, skeleton: list, turns_faces: bool = False):
    """The mesh with its skeleton. `turns_faces` if some of its parts can look in."""
    data = bpy.data.armatures.new("Skeleton")
    rig = bpy.data.objects.new("Rig", data)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for bone, parent, start, end in skeleton:
        made = data.edit_bones.new(bone)
        made.head, made.tail = start * size, end * size
        made.parent = data.edit_bones[parent] if parent else None
    bpy.ops.object.mode_set(mode="OBJECT")

    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([v * size for v in who.vertices], [], who.faces)
    if turns_faces:
        shape = bmesh.new()
        shape.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(shape, faces=shape.faces)
        shape.to_mesh(mesh)
        shape.free()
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


def sneak(pose: Pose, t: float) -> None:
    """Hands ahead, as a thief of cartoons."""
    for side, tag in ((-1, "l"), (1, "r")):
        pose.turn(f"upper_arm_{tag}", x=62 + 5 * wave(t, 2, 0.1 * side), y=side * 14)
        pose.turn(f"lower_arm_{tag}", x=48 + 8 * wave(t, 2, 0.2 * side), y=side * 10)
        pose.turn(f"hand_{tag}", x=-55)


def crouch(pose: Pose, t: float) -> None:
    pose.turn("body", x=-7, z=11 * wave(t))
    pose.stretch("body", 1 + 0.015 * wave(t, 2))
    pose.turn("cap", y=3 * wave(t, 1, -0.1))
    pose.move("root", z=-0.012)
    sneak(pose, t)
    for tag in "lr":
        pose.turn(f"upper_leg_{tag}", x=30)
        pose.turn(f"lower_leg_{tag}", x=-52)
        pose.turn(f"foot_{tag}", x=22)


def crouch_walk(pose: Pose, t: float) -> None:
    """On the tips of its feet."""
    stride(pose, t, 32, 78)
    bounce = abs(wave(t, 1, 0.25))
    pose.move("body", z=0.030 * bounce)
    pose.turn("body", x=-10, y=6 * wave(t, 1, 0.25), z=7 * wave(t))
    pose.turn("cap", x=5 * wave(t, 2, 0.05))
    sneak(pose, t)


def ease(t: float) -> float:
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def jump(pose: Pose, t: float) -> None:
    """The last pose stays until it falls."""
    up = ease(t / 0.6)
    pose.stretch("body", 0.84 + 0.30 * up - 0.06 * ease((t - 0.6) / 0.4))
    pose.turn("cap", x=-9 * up)
    for side, tag in ((-1, "l"), (1, "r")):
        pose.turn(f"upper_arm_{tag}", x=12, y=-side * (10 + 72 * up))
        pose.turn(f"lower_arm_{tag}", y=-side * 24 * up)
        pose.turn(f"upper_leg_{tag}", x=(30 if side > 0 else -22) * up)
        pose.turn(f"lower_leg_{tag}", x=-55 * up)
        pose.turn(f"foot_{tag}", x=-20 * up)


def fall(pose: Pose, t: float) -> None:
    pose.stretch("body", 1.05 + 0.02 * wave(t, 2))
    pose.turn("body", x=5, y=5 * wave(t))
    pose.turn("cap", x=12 + 4 * wave(t, 2))
    for side, tag, shift in ((-1, "l", 0.0), (1, "r", 0.35)):
        pose.turn(f"upper_arm_{tag}", x=22 * wave(t, 1, shift), y=-side * (84 + 18 * wave(t, 2, shift)))
        pose.turn(f"lower_arm_{tag}", y=-side * (20 + 20 * wave(t, 2, shift + 0.2)))
        pose.turn(f"upper_leg_{tag}", x=16 + 30 * wave(t, 1, shift * 1.43))
        pose.turn(f"lower_leg_{tag}", x=-42 + 20 * wave(t, 1, shift * 1.43 + 0.25))


def land(pose: Pose, t: float) -> None:
    low = 1 - ease(t)
    spring = 0.06 * math.sin(math.pi * ease(t)) * t
    pose.stretch("body", 1 - 0.24 * low + spring)
    pose.move("root", z=-0.012 * low)
    pose.turn("cap", x=-10 * low)
    for side, tag in ((-1, "l"), (1, "r")):
        pose.turn(f"upper_arm_{tag}", x=-14 * low, y=-side * 46 * low)
        pose.turn(f"upper_leg_{tag}", x=30 * low, y=-side * 10 * low)
        pose.turn(f"lower_leg_{tag}", x=-50 * low)
        pose.turn(f"foot_{tag}", x=20 * low)


def use(pose: Pose, t: float) -> None:
    """Both hands at work."""
    pose.turn("body", x=-9 + 2 * wave(t, 2), z=4 * wave(t))
    pose.stretch("body", 1 + 0.02 * wave(t, 2, 0.25))
    pose.turn("cap", x=3 * wave(t, 2, -0.1))
    for side, tag, shift in ((-1, "l", 0.0), (1, "r", 0.5)):
        pose.turn(f"upper_arm_{tag}", x=74 + 16 * wave(t, 1, shift), y=side * 16)
        pose.turn(f"lower_arm_{tag}", x=26 - 18 * wave(t, 1, shift), y=side * 12)
        pose.turn(f"hand_{tag}", x=16 * wave(t, 1, shift + 0.2))


def grabbed(pose: Pose, t: float) -> None:
    """All of it opens at once."""
    shock = math.sin(math.pi * min(1.0, t * 1.4)) if t < 0.72 else 0.0
    open_by = ease(t / 0.25)
    pose.stretch("body", 1 + 0.15 * shock)
    pose.turn("cap", x=-14 * shock)
    for side, tag in ((-1, "l"), (1, "r")):
        pose.turn(f"upper_arm_{tag}", y=-side * 88 * open_by)
        pose.turn(f"lower_arm_{tag}", y=-side * 18 * open_by)
        pose.turn(f"upper_leg_{tag}", x=10 * open_by, y=-side * 26 * open_by)
        pose.turn(f"lower_leg_{tag}", x=-20 * open_by)
        pose.rig.pose.bones[f"eye_{tag}"].scale = (1 + 0.16 * shock, 1 + 0.16 * shock, 1)


def carried(pose: Pose, t: float) -> None:
    """It fights, with little hope."""
    pose.turn("body", x=6 * wave(t, 2), y=9 * wave(t), z=8 * wave(t, 1, 0.25))
    pose.stretch("body", 1 + 0.03 * wave(t, 2, 0.25))
    pose.turn("cap", x=6 * wave(t, 2, -0.15), y=-9 * wave(t, 1, -0.12))
    for side, tag, shift in ((-1, "l", 0.0), (1, "r", 0.5)):
        pose.turn(f"upper_arm_{tag}", x=24 * wave(t, 2, shift), y=-side * (76 + 18 * wave(t, 2, shift + 0.25)))
        pose.turn(f"lower_arm_{tag}", x=20 * wave(t, 2, shift + 0.2), y=-side * 22)
        pose.turn(f"upper_leg_{tag}", x=14 + 46 * wave(t, 2, shift))
        pose.turn(f"lower_leg_{tag}", x=-46 - 32 * wave(t, 2, shift + 0.25))


def marinate(pose: Pose, t: float) -> None:
    """It hugs itself, shakes and sighs once."""
    sigh = ease((t - 0.55) / 0.15) * (1 - ease((t - 0.75) / 0.2))
    pose.turn("body", x=-6 - 5 * sigh, y=2.4 * wave(t, 12) * (1 - sigh))
    pose.stretch("body", 0.97 + 0.05 * sigh)
    pose.turn("cap", x=-4 * sigh, y=2 * wave(t, 12, -0.1))
    for side, tag in ((-1, "l"), (1, "r")):
        pose.turn(f"upper_arm_{tag}", x=52 + 4 * sigh, y=side * 26)
        pose.turn(f"lower_arm_{tag}", x=30, y=side * 58)
        pose.turn(f"upper_leg_{tag}", y=side * 7)
        closed = max(sigh * 0.85, 1 - abs(t - 0.28) / 0.03, 0.0)
        pose.rig.pose.bones[f"eye_{tag}"].scale = (1, 1 - 0.9 * closed, 1)


def rescued(pose: Pose, t: float) -> None:
    """Two hops with its arms up."""
    hop = abs(math.sin(math.tau * t))
    end = 1 - ease((t - 0.85) / 0.15)
    pose.move("root", z=0.10 * hop)
    pose.stretch("body", 0.90 + 0.18 * hop + 0.10 * (1 - end))
    pose.turn("cap", x=8 * wave(t, 2, -0.1))
    for side, tag, shift in ((-1, "l", 0.0), (1, "r", 0.5)):
        pose.turn(f"upper_arm_{tag}", y=-side * (92 + 12 * wave(t, 4, shift)) * end)
        pose.turn(f"lower_arm_{tag}", y=-side * (16 + 18 * wave(t, 4, shift + 0.2)) * end)
        pose.turn(f"upper_leg_{tag}", x=20 * hop, y=-side * 14 * hop)
        pose.turn(f"lower_leg_{tag}", x=-40 * hop)


def plant(pose: Pose, t: float) -> None:
    """From an object of the kitchen to itself again."""
    out = 1 - (1 - min(1.0, t / 0.55)) ** 3
    pose.stretch("body", 0.55 + 0.45 * out + 0.16 * math.sin(math.pi * min(1.0, t / 0.8)) * out)
    pose.turn("cap", x=12 * math.sin(math.tau * t) * (1 - t))
    open_by = math.sin(math.pi * min(1.0, t))
    for side, tag in ((-1, "l"), (1, "r")):
        pose.turn(f"upper_arm_{tag}", y=-side * 70 * open_by)
        pose.turn(f"lower_arm_{tag}", y=-side * 26 * open_by)


def roll(pose: Pose, t: float) -> None:
    """A ball: only the hands and the shoes come out."""
    pose.stretch("body", 0.96)
    for side, tag, shift in ((-1, "l", 0.0), (1, "r", 0.5)):
        pose.turn(f"upper_arm_{tag}", x=58 + 5 * wave(t, 1, shift), y=side * 24)
        pose.turn(f"lower_arm_{tag}", x=46, y=side * 34)
        pose.turn(f"upper_leg_{tag}", x=84 + 6 * wave(t, 1, shift))
        pose.turn(f"lower_leg_{tag}", x=-96)


def look_far(pose: Pose, t: float) -> None:
    """A hand over the eyes, from one side to the other."""
    there = ease(t / 0.15) * (1 - ease((t - 0.85) / 0.15))
    pose.turn("body", x=-9 * there, z=24 * wave(t) * there)
    pose.stretch("body", 1 + 0.05 * there)
    pose.turn("upper_arm_r", x=58 * there, y=-64 * there)
    pose.turn("lower_arm_r", x=30 * there, y=66 * there)
    pose.turn("hand_r", y=40 * there)
    pose.turn("upper_arm_l", x=-10 * there, y=8 * there)
    pose.turn("lower_arm_l", x=20 * there)


def dash(pose: Pose, t: float) -> None:
    """Head first."""
    stride(pose, t, 66, 70)
    pose.move("body", z=0.02 * abs(wave(t, 1, 0.25)))
    pose.stretch("body", 1.08)
    pose.turn("body", x=-32)
    pose.turn("cap", x=14)
    for side, tag in ((-1, "l"), (1, "r")):
        pose.turn(f"upper_arm_{tag}", x=-74 + 6 * wave(t, 2), y=-side * 16)
        pose.turn(f"lower_arm_{tag}", x=-14)


def bored(pose: Pose, t: float) -> None:
    """Hands on its hips and a foot that says how long this takes."""
    there = ease(t / 0.12) * (1 - ease((t - 0.88) / 0.12))
    pose.turn("body", y=4 * there, z=(20 * wave(t * 0.999, 1, 0.0)) * there)
    pose.turn("cap", y=-4 * there)
    for side, tag in ((-1, "l"), (1, "r")):
        pose.turn(f"upper_arm_{tag}", x=-12 * there, y=-side * 14 * there)
        pose.turn(f"lower_arm_{tag}", x=12 * there, y=side * 82 * there)
    pose.turn("foot_r", x=26 * max(0.0, wave(t, 7)) * there)


def dance(pose: Pose, t: float) -> None:
    """Nobody is looking."""
    there = ease(t / 0.10) * (1 - ease((t - 0.90) / 0.10))
    beat = wave(t, 4)
    pose.turn("body", y=11 * beat * there, z=10 * wave(t, 2) * there)
    pose.stretch("body", 1 + 0.06 * wave(t, 8) * there)
    pose.move("body", x=0.022 * beat * there)
    pose.turn("cap", y=-10 * wave(t, 4, -0.12) * there)
    for side, tag, shift in ((-1, "l", 0.0), (1, "r", 0.5)):
        lift = 0.5 + 0.5 * wave(t, 4, shift)
        pose.turn(f"upper_arm_{tag}", x=10 * there, y=-side * (24 + 66 * lift) * there)
        pose.turn(f"lower_arm_{tag}", y=-side * 40 * lift * there)
        pose.turn(f"upper_leg_{tag}", x=26 * max(0.0, wave(t, 2, shift)) * there)
        pose.turn(f"lower_leg_{tag}", x=-44 * max(0.0, wave(t, 2, shift)) * there)


# Name, function, frames, and whether it repeats.
ANIMATIONS = (
    ("idle", idle, 90, True),
    ("walk", walk, 24, True),
    ("sprint", sprint, 16, True),
    ("crouch", crouch, 90, True),
    ("crouch_walk", crouch_walk, 28, True),
    ("jump", jump, 8, False),
    ("fall", fall, 20, True),
    ("land", land, 8, False),
    ("use", use, 18, True),
    ("grabbed", grabbed, 14, False),
    ("carried", carried, 24, True),
    ("marinate", marinate, 90, True),
    ("rescued", rescued, 30, False),
    ("plant", plant, 14, False),
    ("roll", roll, 20, True),
    ("look_far", look_far, 48, False),
    ("dash", dash, 10, True),
    ("bored", bored, 75, False),
    ("dance", dance, 72, False),
)


def animate(rig, size: float, animations=ANIMATIONS) -> None:
    """A key in every frame. The game knows by its name that an animation repeats."""
    pose = Pose(rig, size)
    rig.animation_data_create()
    for name, change, frames, repeats in animations:
        # The import of Godot takes the ending away.
        exported = f"{name}-loop" if repeats else name
        action = bpy.data.actions.new(exported)
        action.use_fake_user = True
        rig.animation_data.action = action
        for bone in rig.pose.bones:
            bone.rotation_mode = "QUATERNION"
            bone.matrix_basis = Matrix.Identity(4)
        for frame in range(frames + 1):
            # Each function only says what it moves.
            for bone in rig.pose.bones:
                bone.matrix_basis = Matrix.Identity(4)
            change(pose, frame / frames)
            for bone in rig.pose.bones:
                for channel in ("location", "rotation_quaternion", "scale"):
                    bone.keyframe_insert(channel, frame=frame)
        slot = rig.animation_data.action_slot
        track = rig.animation_data.nla_tracks.new()
        track.name = exported
        strip = track.strips.new(track.name, 0, action)
        strip.action_slot = slot
        track.mute = True
    rig.animation_data.action = None
    for bone in rig.pose.bones:
        bone.matrix_basis = Matrix.Identity(4)


def export(build, looks, turns_faces: bool, skeleton, animations) -> None:
    """`looks` are the name of the file, the size and what `build` needs."""
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for name, size, *what in looks:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.scene.render.fps = FPS
        rig, body = finish(build(*what), name, size, skeleton, turns_faces)
        animate(rig, size, animations)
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


def run(build, looks, turns_faces: bool = False, skeleton=None, animations=ANIMATIONS) -> None:
    """Blender ends well even if the script fails, except this way. The chef has its own skeleton
    and its own animations."""
    try:
        export(build, looks, turns_faces, skeleton or bones(), animations)
    except Exception:
        import traceback

        traceback.print_exc()
        sys.exit(1)
