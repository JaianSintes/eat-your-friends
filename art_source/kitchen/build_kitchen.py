"""Prepare the furniture of the kitchen, that comes from a pack, for the game.

    blender --background --factory-startup --python art_source/kitchen/build_kitchen.py -- <pack>

`<pack>` is the folder `Assets/gltf` of KayKit Restaurant Bits (CC0), that is not in the
repository.

Each piece fills a box of one metre with the origin in the centre of its base, and its front
looks to +Z in the game. `LevelBlock` gives it its size. Only what is thin, like a tap, can be out
of the box.
"""

import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

OUTPUT = Path(__file__).resolve().parents[2] / "assets" / "art" / "restaurant_bits"
PACK = Path(sys.argv[sys.argv.index("--") + 1])


class Piece:
    """Gathers meshes of the pack. Blender axes: Z up, and the front is -Y."""

    def __init__(self) -> None:
        self.mesh = bmesh.new()
        self.mesh.loops.layers.uv.new("UVMap")

    def pack(self, name: str, matrix: Matrix = Matrix()) -> None:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(PACK / f"{name}.gltf"))
        for thing in [o for o in bpy.data.objects if o not in before]:
            if thing.type == "MESH":
                part = thing.data.copy()
                part.transform(matrix @ thing.matrix_world)
                self.mesh.from_mesh(part)
            bpy.data.objects.remove(thing)

    def bounds(self) -> tuple[Vector, Vector]:
        points = [v.co for v in self.mesh.verts]
        return (
            Vector([min(p[i] for p in points) for i in range(3)]),
            Vector([max(p[i] for p in points) for i in range(3)]),
        )

    def save(self, name: str, top: float = 0.0) -> None:
        """Leaves it in its box. `top` is where the box ends, if something goes out."""
        low, high = self.bounds()
        top = top or high.z
        size = Vector((high.x - low.x, high.y - low.y, top - low.z))
        middle = Vector(((high.x + low.x) / 2, (high.y + low.y) / 2, low.z))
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
            filepath=str(OUTPUT / f"{name}.glb"), use_selection=True, export_apply=True, export_animations=False
        )
        print(f"PIECE {name}: {sum(len(p.vertices) - 2 for p in mesh.polygons)} triangles")
        bpy.data.objects.remove(thing)


def pack_piece(name: str, model: str, top: float = 0.0, shrink: float = 1.0) -> None:
    """A model of the pack as it is. What is over `top` shrinks so much."""
    piece = Piece()
    piece.pack(model)
    if top:
        for vertex in piece.mesh.verts:
            if vertex.co.z > top:
                vertex.co.z = top + (vertex.co.z - top) * shrink
    piece.save(name, top)


def crate() -> None:
    """Two of them, with a lid."""
    piece = Piece()
    piece.pack("crate")
    piece.pack("crate", Matrix.Translation((0, 0, 0.8)))
    piece.pack("crate_lid", Matrix.Translation((0, 0, 1.6)))
    piece.save("sm_crate")


bpy.ops.wm.read_factory_settings(use_empty=True)
if __name__ == "__main__":
    pack_piece("sm_counter", "kitchencounter_straight_A")
    pack_piece("sm_counter_drawers", "kitchencounter_straight_B")
    pack_piece("sm_sink", "kitchencounter_sink", 1.0, 0.28)
    pack_piece("sm_stove", "stove_multi")
    pack_piece("sm_stove_plate", "stove_single")
    pack_piece("sm_hood", "extractorhood")
    pack_piece("sm_cabinet", "kitchencabinet")
    pack_piece("sm_pan", "pan_A")
    pack_piece("sm_board", "cuttingboard")
    crate()
