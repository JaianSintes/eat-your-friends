"""Build the furniture of the kitchen and export it for the game.

    blender --background --factory-startup --python art_source/kitchen/build_kitchen.py -- <pack>

`<pack>` is the folder `Assets/gltf` of KayKit Restaurant Bits (CC0), that is not in the
repository. What the pack does not have is made here, with the colours of its texture.

Each piece fills a box of one metre with the origin in the centre of its base, and its front
looks to +Z in the game. `LevelBlock` gives it its size. Only what is thin, like a tap, can be out
of the box.
"""

import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from piece import (  # noqa: E402
    BLACK,
    BLUE,
    BROWN,
    CREAM,
    DARK,
    EARTH,
    GOLD,
    GREEN,
    GREY,
    ORANGE,
    Piece,
    RED,
    STEEL,
    STONE,
    TEAL,
    WHITE,
    WOOD,
)

PACK = Path(sys.argv[sys.argv.index("--") + 1])
# From the bottom shelf to the top one, two in each.
RACK_FOOD = ["crate_carrots", "crate_lettuce", "crate_tomatoes", "crate_cheese", "crate_potatoes", "crate_onions"]
RACK_BOXES = ["crate", "crate_potatoes", "crate_buns", "crate", "crate", "crate_onions"]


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


def place(x: float, y: float, z: float, scale=(1, 1, 1)) -> Matrix:
    return Matrix.Translation((x, y, z)) @ Matrix.Diagonal((*scale, 1))


def crate() -> None:
    """Two of them, with a lid."""
    piece = PackPiece()
    piece.pack("crate")
    piece.pack("crate", place(0, 0, 0.8))
    piece.pack("crate_lid", place(0, 0, 1.6))
    piece.save("sm_crate")


def rack(name: str, foods: list[str], frame) -> None:
    """Shelves with boxes of food, the same from both sides."""
    piece = PackPiece()
    width, depth, height = 1.75, 0.8, 2.2
    for x in (-width / 2, width / 2 - 0.07):
        for y in (-depth / 2, depth / 2 - 0.07):
            piece.box((x, y, 0), (x + 0.07, y + 0.07, height), frame, 0.01)
    levels = (0.06, 0.78, 1.48, 2.14)
    for level in levels:
        piece.box((-width / 2, -depth / 2, level), (width / 2, depth / 2, level + 0.06), frame, 0.01)
    for index, food in enumerate(foods):
        level = levels[index // 2] + 0.06
        side = -0.41 if index % 2 == 0 else 0.41
        piece.pack(food, place(side, -0.02, level, (0.37, 0.34, 0.56)))
    piece.save(name)


def locker() -> None:
    piece = Piece("kitchen")
    width, depth, height = 0.5, 0.7, 2.2
    front = -depth / 2 + 0.03
    piece.box((-width / 2, front, 0.08), (width / 2, depth / 2, height), TEAL, 0.02)
    piece.box((-width / 2 + 0.03, front + 0.05, 0), (width / 2 - 0.03, depth / 2 - 0.03, 0.09), DARK, 0.0)
    piece.box((-width / 2 + 0.035, front - 0.03, 0.14), (width / 2 - 0.035, front + 0.02, height - 0.06), TEAL, 0.015)
    for z in (1.72, 1.8, 1.88, 0.36, 0.44):
        piece.box((-0.12, front - 0.036, z), (0.12, front - 0.02, z + 0.03), DARK, 0.0)
    piece.box((0.12, front - 0.036, 1.08), (0.16, front - 0.02, 1.28), STEEL, 0.005)
    piece.box((-0.09, front - 0.036, 1.5), (0.09, front - 0.02, 1.6), CREAM, 0.0)
    piece.save("sm_locker")


def container() -> None:
    """A big one for rubbish, for the alley."""
    piece = Piece("kitchen")
    width, depth, height = 3.5, 1.8, 2.2
    piece.box((-width / 2 + 0.08, -depth / 2 + 0.08, 0.14), (width / 2 - 0.08, depth / 2 - 0.08, 1.95), GREEN, 0.05)
    for index in range(8):
        x = -width / 2 + 0.3 + index * (width - 0.6) / 7
        piece.box((x - 0.06, -depth / 2, 0.2), (x + 0.06, depth / 2, 1.85), GREEN, 0.03)
    piece.box((-width / 2, -depth / 2, 1.8), (width / 2, depth / 2, 1.95), GREEN, 0.04)
    for side in (-1, 1):
        x = side * width / 4
        piece.box((x - width / 4 + 0.04, -depth / 2 + 0.04, 1.95), (x + width / 4 - 0.04, depth / 2 - 0.04, 2.12), DARK, 0.05)
        piece.box((x - 0.35, -depth / 2 + 0.1, 2.1), (x + 0.35, -depth / 2 + 0.2, height), GREY, 0.02)
        piece.box((side * (width / 2 - 0.09) - 0.09, -0.35, 0.95), (side * (width / 2 - 0.09) + 0.09, 0.35, 1.15), GREY, 0.03)
        for y in (-0.6, 0.6):
            piece.tube((side * 1.4, y, 0), 0.12, 0.12, 0.15, BLACK, 12)
    piece.save("sm_container")


def rubbish_bin() -> None:
    piece = Piece("kitchen")
    piece.box((-0.3, -0.3, 0), (0.3, 0.3, 0.8), GREY, 0.06)
    for x in (-0.18, 0, 0.18):
        piece.box((x - 0.03, -0.32, 0.1), (x + 0.03, 0.32, 0.7), GREY, 0.02)
        piece.box((-0.32, x - 0.03, 0.1), (0.32, x + 0.03, 0.7), GREY, 0.02)
    piece.box((-0.33, -0.33, 0.72), (0.33, 0.33, 0.8), WHITE, 0.03)
    piece.box((-0.35, -0.35, 0.79), (0.35, 0.35, 0.92), GREEN, 0.05)
    piece.box((-0.25, -0.25, 0.9), (0.25, 0.25, 0.97), GREEN, 0.03)
    piece.box((-0.1, -0.035, 0.95), (0.1, 0.035, 1.0), DARK, 0.015)
    piece.save("sm_bin")


def rock() -> None:
    piece = Piece("kitchen")
    piece.ball((0, 0, 0.35), (0.8, 0.7, 0.8), STONE, 0.07, 2, 3)
    piece.ball((0.17, -0.12, 0.2), (0.42, 0.42, 0.5), STONE, 0.08, 2, 5)
    piece.ball((-0.2, 0.13, 0.17), (0.4, 0.4, 0.42), STONE, 0.08, 2, 8)
    for vertex in piece.mesh.verts:
        vertex.co.z = max(vertex.co.z, 0.0)
    piece.save("sm_rock")


def flower_pot() -> None:
    piece = Piece("kitchen")
    piece.tube((0, 0, 0), 0.22, 0.32, 0.36, ORANGE, 24)
    piece.tube((0, 0, 0.32), 0.35, 0.35, 0.09, ORANGE, 24)
    piece.tube((0, 0, 0.4), 0.3, 0.3, 0.02, EARTH, 24)
    chance = random.Random(4)
    for index in range(9):
        angle = index * 2.4
        far = 0.07 + 0.14 * (index % 3) / 2
        size = chance.uniform(0.2, 0.27)
        height = 0.68 - far * 0.55
        piece.ball((math.cos(angle) * far, math.sin(angle) * far, height), (size, size, size), GREEN, 0.05, 2, index)
    for angle in (0.6, 2.7, 4.6):
        piece.ball((math.cos(angle) * 0.2, math.sin(angle) * 0.2, 0.7), (0.09, 0.09, 0.07), RED, 0.0, 1)
    piece.save("sm_flower_pot")


def dining_table() -> None:
    """With a cloth to the floor: it is as solid as it looks."""
    piece = PackPiece()
    folds, half, height = 40, 0.7, 0.9
    part = bmesh.new()
    rings = []
    for level, spread, wave in ((0.03, 1.0, 0.022), (0.45, 0.975, 0.014), (height - 0.03, 0.95, 0.0), (height, 0.925, 0.0)):
        ring = []
        for index in range(folds * 4):
            side, along = divmod(index, folds)
            t = along / folds * 2 - 1
            ripple = 1.0 - wave * (1 + math.cos(along * math.tau / 5)) / half
            point = Vector((t, -1.0)) if side == 0 else Vector((1.0, t)) if side == 1 else Vector((-t, 1.0)) if side == 2 else Vector((-1.0, -t))
            ring.append(part.verts.new((point.x * half * spread * ripple, point.y * half * spread * ripple, level)))
        rings.append(ring)
    count = folds * 4
    for low, high in zip(rings, rings[1:]):
        for index in range(count):
            part.faces.new((low[index], low[(index + 1) % count], high[(index + 1) % count], high[index]))
    part.faces.new(rings[-1])
    piece.add(part, Matrix(), RED)
    piece.box((-0.5, -0.5, height - 0.01), (0.5, 0.5, height + 0.004), WHITE, 0.0)
    for x, y in ((0, -0.38), (0, 0.38)):
        piece.pack("plate", place(x, y, height, (0.3, 0.3, 0.2)))
    piece.save("sm_dining_table", height)


def desk() -> None:
    piece = Piece("kitchen")
    width, depth, height = 2.4, 1.1, 0.9
    piece.box((-width / 2, -depth / 2, height - 0.07), (width / 2, depth / 2, height), WOOD, 0.02)
    piece.box((-width / 2 + 0.05, -depth / 2 + 0.03, 0), (width / 2 - 0.05, depth / 2 - 0.05, height - 0.07), BROWN, 0.02)
    for side in (-1, 1):
        for index in range(3):
            z = 0.08 + index * 0.25
            piece.box((side * 0.75 - 0.36, -depth / 2 + 0.005, z), (side * 0.75 + 0.36, -depth / 2 + 0.05, z + 0.21), WOOD, 0.015)
            piece.box((side * 0.75 - 0.08, -depth / 2, z + 0.09), (side * 0.75 + 0.08, -depth / 2 + 0.03, z + 0.12), STEEL, 0.005)
    piece.save("sm_desk")


def locker_bench() -> None:
    piece = Piece("kitchen")
    piece.box((-1.2, -0.4, 0.78), (1.2, 0.4, 0.9), WOOD, 0.03)
    piece.box((-1.14, -0.34, 0.0), (1.14, 0.34, 0.8), TEAL, 0.02)
    for index in range(4):
        x = -0.855 + index * 0.57
        for side in (-1, 1):
            piece.box((x - 0.25, side * 0.36 - 0.02, 0.1), (x + 0.25, side * 0.36 + 0.02, 0.7), TEAL, 0.015)
            piece.box((x - 0.06, side * 0.375 - 0.015, 0.56), (x + 0.06, side * 0.375 + 0.015, 0.6), STEEL, 0.0)
    piece.save("sm_bench")


def door_frame(name: str, width: float, height: float, rim: float, color) -> None:
    """Around a hole of a wall of 0.3 m, a little out of it. In metres: the game does not scale it."""
    piece = Piece("kitchen")
    half, deep, inside = width / 2, 0.19, 0.015
    for side in (-1, 1):
        near, far = side * (half - inside), side * (half + rim)
        piece.box((min(near, far), -deep, 0), (max(near, far), deep, height + rim), color, 0.012)
    piece.box((-half - rim, -deep, height - inside), (half + rim, deep, height + rim), color, 0.012)
    piece.save(name, fits=False)


def lamp() -> None:
    """Hangs from the ceiling."""
    piece = Piece("kitchen")
    piece.tube((0, 0, 0.3), 0.012, 0.012, 0.15, DARK, 8)
    piece.tube((0, 0, 0.05), 0.34, 0.08, 0.24, GREEN, 24)
    piece.tube((0, 0, 0.29), 0.08, 0.05, 0.06, STEEL, 16)
    piece.ball((0, 0, 0.05), (0.18, 0.18, 0.18), CREAM, 0.0, 2)
    piece.save("sm_lamp")


def shutter() -> None:
    """The door of the way out."""
    piece = Piece("kitchen")
    for index in range(12):
        piece.box((-2.25, -0.07, index * 0.25), (2.25, 0.07, index * 0.25 + 0.235), GREEN, 0.03)
    piece.box((-2.25, -0.045, 0), (2.25, 0.045, 3), DARK, 0.0)
    piece.box((-2.25, -0.1, 0), (2.25, 0.1, 0.12), GOLD, 0.02)
    piece.box((-0.35, -0.1, 0.3), (0.35, 0.1, 0.38), STEEL, 0.02)
    piece.save("sm_shutter")


def picture() -> None:
    """A framed dish, for the walls."""
    piece = Piece("kitchen")
    piece.box((-0.5, -0.03, 0), (0.5, 0.03, 0.8), WOOD, 0.015)
    piece.box((-0.42, -0.036, 0.08), (0.42, 0.0, 0.72), CREAM, 0.0)
    turn = Matrix.Translation((0, -0.04, 0.4)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    for radius, height, color in ((0.26, 0.01, WHITE), (0.19, 0.014, BLUE), (0.12, 0.03, RED)):
        part = bmesh.new()
        bmesh.ops.create_cone(part, cap_ends=True, segments=24, radius1=radius, radius2=radius * 0.94, depth=height)
        piece.add(part, turn, color)
    piece.save("sm_picture")


def clock() -> None:
    piece = Piece("kitchen")
    turn = Matrix.Rotation(math.pi / 2, 4, "X")
    for radius, depth, color in ((0.3, 0.06, DARK), (0.26, 0.07, WHITE)):
        part = bmesh.new()
        bmesh.ops.create_cone(part, cap_ends=True, segments=28, radius1=radius, radius2=radius, depth=depth)
        piece.add(part, turn, color)
    piece.box((-0.012, -0.045, -0.02), (0.012, -0.035, 0.19), BLACK, 0.0)
    piece.box((-0.02, -0.045, -0.015), (0.13, -0.035, 0.015), RED, 0.0)
    piece.save("sm_clock")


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
    rack("sm_rack_food", RACK_FOOD, STEEL)
    rack("sm_rack_boxes", RACK_BOXES, BROWN)
    locker()
    container()
    rubbish_bin()
    rock()
    flower_pot()
    dining_table()
    desk()
    locker_bench()
    door_frame("sm_door_frame", 2.0, 2.5, 0.12, WOOD)
    door_frame("sm_door_frame_wide", 3.0, 2.5, 0.12, WOOD)
    door_frame("sm_gap_frame", 0.8, 0.8, 0.08, GOLD)
    lamp()
    shutter()
    picture()
    clock()
