extends CharacterBody2D

@export var move_speed: float = 280.0
@export var jump_velocity: float = -520.0

@onready var camera: Camera2D = $Camera2D
@onready var sprite: Sprite2D = $Sprite2D

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")


func _enter_tree() -> void:
	# The server names each spawned player after its peer ID
	if name.is_valid_int():
		set_multiplayer_authority(name.to_int())


func _ready() -> void:
	camera.enabled = is_multiplayer_authority()
	if is_multiplayer_authority():
		camera.make_current()
	else:
		set_physics_process(false)


func _physics_process(delta: float) -> void:
	# Apply 2D gravity
	if not is_on_floor():
		velocity.y += gravity * delta

	# Jump or drop through one-way platforms (Down + Space)
	if is_on_floor() and Input.is_action_just_pressed("ui_accept"):
		if Input.is_action_pressed("ui_down"):
			position.y += 2.0  # Nudge past one-way platform collision
		else:
			velocity.y = jump_velocity

	# Left / Right movement (Arrow keys by default)
	var direction: float = Input.get_axis("ui_left", "ui_right")
	if direction != 0.0:
		velocity.x = direction * move_speed
		sprite.flip_h = direction < 0.0
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed)

	move_and_slide()
