"""Build the objects of the tasks and export them for the game.

    blender --background --factory-startup --python art_source/kitchen/build_task_objects.py

They are made like the furniture, with the same texture, but in metres: their origin is the one
of the node of the scene that shows them. Their front looks to +Z in the game, -Y here.
"""

import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix

sys.path.insert(0, str(Path(__file__).resolve().parent))
from piece import (  # noqa: E402
    BLACK, BLUE, CREAM, DARK, EARTH, GOLD, GREY, ORANGE, RED, STEEL, WHITE, Piece,
)


def across(piece: Piece, center, radius: float, length: float, color, axis: str = "Y", sides: int = 16) -> None:
    """A cylinder that is lying along an axis."""
    part = bmesh.new()
    bmesh.ops.create_cone(part, cap_ends=True, segments=sides, radius1=radius, radius2=radius, depth=length)
    turn = Matrix.Rotation(math.pi / 2, 4, "X" if axis == "Y" else "Y")
    piece.add(part, Matrix.Translation(center) @ turn, color)


def stripes(piece: Piece, x0: float, x1: float, y: float, z: float, height: float) -> None:
    """Black over yellow: something that is dangerous."""
    piece.box((x0, y - 0.004, z), (x1, y + 0.01, z + height), GOLD, 0.0)
    width = height
    count = int((x1 - x0) / width / 2)
    for index in range(count):
        x = x0 + (index * 2 + 0.5) * width
        piece.box((x, y - 0.008, z), (x + width, y, z + height), BLACK, 0.0)


def fuse() -> None:
    piece = Piece("kitchen")
    piece.tube((0, 0, 0.05), 0.058, 0.058, 0.22, GOLD, 20)
    piece.tube((0, 0, 0.1), 0.062, 0.062, 0.1, CREAM, 20)
    for z in (0.0, 0.25):
        piece.tube((0, 0, z), 0.075, 0.075, 0.07, STEEL, 20)
        piece.tube((0, 0, z + 0.025), 0.079, 0.079, 0.02, GREY, 20)
    piece.save("sm_fuse", fits=False)


def fuse_panel() -> None:
    piece = Piece("kitchen")
    back, front = 0.54, 0.36
    piece.box((-0.35, 0.46, 0.55), (0.35, back, 1.45), DARK, 0.01)
    for low, high in (((-0.35, 0.55), (-0.24, 1.45)), ((0.24, 0.55), (0.35, 1.45)), ((-0.35, 0.55), (0.35, 0.68)), ((-0.35, 1.22), (0.35, 1.45))):
        piece.box((low[0], front, low[1]), (high[0], back, high[1]), GREY, 0.015)
    for z in (0.77, 1.1):
        for x in (-0.09, 0.055):
            piece.box((x, 0.38, z), (x + 0.035, 0.47, z + 0.05), GOLD, 0.008)
        piece.box((-0.12, 0.445, z - 0.02), (0.12, 0.47, z + 0.07), STEEL, 0.008)
    # The door, open to a side.
    piece.box((-0.4, front - 0.02, 0.57), (-0.36, front + 0.16, 1.43), GREY, 0.01)
    stripes(piece, -0.22, 0.22, front - 0.004, 0.58, 0.06)
    for x in (-0.2, 0.2):
        across(piece, (x, front, 1.33), 0.025, 0.03, STEEL)
    piece.save("sm_fuse_panel", fits=False)


def grate() -> None:
    piece = Piece("kitchen")
    piece.box((-0.65, 0.42, 0.2), (0.65, 0.46, 1.8), BLACK, 0.0)
    for low, high in (((-0.72, 0.06), (0.72, 0.21)), ((-0.72, 1.79), (0.72, 1.94)), ((-0.72, 0.06), (-0.6, 1.94)), ((0.6, 0.06), (0.72, 1.94))):
        piece.box((low[0], 0.29, low[1]), (high[0], 0.46, high[1]), STEEL, 0.02)
    for x in (-0.66, 0.66):
        for z in (0.14, 1.0, 1.86):
            across(piece, (x, 0.285, z), 0.03, 0.03, GREY, sides=8)
    piece.save("sm_grate", fits=False)
    bar = Piece("kitchen")
    bar.tube((0, 0, -0.8), 0.04, 0.04, 1.6, ORANGE, 12)
    for z in (-0.78, -0.03, 0.7):
        bar.tube((0, 0, z), 0.055, 0.055, 0.07, EARTH, 12)
    bar.save("sm_grate_bar", fits=False)


def lift() -> None:
    piece = Piece("kitchen")
    piece.box((-0.35, 0.31, 0.6), (0.35, 0.46, 1.3), BLUE, 0.03)
    across(piece, (0.0, 0.3, 0.98), 0.24, 0.05, STEEL, sides=24)
    across(piece, (0.0, 0.275, 0.98), 0.17, 0.05, DARK, sides=24)
    across(piece, (0.0, 0.25, 0.98), 0.05, 0.08, GOLD, sides=12)
    for index in range(10):
        angle = index * math.tau / 10
        x, z = math.cos(angle) * 0.25, math.sin(angle) * 0.25
        piece.box((x - 0.035, 0.278, 0.98 + z - 0.035), (x + 0.035, 0.32, 0.98 + z + 0.035), STEEL, 0.008)
    stripes(piece, -0.3, 0.3, 0.31, 0.62, 0.06)
    for x in (-0.28, 0.25):
        piece.tube((x, 0.4, 1.3), 0.018, 0.018, 1.15, DARK, 8)
    piece.save("sm_lift_mechanism", fits=False)
    # Its origin is on the floor, a metre behind.
    bars = Piece("kitchen")
    for index in range(6):
        bars.tube((-0.75 + index * 0.3, -1.0, 0.0), 0.03, 0.03, 2.4, GOLD, 10)
    for z in (0.06, 1.17, 2.27):
        bars.box((-0.79, -1.035, z), (0.79, -0.965, z + 0.08), GOLD if z != 1.17 else DARK, 0.012)
    bars.save("sm_lift_bars", fits=False)


def lever() -> None:
    piece = Piece("kitchen")
    piece.box((-0.18, 0.33, 0.6), (0.18, 0.46, 1.3), BLUE, 0.03)
    piece.box((-0.045, 0.32, 0.7), (0.045, 0.34, 1.2), BLACK, 0.0)
    for z in (0.65, 1.25):
        for x in (-0.13, 0.13):
            across(piece, (x, 0.325, z), 0.018, 0.02, STEEL, sides=8)
    across(piece, (0.0, 0.33, 0.95), 0.05, 0.16, STEEL, axis="X")
    piece.save("sm_lift_lever", fits=False)
    handle = Piece("kitchen")
    across(handle, (0, -0.18, 0), 0.026, 0.36, STEEL)
    handle.ball((0, -0.38, 0), (0.13, 0.13, 0.13), RED)
    handle.save("sm_lift_handle", fits=False)


def switch() -> None:
    piece = Piece("kitchen")
    piece.box((-0.225, 0.34, 0.7), (0.225, 0.46, 1.3), GOLD, 0.03)
    stripes(piece, -0.18, 0.18, 0.34, 0.71, 0.05)
    across(piece, (0, 0.335, 0.92), 0.165, 0.04, GREY, sides=24)
    across(piece, (0, 0.335, 1.2), 0.08, 0.03, DARK, sides=16)
    piece.save("sm_switch", fits=False)
    button = Piece("kitchen")
    button.tube((0, 0, -0.06), 0.13, 0.13, 0.08, RED, 24)
    button.tube((0, 0, 0.02), 0.13, 0.095, 0.045, RED, 24)
    button.save("sm_switch_button", fits=False)


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    fuse()
    fuse_panel()
    grate()
    lift()
    lever()
    switch()
