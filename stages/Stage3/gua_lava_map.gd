extends Node2D
## Arena gua lava Stage 3. Menganimasikan dekorasi BeyonderBoy (7 frame, selang 128 px)
## dan membuat laut serta kolam lava berdenyut pelan. Tile lava sendiri beranimasi lewat TileSet.

const FRAME_STEP := 128.0
const FRAMES := 7

@export var obstacles: Array[Rect2] = [] ## Area gunung/kolam yang tidak bisa diinjak (dipakai LavaField).
@export var anim_fps := 6.0

var _decor: Array[Sprite2D] = []
var _base_x: Dictionary = {}
var _t := 0.0

func _ready() -> void:
	for node in find_children("*", "Sprite2D", true, false):
		var sprite := node as Sprite2D
		if sprite.region_enabled and sprite.texture and sprite.texture.resource_path.ends_with("beyonderboy_lava.png"):
			_decor.append(sprite)
			_base_x[sprite] = sprite.region_rect.position.x

func _process(delta: float) -> void:
	_t += delta
	var frame := int(_t * anim_fps) % FRAMES
	for sprite in _decor:
		var region := sprite.region_rect
		region.position.x = _base_x[sprite] + frame * FRAME_STEP
		sprite.region_rect = region
	var glow := Color.WHITE.lerp(Color(1.3, 1.08, 0.9), 0.5 + 0.5 * sin(_t * 2.0))
	$LautLava.modulate = glow * 0.75
	$KolamLava.modulate = glow
