@tool
extends StaticBody2D

@export var platform_size: Vector2 = Vector2(300, 20):
	set(value):
		platform_size = value
		_sync_size()

@export var platform_color: Color = Color("#8b5a2b"):
	set(value):
		platform_color = value
		_sync_size()


func _ready() -> void:
	_sync_size()


func _sync_size() -> void:
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	var rect := get_node_or_null("ColorRect") as ColorRect

	if col and col.shape is RectangleShape2D:
		# Duplicate shape so resizing one platform doesn't resize all others
		if not col.shape.resource_local_to_scene:
			col.shape = col.shape.duplicate()
			col.shape.resource_local_to_scene = true
		col.shape.size = platform_size

	if rect:
		rect.size = platform_size
		rect.position = -platform_size / 2.0
		rect.color = platform_color
