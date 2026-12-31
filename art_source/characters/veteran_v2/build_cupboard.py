"""Build the cupboard of the veteran and its door, and export them for the game.

    blender --background --factory-startup --python art_source/characters/veteran_v2/build_cupboard.py

Metres of the game, looking to +Y in Blender (-Z in the game). The origin is on the floor, in the
middle, and the one of the door is its hinge: the game turns it as much as the bone of the hand.
"""

import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from ingredient import ball, linear, smooth, tube  # noqa: E402

OUTPUT = HERE.parents[2] / "assets" / "art" / "characters" / "veteran_v2"

WOOD, WOOD_LIGHT, WOOD_DARK, GRAIN = "9C6338", "B27A48", "6B4024", "5A351D"
# The old paint of the door and of the drawers, and the paper on the wall.
PAINT, PAINT_LIGHT, PAINT_DARK = "7D9B74", "8FAC84", "5D7A58"
WALL, WALL_LINE, INSIDE, DARK = "D9BE8C", "C39F68", "7A4F30", "3A2416"
BRASS, IRON, BONE = "D2A03C", "4A4542", "F1E6CC"
RED, BLUE, PURPLE, GREEN, GLASS, PINK = "B4483A", "4A6C8C", "93365F", "8FBF4A", "BFD8CF", "D79CB8"

# The opening: half of its width, where its arch starts and how high it is.
HOLE, SPRING, RISE = 0.325, 0.800, 0.250
FLOOR = 0.090
FRONT = 0.345
HINGE = Vector((-0.350, 0.360, 0.0))
DOOR_WIDTH = 0.700
# The handle of the inside, from the hinge: the same as in `build_veteran.py`.
HANDLE = Vector((0.340, -0.045, 0.360))


def belly(v: Vector) -> Vector:
    """Nothing is straight in it: its sides are fat, and its top leans."""
    v = v.copy()
    outer = max(0.0, min(1.0, (abs(v.x) - 0.36) / 0.14))
    v.x += math.copysign(0.045 * outer * math.sin(math.pi * min(1.0, max(0.0, v.z / 1.30))) - 0.012 * outer, v.x)
    high = max(0.0, (v.z - 1.08) / 0.30)
    v.z += 0.055 * v.x * high
    v.x += 0.016 * high
    return v


class Furniture:
    """Parts with a colour in each vertex, lighter above and darker below."""

    def __init__(self, change=lambda v: v) -> None:
        self.mesh = bmesh.new()
        self.colors = self.mesh.loops.layers.float_color.new("Color")
        self.change = change
        self.chance = random.Random(7)

    def add(self, part, color: str, shade: float = 0.20, tint: float = 0.05) -> None:
        bmesh.ops.recalc_face_normals(part, faces=part.faces)
        layer = part.loops.layers.float_color.new("Color")
        heights = [v.co.z for v in part.verts]
        low, tall = min(heights), max(max(heights) - min(heights), 0.001)
        red, green, blue, _alpha = linear(color)
        own = 1 + self.chance.uniform(-tint, tint)
        for face in part.faces:
            for loop in face.loops:
                k = own * (1.05 - shade * (1 - (loop.vert.co.z - low) / tall))
                loop[layer] = (min(1, red * k), min(1, green * k), min(1, blue * k), 1.0)
        for vertex in part.verts:
            vertex.co = self.change(vertex.co)
        mesh = bpy.data.meshes.new("part")
        part.to_mesh(mesh)
        part.free()
        self.mesh.from_mesh(mesh)
        bpy.data.meshes.remove(mesh)

    def box(self, low, high, color, bevel=0.008, turn=(0, 0, 0), cuts=1, **look) -> None:
        """`turn` in degrees around its middle. `cuts` along its height let it bend."""
        low, high = Vector(low), Vector(high)
        part = bmesh.new()
        bmesh.ops.create_cube(part, size=1.0)
        bmesh.ops.scale(part, vec=high - low, verts=part.verts)
        size = min(high - low)
        if bevel:
            bmesh.ops.bevel(part, geom=part.edges[:], offset=min(bevel, size * 0.45), segments=2 if bevel > 0.006 else 1, affect="EDGES", profile=0.5)
        for i in range(1, cuts):
            z = (high.z - low.z) * (i / cuts - 0.5)
            geom = part.verts[:] + part.edges[:] + part.faces[:]
            bmesh.ops.bisect_plane(part, geom=geom, plane_co=(0, 0, z), plane_no=(0, 0, 1))
        spin = Matrix.Identity(4)
        for axis, degrees in zip("XYZ", turn):
            spin = Matrix.Rotation(math.radians(degrees), 4, axis) @ spin
        part.transform(Matrix.Translation((low + high) / 2) @ spin)
        self.add(part, color, **look)

    def slab(self, outline, back: float, front: float, color, bevel=0.007, **look) -> None:
        """A board cut with that outline, as (x, z), from one Y to the other."""
        part = bmesh.new()
        face = part.faces.new([part.verts.new((x, back, z)) for x, z in outline])
        made = bmesh.ops.extrude_face_region(part, geom=[face])["geom"]
        bmesh.ops.translate(part, vec=(0, front - back, 0), verts=[v for v in made if isinstance(v, bmesh.types.BMVert)])
        if bevel:
            rims = [e for e in part.edges if abs(e.verts[0].co.y - e.verts[1].co.y) < 1e-6]
            bmesh.ops.bevel(part, geom=rims, offset=bevel, segments=2 if bevel > 0.006 else 1, affect="EDGES", profile=0.5)
        self.add(part, color, **look)

    def shape(self, vertices, faces, color, **look) -> None:
        part = bmesh.new()
        points = [part.verts.new(v) for v in vertices]
        for face in faces:
            part.faces.new([points[i] for i in face])
        self.add(part, color, **look)

    def ball(self, center, size, color, segments=12, rings=8, **look) -> None:
        self.shape(*ball(center, size, None, segments, rings), color, **look)

    def tube(self, line, radius, color, segments=8, **look) -> None:
        vertices, faces = tube(line, radius, segments)
        last = len(vertices) - segments
        faces += [tuple(range(segments)), tuple(last + s for s in range(segments))]
        self.shape(vertices, faces, color, **look)

    def turned(self, base, profile, color, segments=14, **look) -> None:
        """A piece of the lathe, as (radius, height) from its base."""
        base, vertices, faces = Vector(base), [], []
        for radius, height in profile:
            for s in range(segments):
                a = math.tau * s / segments
                vertices.append(base + Vector((math.cos(a) * radius, math.sin(a) * radius, height)))
        for i in range(len(profile) - 1):
            for s in range(segments):
                n = (s + 1) % segments
                faces.append((i * segments + s, i * segments + n, (i + 1) * segments + n, (i + 1) * segments + s))
        last = (len(profile) - 1) * segments
        faces += [tuple(range(segments)), tuple(last + s for s in range(segments))]
        self.shape(vertices, faces, color, **look)

    def grain(self, x, y, z, length, width=0.007, side=1, color=GRAIN) -> None:
        """A line of the wood: a thin leaf stuck to a face that looks to `side`."""
        outline = [(x, z - length / 2), (x + width / 2, z - length * 0.1), (x + width * 0.3, z + length * 0.25),
                   (x, z + length / 2), (x - width / 2, z + length * 0.1), (x - width * 0.4, z - length * 0.2)]
        self.slab(outline, y, y + 0.0016 * side, color, 0, shade=0.0)

    def chip(self, x, y, z, width, height, side=1, color=WOOD_LIGHT, limits=((-9, 9), (-9, 9))) -> None:
        """Where the paint has come off, without going out of its board."""
        outline = []
        for i in range(9):
            a = math.tau * i / 9
            k = self.chance.uniform(0.62, 1.1)
            spot = (x + math.cos(a) * width * k, z + math.sin(a) * height * k)
            outline.append(tuple(max(low, min(high, v)) for v, (low, high) in zip(spot, limits)))
        self.slab(outline, y, y + 0.0014 * side, color, 0, shade=0.0)

    def nail(self, x, y, z, side=1, size=0.008) -> None:
        self.ball((x, y, z), (size, size * 0.6, size), IRON, 8, 4)

    def save(self, name: str):
        bmesh.ops.triangulate(self.mesh, faces=[f for f in self.mesh.faces if len(f.verts) > 4])
        for face in self.mesh.faces:
            face.smooth = True
        for edge in self.mesh.edges:
            edge.smooth = edge.calc_face_angle(math.pi) < math.radians(42)
        mesh = bpy.data.meshes.new(name)
        self.mesh.to_mesh(mesh)
        self.mesh.free()
        mesh.color_attributes.active_color = mesh.color_attributes["Color"]
        mesh.color_attributes.render_color_index = mesh.color_attributes.find("Color")
        material = bpy.data.materials.new(name)
        material.use_nodes = True
        shader = material.node_tree.nodes["Principled BSDF"]
        shader.inputs["Roughness"].default_value = 0.85
        paint = material.node_tree.nodes.new("ShaderNodeVertexColor")
        paint.layer_name = "Color"
        material.node_tree.links.new(paint.outputs[0], shader.inputs["Base Color"])
        mesh.materials.append(material)
        thing = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(thing)
        bpy.ops.object.select_all(action="DESELECT")
        thing.select_set(True)
        bpy.context.view_layer.objects.active = thing
        bpy.ops.export_scene.gltf(filepath=str(OUTPUT / f"{name}.glb"), use_selection=True, export_animations=False,
                                  export_vertex_color="ACTIVE", export_all_vertex_colors=False)
        print(f"PIECE {name}: {sum(len(p.vertices) - 2 for p in mesh.polygons)} triangles")
        return thing


def arch(half: float, spring: float, rise: float, steps: int = 14) -> list:
    """From its left foot to its right one, over the top."""
    return [(-half * math.cos(math.pi * i / steps), spring + rise * math.sin(math.pi * i / steps)) for i in range(steps + 1)]


def onion(piece: Furniture, center, size: float, color=PURPLE) -> None:
    """The shield of the family."""
    x, y, z = center
    piece.ball((x, y, z), (size, size * 0.45, size * 0.92), color, 14, 9)
    piece.tube([(x, y, z + size * 0.75), (x + size * 0.05, y, z + size * 1.15), (x + size * 0.35, y, z + size * 1.5)],
               [size * 0.30, size * 0.16, size * 0.07], WALL_LINE, 7)
    piece.tube([(x, y, z + size * 0.8), (x - size * 0.15, y, z + size * 1.2), (x - size * 0.45, y, z + size * 1.4)],
               [size * 0.16, size * 0.12, size * 0.02], GREEN, 6)
    for side in (-0.42, 0.0, 0.42):
        line = [(x + side * size * math.cos(t), y + size * 0.46 * math.sqrt(max(0.0, 1 - (side * math.cos(t)) ** 2)) * math.cos(t),
                 z + size * 0.92 * math.sin(t)) for t in (-1.1, -0.6, 0.0, 0.6, 1.1)]
        piece.tube(line, size * 0.045, "6B2145", 5)


def jar(piece: Furniture, x, y, z, radius, height, what, lid) -> None:
    piece.turned((x, y, z), [(radius * 0.92, 0), (radius, height * 0.08), (radius, height * 0.72), (radius * 0.80, height * 0.84)], what)
    piece.turned((x, y, z + height * 0.84), [(radius * 0.86, 0), (radius * 0.90, height * 0.04), (radius * 0.86, height * 0.16)], lid, 12)
    # The label.
    piece.box((x - radius * 0.55, y + radius * 0.84, z + height * 0.22), (x + radius * 0.55, y + radius * 1.04, z + height * 0.56), BONE,
              0.002, shade=0.05)


def cupboard() -> Furniture:
    piece = Furniture(belly)
    chance = random.Random(3)
    # Its feet. One of them broke, and there is a brick and a book instead.
    for x, y in ((-0.42, 0.27), (-0.42, -0.26), (0.42, -0.26)):
        piece.turned((x, y, 0), [(0.030, 0), (0.044, 0.012), (0.050, 0.030), (0.036, 0.052), (0.044, 0.060)], WOOD_DARK, 12)
    piece.box((0.345, 0.20, 0.0), (0.495, 0.335, 0.034), RED, 0.005, (0, 0, 7))
    piece.box((0.350, 0.205, 0.034), (0.480, 0.325, 0.058), BLUE, 0.004, (0, 0, -9))
    piece.box((0.356, 0.210, 0.038), (0.4835, 0.328, 0.054), BONE, 0.0, (0, 0, -9))
    # The sides, of three boards each.
    for side in (-1, 1):
        for i in range(3):
            back = -0.345 + i * 0.222
            piece.box((side * 0.500 - 0.022, back, 0.058), (side * 0.500 + 0.022, back + 0.218, 1.345), WOOD, 0.007, cuts=9)
        for z in (0.30, 0.98):
            piece.box((side * 0.522 - 0.010, -0.330, z), (side * 0.522 + 0.012, 0.300, z + 0.075), WOOD_DARK, 0.006, (3 * side, 0, 0))
    # Inside: a wall with paper, and boards on the floor and above.
    piece.box((-0.48, -0.345, 0.06), (0.48, -0.315, 1.33), WALL, 0.0, shade=0.45)
    for i in range(11):
        x = -0.40 + 0.08 * i
        piece.box((x - 0.011, -0.3155, FLOOR), (x + 0.011, -0.3135, 1.12), WALL_LINE, 0.0, shade=0.45, tint=0.0)
    for side in (-1, 1):
        piece.box((side * 0.470 - 0.012, -0.32, 0.06), (side * 0.470 + 0.012, 0.325, 1.13), INSIDE, 0.0, shade=0.45, cuts=6)
    for i in range(5):
        y = -0.335 + i * 0.136
        piece.box((-0.485, y, 0.055), (0.485, y + 0.132, FLOOR), WOOD if i % 2 else WOOD_LIGHT, 0.004, tint=0.08)
    piece.box((-0.47, -0.32, 1.105), (0.47, 0.32, 1.125), DARK, 0.0)
    # A round rug, of rings.
    for radius, height, color in ((0.200, 0.004, RED), (0.155, 0.006, BONE), (0.110, 0.008, BLUE), (0.060, 0.010, BONE)):
        piece.turned((0.045, 0.080, FLOOR), [(radius, 0), (radius, height * 0.7), (radius * 0.96, height)], color, 24, shade=0.0)
    # The shelf, with what it keeps for the winter.
    piece.box((-0.47, -0.32, 0.775), (0.47, -0.125, 0.800), WOOD_LIGHT, 0.006, (0, 1.5, 0))
    for x in (-0.33, 0.33):
        piece.slab([(x - 0.012, 0.66), (x + 0.012, 0.66), (x + 0.012, 0.785), (x - 0.012, 0.785)], -0.31, -0.18, WOOD_DARK, 0.004)
    jar(piece, -0.225, -0.215, 0.805, 0.058, 0.150, RED, BRASS)
    jar(piece, -0.090, -0.225, 0.802, 0.050, 0.115, GREEN, BONE)
    jar(piece, 0.215, -0.215, 0.794, 0.055, 0.165, "D08A3A", IRON)
    piece.turned((0.075, -0.205, 0.797), [(0.045, 0), (0.050, 0.010), (0.022, 0.016)], BRASS, 14)
    piece.turned((0.075, -0.205, 0.812), [(0.017, 0), (0.017, 0.070), (0.012, 0.080)], BONE, 10)
    piece.ball((0.075, -0.205, 0.907), (0.009, 0.009, 0.019), "F5B942", 8, 6, shade=-0.3)
    # Itself, when it was young, and the photo is not straight.
    piece.box((0.135, -0.315, 0.470), (0.285, -0.297, 0.655), BRASS, 0.006, (0, 7, 0))
    piece.box((0.150, -0.300, 0.486), (0.270, -0.294, 0.639), "8FB3B8", 0.0, (0, 7, 0))
    onion(piece, (0.210, -0.291, 0.548), 0.044, "B9486F")
    # A nightcap on its nail.
    piece.nail(-0.255, -0.305, 0.640, size=0.014)
    piece.tube(smooth([(-0.255, -0.292, 0.655), (-0.262, -0.288, 0.600), (-0.240, -0.286, 0.535), (-0.205, -0.286, 0.500)], 3),
               [0.012, 0.022, 0.034, 0.044, 0.052, 0.054, 0.050, 0.040, 0.026, 0.012], BLUE, 9)
    piece.ball((-0.200, -0.282, 0.482), (0.024, 0.022, 0.024), BONE, 9, 6)

    # The front, in one board with its arch, and the moulding around it.
    outer = [(-0.485, z) for z in (0.06, 0.25, 0.45, 0.65, 0.85, 1.00, 1.13)] + [(-0.25, 1.13), (0.0, 1.13), (0.25, 1.13)]
    outer += [(0.485, z) for z in (1.13, 1.00, 0.85, 0.65, 0.45, 0.25, 0.06)]
    inner = [(HOLE, 0.06), (HOLE, 0.4), *reversed(arch(HOLE, SPRING, RISE)), (-HOLE, 0.4), (-HOLE, 0.06)]
    piece.slab(outer + inner, 0.315, FRONT, WOOD, 0.005)
    # Between them goes the door, with some air.
    low, high = [(-0.405, 0.07), (-0.405, 0.45), *arch(0.405, SPRING, RISE + 0.055)], [(-0.368, 0.07), (-0.368, 0.45), *arch(0.368, SPRING, RISE + 0.024)]
    low += [(0.405, 0.45), (0.405, 0.07)]
    high += [(0.368, 0.45), (0.368, 0.07)]
    piece.slab(low + high[::-1], FRONT - 0.004, 0.374, WOOD_LIGHT, 0.006)
    # The step, worn in its middle.
    step = [(-0.485, 0.058), (0.485, 0.058), (0.485, 0.092), (0.18, 0.089), (0.05, 0.084), (-0.12, 0.085), (-0.25, 0.090), (-0.485, 0.092)]
    piece.slab(step, 0.30, FRONT, WOOD_DARK, 0.004)
    for side in (-1, 1):
        for z, length in ((0.22, 0.16), (0.52, 0.22), (0.86, 0.13)):
            piece.grain(side * (0.445 + 0.012 * math.sin(9 * z)), FRONT, z, length)
        # Carved corners over the arch.
        piece.ball((side * 0.395, FRONT, 1.055), (0.034, 0.014, 0.034), WOOD_LIGHT, 12, 6)
        piece.ball((side * 0.395, FRONT + 0.010, 1.055), (0.015, 0.012, 0.015), BRASS, 10, 6)
    onion(piece, (0.0, 0.372, 1.080), 0.036)

    # The drawers. The right one does not close since long ago.
    piece.box((-0.490, -0.330, 1.120), (0.490, 0.335, 1.345), WOOD_DARK, 0.006)
    piece.box((-0.012, 0.32, 1.130), (0.012, 0.350, 1.340), WOOD, 0.004)
    piece.box((-0.465, 0.325, 1.150), (-0.025, 0.362, 1.325), PAINT, 0.010, (0, 1.2, 0))
    piece.box((-0.430, 0.355, 1.180), (-0.060, 0.370, 1.295), PAINT_LIGHT, 0.007, (0, 1.2, 0))
    piece.ball((-0.245, 0.392, 1.236), (0.026, 0.024, 0.026), BRASS, 12, 8)
    piece.chip(-0.415, 0.362, 1.166, 0.030, 0.012)
    piece.chip(-0.085, 0.370, 1.285, 0.020, 0.012)
    turn, out = Matrix.Rotation(math.radians(4), 3, "Z"), 0.105
    for low, high, color, bevel in (((0.035, 0.10, 1.160), (0.455, 0.335, 1.172), WOOD, 0.0),
                                    ((0.035, 0.10, 1.160), (0.050, 0.335, 1.290), WOOD_LIGHT, 0.003),
                                    ((0.440, 0.10, 1.160), (0.455, 0.335, 1.290), WOOD_LIGHT, 0.003),
                                    ((0.025, 0.325, 1.148), (0.465, 0.362, 1.318), PAINT, 0.010),
                                    ((0.060, 0.355, 1.178), (0.430, 0.370, 1.288), PAINT_LIGHT, 0.007)):
        middle = (Vector(low) + Vector(high)) / 2
        half = (Vector(high) - Vector(low)) / 2
        center = turn @ (middle - Vector((0.245, 0.33, 0))) + Vector((0.245, 0.33 + out, 0))
        piece.box(center - half, center + half, color, bevel, (2.5, 0, 4))
    piece.ball((0.243, 0.500, 1.228), (0.026, 0.024, 0.026), BRASS, 12, 8)
    piece.chip(0.420, 0.482, 1.168, 0.026, 0.014)
    # What does not fit in it: a striped sock and a cloth.
    piece.ball((0.330, 0.385, 1.300), (0.090, 0.050, 0.036), BONE, 12, 7)
    piece.ball((0.150, 0.380, 1.295), (0.085, 0.045, 0.030), BLUE, 12, 7)
    sock = smooth([(0.352, 0.400, 1.318), (0.357, 0.462, 1.336), (0.360, 0.494, 1.290), (0.362, 0.500, 1.200), (0.356, 0.502, 1.130),
                   (0.300, 0.512, 1.088)], 3)
    widths = [0.030] * 11 + [0.034, 0.038, 0.038, 0.036, 0.022]
    for i in range(0, len(sock) - 1):
        piece.tube(sock[i:i + 2], widths[i:i + 2], (RED, BONE)[i % 2], 9, tint=0.0, shade=0.05)

    # Above, a moulding and a crest with the shield.
    piece.box((-0.525, -0.350, 1.340), (0.525, 0.385, 1.370), WOOD_LIGHT, 0.010)
    piece.box((-0.555, -0.355, 1.368), (0.555, 0.415, 1.405), WOOD, 0.013)
    line = [(0.50, 1.425), (0.44, 1.452), (0.37, 1.446), (0.30, 1.452), (0.22, 1.490), (0.13, 1.545), (0.0, 1.570)]
    line = [(v.x, v.z) for v in smooth([(x, 0, z) for x, z in [*line, *[(-x, z) for x, z in line[-2::-1]]]], 3)]
    crest = [(-0.50, 1.40), (0.50, 1.40), *line]
    piece.slab(crest, 0.335, 0.375, WOOD, 0.008)
    piece.slab([(x * 0.80, 1.405 + (z - 1.40) * 0.76) for x, z in crest], 0.370, 0.384, WOOD_LIGHT, 0.005)
    for side in (-1, 1):
        piece.ball((side * 0.485, 0.355, 1.452), (0.030, 0.030, 0.034), BRASS, 12, 8)
        piece.tube([(side * 0.485, 0.355, 1.40), (side * 0.485, 0.355, 1.43)], 0.016, WOOD_DARK, 10)
    onion(piece, (0.0, 0.390, 1.452), 0.050)
    # Forgotten on top: two books and a jar.
    piece.box((-0.40, -0.16, 1.405), (-0.17, 0.02, 1.442), RED, 0.005, (0, 0, 12))
    piece.box((-0.39, -0.15, 1.411), (-0.164, 0.026, 1.436), BONE, 0.0, (0, 0, 12))
    piece.box((-0.385, -0.17, 1.442), (-0.185, -0.01, 1.472), BLUE, 0.005, (0, 0, -14))
    piece.box((-0.375, -0.16, 1.447), (-0.179, -0.004, 1.467), BONE, 0.0, (0, 0, -14))
    jar(piece, 0.270, -0.06, 1.405, 0.066, 0.165, PINK, BRASS)

    # The years: grain, and a board nailed over a crack.
    for side in (-1, 1):
        for _ in range(7):
            z, y = chance.uniform(0.2, 1.2), chance.choice((-0.29, -0.23, -0.05, 0.02, 0.17, 0.25))
            piece.box((side * 0.5215 - 0.0012, y - 0.004, z - 0.07), (side * 0.5215 + 0.0012, y + 0.004, z + 0.07), GRAIN, 0.0, shade=0.0)
    piece.box((0.520, -0.110, 0.600), (0.540, 0.210, 0.680), WOOD_LIGHT, 0.005, (-28, 0, 0))
    for y, z in ((-0.075, 0.715), (-0.050, 0.685), (0.150, 0.595), (0.175, 0.565)):
        piece.ball((0.540, y, z), (0.005, 0.008, 0.008), IRON, 8, 4)
    return piece


def door_top(x: float) -> float:
    half = DOOR_WIDTH / 2
    return SPRING + (RISE + 0.012) * math.sqrt(max(0.0, 1 - ((x - half) / half) ** 2))


def door() -> Furniture:
    """Shut, seen from its hinge. Out is +Y."""
    piece = Furniture()
    boards, gap = 5, 0.0006
    width = DOOR_WIDTH / boards
    bottoms = (0.100, 0.094, 0.103, 0.096, 0.101)
    for i in range(boards):
        low, high = i * width + gap / 2, (i + 1) * width - gap / 2
        outline = [(low, bottoms[i]), (high, bottoms[i] + (0.006 if i % 2 else -0.004))]
        outline += [(high + (low - high) * k / 5, door_top(high + (low - high) * k / 5)) for k in range(6)]
        piece.slab(outline, -0.016, 0.016, (PAINT, PAINT_LIGHT)[i % 2], 0.005, tint=0.07, shade=0.28)
    for x, z, length in ((0.045, 0.45, 0.17), (0.100, 0.72, 0.12), (0.205, 0.42, 0.24), (0.345, 0.50, 0.16), (0.385, 0.20, 0.12),
                         (0.480, 0.44, 0.20), (0.635, 0.76, 0.14), (0.660, 0.30, 0.18)):
        piece.grain(x, 0.016, z, length, 0.006, 1, PAINT_DARK)
        piece.grain(DOOR_WIDTH - x, -0.016, z + 0.05, length, 0.006, -1, PAINT_DARK)
    # The paint goes first where the shoes and the hands are.
    for x, z, wide, tall in ((0.055, 0.125, 0.040, 0.026), (0.225, 0.118, 0.045, 0.018), (0.500, 0.122, 0.055, 0.024), (0.655, 0.140, 0.032, 0.050),
                             (0.560, 0.505, 0.030, 0.046), (0.140, 0.860, 0.022, 0.034), (0.345, 0.600, 0.020, 0.028), (0.655, 0.620, 0.022, 0.050)):
        limits = ((0.008, DOOR_WIDTH - 0.008), (0.108, 1.0))
        piece.chip(x, 0.016, z, wide, tall, limits=limits)
        piece.chip(x, -0.016, z + 0.01, wide, tall * 1.2, -1, limits=limits)
    # Hinges of iron, with a point as a leaf.
    for z in (0.235, 0.740):
        strap = [(-0.010, z - 0.026), (0.30, z - 0.017), (0.35, z - 0.017), (0.385, z - 0.036), (0.44, z), (0.385, z + 0.036),
                 (0.35, z + 0.017), (0.30, z + 0.017), (-0.010, z + 0.026)]
        piece.slab(strap, 0.012, 0.024, IRON, 0.003)
        piece.tube([(-0.004, 0.012, z - 0.042), (-0.004, 0.012, z + 0.042)], 0.013, IRON, 10)
        for x in (0.045, 0.165, 0.285, 0.390):
            piece.ball((x, 0.024, z), (0.010, 0.007, 0.010), "6A625C", 8, 5)
    # A window like the one of a ship: it wants to know who comes.
    ring = [(0.35 + 0.066 * math.cos(math.tau * i / 20), 0, 0.905 + 0.066 * math.sin(math.tau * i / 20)) for i in range(20)]
    for side in (-1, 1):
        points = [Vector((x, side * 0.018, z)) for x, _y, z in ring]
        vertices, faces = tube([*points, points[0], points[1]], 0.0125, 7)
        piece.shape(vertices, faces, BRASS)
        piece.slab([(x, z) for x, _y, z in ring], side * 0.014, side * 0.019, GLASS, 0, shade=0.25)
        for x in (-0.018, 0.010):
            glare = [(0.35 + x - 0.020, 0.880), (0.35 + x - 0.010, 0.880), (0.35 + x + 0.022, 0.938), (0.35 + x + 0.012, 0.938)]
            piece.slab(glare, side * 0.019, side * 0.0205, "EAF6F0", 0, shade=0.0)
    # The knob, and the plate of a key that nobody has.
    piece.slab([(0.622 + 0.030 * math.cos(a), 0.545 + 0.066 * math.sin(a)) for a in [math.tau * i / 14 for i in range(14)]], 0.012, 0.022, BRASS, 0.003)
    piece.tube([(0.622, 0.018, 0.565), (0.622, 0.050, 0.565)], 0.011, BRASS, 8)
    piece.ball((0.622, 0.062, 0.565), (0.030, 0.024, 0.030), BRASS, 12, 8)
    piece.ball((0.622, 0.0225, 0.512), (0.006, 0.003, 0.011), DARK, 8, 4)
    # A board that holds the two that broke.
    piece.box((0.425, 0.012, 0.330), (0.695, 0.030, 0.395), WOOD, 0.005, (0, 17, 0))
    for x, z in ((0.452, 0.418), (0.468, 0.388), (0.652, 0.337), (0.668, 0.307)):
        piece.nail(x, 0.031, z)
    # Inside: the ledges, a brace and what it holds to shut it.
    for z in (0.200, 0.660):
        piece.box((0.030, -0.036, z), (0.670, -0.013, z + 0.078), WOOD, 0.006, (0, 1.0, 0))
        for x in (0.07, 0.21, 0.35, 0.49, 0.63):
            piece.nail(x, -0.036, z + 0.039, -1)
    x, y, z = HANDLE
    piece.box((x - 0.030, -0.026, z - 0.105), (x + 0.030, -0.013, z + 0.105), WOOD_DARK, 0.005)
    piece.tube(smooth([(x, -0.020, z - 0.080), (x, y - 0.006, z - 0.066), (x, y - 0.010, z), (x, y - 0.006, z + 0.066), (x, -0.020, z + 0.080)], 3),
               0.0125, BRASS, 8)
    # Two photos of the family.
    for x, z, turn, color in ((0.150, 0.475, 8, "D9A05A"), (0.560, 0.490, -6, "B9486F")):
        piece.box((x - 0.048, -0.0185, z - 0.058), (x + 0.048, -0.015, z + 0.058), BONE, 0.0, (0, turn, 0), shade=0.05)
        piece.box((x - 0.038, -0.0205, z - 0.036), (x + 0.038, -0.018, z + 0.048), "8FB3B8", 0.0, (0, turn, 0), shade=0.05)
        piece.ball((x, -0.0205, z), (0.022, 0.004, 0.024), color, 10, 6)
        piece.ball((x, -0.022, z + 0.052), (0.007, 0.006, 0.007), RED, 8, 5)
    return piece


if __name__ == "__main__":
    try:
        OUTPUT.mkdir(parents=True, exist_ok=True)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        cupboard().save("sm_veteran_cupboard")
        door().save("sm_veteran_door").location = HINGE
        bpy.ops.wm.save_as_mainfile(filepath=str(HERE / "sm_veteran_cupboard.blend"), compress=True)
    except Exception:
        import traceback

        traceback.print_exc()
        sys.exit(1)
