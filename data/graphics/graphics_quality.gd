class_name GraphicsQuality
extends Resource
## One of the three qualities of the picture (TECH_SPEC §11.2). The outline is in all of them.

## Share of the resolution of the window that is drawn.
@export_range(0.25, 1.0) var render_scale: float = 1.0
@export var msaa: Viewport.MSAA = Viewport.MSAA_4X
@export var has_flashlight_shadow: bool = true
## Side of the picture with the shadows of the lamps and flashlights, in pixels.
@export var shadow_size: int = 4096


func apply_to(viewport: Viewport) -> void:
	viewport.scaling_3d_scale = render_scale
	viewport.msaa_3d = msaa
	viewport.positional_shadow_atlas_size = shadow_size
