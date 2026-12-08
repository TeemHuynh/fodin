extends Area2D

## When true, climbing this object uses the hand-over-hand rope climbing animation ("climb_rope").
@export var is_rope: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("set_ladder_overlap"):
		body.set_ladder_overlap(self, true)


func _on_body_exited(body: Node2D) -> void:
	if body.has_method("set_ladder_overlap"):
		body.set_ladder_overlap(self, false)
