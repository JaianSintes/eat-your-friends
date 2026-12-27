"""Prepare the furniture of the kitchen, that comes from a pack, for the game.

    blender --background --factory-startup --python art_source/kitchen/build_kitchen.py -- <pack>

`<pack>` is the folder `Assets/gltf` of KayKit Restaurant Bits (CC0), that is not in the
repository.

Each piece fills a box of one metre with the origin in the centre of its base, and its front
looks to +Z in the game. `LevelBlock` gives it its size. Only what is thin, like a tap, can be out
of the box.
"""

import sys
from pathlib import Path

import bpy
from mathutils import Matrix

sys.path.insert(0, str(Path(__file__).resolve().parent))
from piece import Piece  # noqa: E402

PACK = Path(sys.argv[sys.argv.index("--") + 1])


class PackPiece(Piece):
    """Gathers meshes of the pack."""

    def __init__(self) -> None:
        super().__init__("restaurant_bits")

    def pack(self, name: str, matrix: Matrix = Matrix()) -> None:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(PACK / f"{name}.gltf"))
        for thing in [o for o in bpy.data.objects if o not in before]:
            if thing.type == "MESH":
                part = thing.data.copy()
                part.transform(matrix @ thing.matrix_world)
                self.mesh.from_mesh(part)
            bpy.data.objects.remove(thing)


def pack_piece(name: str, model: str, top: float = 0.0, shrink: float = 1.0) -> None:
    """A model of the pack as it is. What is over `top` shrinks so much."""
    piece = PackPiece()
    piece.pack(model)
    if top:
        for vertex in piece.mesh.verts:
            if vertex.co.z > top:
                vertex.co.z = top + (vertex.co.z - top) * shrink
    piece.save(name, top)


def crate() -> None:
    """Two of them, with a lid."""
    piece = PackPiece()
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
