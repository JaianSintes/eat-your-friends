import unittest

import bake_light


class BakedMeshes(unittest.TestCase):
    def test_it_reads_how_many_have_light(self) -> None:
        self.assertEqual(bake_light.baked_meshes("Godot\nBAKE_DONE 206 meshes\n"), 206)

    def test_without_the_last_line_it_did_not_finish(self) -> None:
        self.assertEqual(bake_light.baked_meshes("Done baking lightmaps in 00:00:11.61."), 0)


if __name__ == "__main__":
    unittest.main()
