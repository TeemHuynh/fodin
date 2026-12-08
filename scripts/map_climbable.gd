@tool
extends Area2D

## Editor-friendly hanging Cave Rope or Wooden Mine Ladder!
## Position the node's origin (y = 0) right at the TOP edge of the upper platform.
## Set climb_height ~38-45px SHORTER than the drop to the floor below so it hangs naturally!

const TEX_LADDER = preload("res://sprites/payon_ant/ladder_payon.png")
const TEX_ROPE = preload("res://sprites/payon_ant/rope_payon.png")

@export var is_rope: bool = true:
	set(v):
		is_rope = v
		_rebuild()

@export_range(48.0, 600.0, 4.0) var climb_height: float = 124.0:
	set(v):
		climb_height = maxf(48.0, v)
		_rebuild()

@export_range(0.5, 3.0, 0.05) var visual_scale: float = 1.5:
	set(v):
		visual_scale = maxf(0.5, v)
		_rebuild()


func _ready() -> void:
	_rebuild()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)


func get_climb_top_y() -> float:
	return global_position.y - 6.0


func get_climb_bottom_y() -> float:
	return global_position.y + climb_height


func _rebuild() -> void:
	if not is_node_ready():
		return
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	var spr := get_node_or_null("Sprite2D") as Sprite2D
	if not col or not spr:
		return

	var tex: Texture2D = TEX_ROPE if is_rope else TEX_LADDER
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	spr.region_enabled = true
	spr.region_rect = Rect2(0.0, 0.0, float(tex.get_width()), climb_height / visual_scale)
	spr.scale = Vector2(visual_scale, visual_scale)
	spr.position = Vector2(0.0, climb_height * 0.5)

	var shape := RectangleShape2D.new()
	shape.size = Vector2(22.0 if is_rope else 28.0, climb_height + 12.0)
	col.shape = shape
	col.position = Vector2(0.0, climb_height * 0.5 - 4.0)


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("set_ladder_overlap"):
		body.set_ladder_overlap(self, true)


func _on_body_exited(body: Node2D) -> void:
	if body.has_method("set_ladder_overlap"):
		body.set_ladder_overlap(self, false)
