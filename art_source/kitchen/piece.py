"""What the scripts of this folder share: a piece made of parts, with the colours of the texture
of the kitchen (`tex_kitchen.png`).
"""

import math
import random
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

ART = Path(__file__).resolve().parents[2] / "assets" / "art"
# The columns and the row of each colour in the texture: 8 columns, 4 rows from the top.
BLACK, DARK, GREY, STEEL, WHITE = (0, 0), (1, 0), (2, 0), (3, 0), (4, 0)
WOOD, BROWN, EARTH = (5, 0), (6, 0), (7, 0)
BLUE, RED, TEAL, PEACH, CREAM = (0, 1), (1, 1), (2, 1), (3, 1), (4, 1)
SAND, GOLD, STONE = (5, 1), (6, 1), (7, 1)
GREEN, ORANGE = (1, 2), (4, 2)


class Piece:
    """Gathers parts with the UV of the texture. Blender axes: Z up, and the front is -Y."""

    def __init__(self, folder: str) -> None:
        self.folder = ART / folder
        self.mesh = bmesh.new()
        self.mesh.loops.layers.uv.new("UVMap")

    def box(self, low, high, color, bevel: float = 0.02, turn: float = 0.0) -> None:
        low, high = Vector(low), Vector(high)
        part = bmesh.new()
        bmesh.ops.create_cube(part, size=1.0)
        size, center = high - low, (high + low) / 2
        bmesh.ops.scale(part, vec=size, verts=part.verts)
        bevel = min(bevel, min(size) * 0.45)
        if bevel > 0.0:
            bmesh.ops.bevel(part, geom=part.edges[:], offset=bevel, segments=2, affect="EDGES", profile=0.5)
        self.add(part, Matrix.Translation(center) @ Matrix.Rotation(turn, 4, "Z"), color)

    def tube(self, base, radius_low, radius_high, height, color, sides: int = 20, squeeze=1.0) -> None:
        part = bmesh.new()
        bmesh.ops.create_cone(
            part, cap_ends=True, segments=sides, radius1=radius_low, radius2=radius_high, depth=height
        )
        place = Matrix.Translation(Vector(base) + Vector((0, 0, height / 2)))
        self.add(part, place @ Matrix.Diagonal((1, squeeze, 1, 1)), color)

    def ball(self, center, size, color, roughness: float = 0.0, detail: int = 2, seed: int = 0) -> None:
        part = bmesh.new()
        bmesh.ops.create_icosphere(part, subdivisions=detail, radius=0.5)
        chance = random.Random(seed)
        for vertex in part.verts:
            vertex.co *= 1.0 + chance.uniform(-roughness, roughness)
        self.add(part, Matrix.Translation(Vector(center)) @ Matrix.Diagonal((*size, 1)), color)

    def add(self, part, matrix: Matrix, color) -> None:
        """`color` goes from its light end at the top of the part to its dark end at the bottom."""
        uv = part.loops.layers.uv.new("UVMap")
        part.transform(matrix)
        heights = [v.co.z for v in part.verts]
        low, tall = min(heights), max(max(heights) - min(heights), 0.001)
        column, row = color
        for face in part.faces:
            for loop in face.loops:
                down = 0.12 + 0.6 * (1.0 - (loop.vert.co.z - low) / tall)
                loop[uv].uv = ((column + 0.5) / 8, 1.0 - (row + down) / 4)
        mesh = bpy.data.meshes.new("part")
        part.to_mesh(mesh)
        part.free()
        self.mesh.from_mesh(mesh)

    def bounds(self) -> tuple[Vector, Vector]:
        points = [v.co for v in self.mesh.verts]
        return (
            Vector([min(p[i] for p in points) for i in range(3)]),
            Vector([max(p[i] for p in points) for i in range(3)]),
        )

    def save(self, name: str, top: float = 0.0, fits: bool = True) -> None:
        """Leaves it in its box, if it `fits`. `top` is where the box ends, if something goes out."""
        low, high = self.bounds()
        top = top or high.z
        size = Vector((high.x - low.x, high.y - low.y, top - low.z))
        middle = Vector(((high.x + low.x) / 2, (high.y + low.y) / 2, low.z))
        if fits:
            self.mesh.transform(Matrix.Diagonal((*(1 / s for s in size), 1)) @ Matrix.Translation(-middle))
        # Round where the angle is small, with hard edges in the rest.
        bmesh.ops.remove_doubles(self.mesh, verts=self.mesh.verts, dist=0.0001)
        for face in self.mesh.faces:
            face.material_index = 0
            face.smooth = True
        for edge in self.mesh.edges:
            edge.smooth = edge.calc_face_angle(math.pi) < math.radians(40)
        mesh = bpy.data.meshes.new(name)
        self.mesh.to_mesh(mesh)
        self.mesh.free()
        mesh.materials.clear()
        mesh.materials.append(bpy.data.materials.get("kitchen") or bpy.data.materials.new("kitchen"))
        thing = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(thing)
        bpy.ops.object.select_all(action="DESELECT")
        thing.select_set(True)
        bpy.context.view_layer.objects.active = thing
        bpy.ops.export_scene.gltf(
            filepath=str(self.folder / f"{name}.glb"), use_selection=True, export_apply=True, export_animations=False
        )
        print(f"PIECE {name}: {sum(len(p.vertices) - 2 for p in mesh.polygons)} triangles")
        bpy.data.objects.remove(thing)
