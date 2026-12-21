extends CharacterBody3D
## Mobile-first player controller with on-screen hold controls.

const SPEED := 5.5
const JUMP_VELOCITY := 4.5
const SYNC_RATE := 0.06

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var sync_clock := 0.0
var remote_target := Vector3.ZERO

func _ready() -> void:
	_build_visual()
	remote_target = global_position
	if is_multiplayer_authority():
		_build_camera()
		_build_touch_controls()

func _build_visual() -> void:
	var body_mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.38
	capsule.height = 1.7
	body_mesh.mesh = capsule
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.0, 0.65, 1.0) if int(name) % 2 == 1 else Color(1.0, 0.25, 0.3)
	material.emission_enabled = true
	material.emission = material.albedo_color
	body_mesh.material_override = material
	body_mesh.position.y = 0.85
	add_child(body_mesh)
	var collision := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.38
	capsule_shape.height = 1.7
	collision.shape = capsule_shape
	collision.position.y = 0.85
	add_child(collision)

func _build_camera() -> void:
	var camera := Camera3D.new()
	camera.position = Vector3(0, 2.3, 5.5)
	camera.rotation_degrees.x = -15
	camera.current = true
	add_child(camera)

func _build_touch_controls() -> void:
	var layer := CanvasLayer.new()
	layer.name = "TouchControls"
	add_child(layer)
	var ui := Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(ui)
	_make_hold_button(ui, "◀", "move_left", 24, -104, false)
	_make_hold_button(ui, "▶", "move_right", 168, -104, false)
	_make_hold_button(ui, "▲", "move_forward", 96, -176, false)
	_make_hold_button(ui, "▼", "move_back", 96, -104, false)
	_make_hold_button(ui, "PULAR", "ui_accept", -104, -104, true)

func _make_hold_button(parent: Control, caption: String, action: String, x: float, y: float, right_side: bool) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(68, 68)
	button.focus_mode = Control.FOCUS_NONE
	if right_side:
		button.anchor_left = 1.0
		button.anchor_top = 1.0
		button.anchor_right = 1.0
		button.anchor_bottom = 1.0
		button.offset_left = x
		button.offset_top = y
		button.offset_right = x + 76
		button.offset_bottom = y + 68
	else:
		button.anchor_top = 1.0
		button.anchor_bottom = 1.0
		button.offset_left = x
		button.offset_top = y
		button.offset_right = x + 68
		button.offset_bottom = y + 68
	parent.add_child(button)
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	button.tree_exiting.connect(func(): Input.action_release(action))

func _physics_process(delta: float) -> void:
	if is_multiplayer_authority():
		_move_local(delta)
		sync_clock += delta
		if sync_clock >= SYNC_RATE:
			sync_clock = 0.0
			_sync_state.rpc(global_position, rotation.y)
	else:
		global_position = global_position.lerp(remote_target, min(delta * 12.0, 1.0))

func _move_local(delta: float) -> void:
	var input_dir := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	).normalized()
	var direction := Vector3(input_dir.x, 0, input_dir.y)
	if direction.length() > 0.0:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 9.0)
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED * delta * 4.0)
		velocity.z = move_toward(velocity.z, 0, SPEED * delta * 4.0)
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("ui_accept"):
		velocity.y = JUMP_VELOCITY
	move_and_slide()

@rpc("authority", "call_remote", "unreliable")
func _sync_state(pos: Vector3, yaw: float) -> void:
	remote_target = pos
	rotation.y = yaw
