extends CharacterBody3D
## Protótipo FPS mobile com coleta de cura e colete balístico.

const SPEED := 5.5
const JUMP_VELOCITY := 4.5
const SYNC_RATE := 0.06
const SHOT_RANGE := 35.0
const SHOT_DAMAGE := 25
const SHOT_COOLDOWN_MS := 350
const HEAL_AMOUNT := 35
const ARMOR_AMOUNT := 50
const LOOK_SENSITIVITY := 0.004

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var sync_clock := 0.0
var remote_target := Vector3.ZERO
var camera: Camera3D
var health := 100
var armor := 0
var last_shot_msec := 0
var look_pitch := 0.0
var vitals_label: Label

func _ready() -> void:
	add_to_group("players")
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
	body_mesh.name = "BodyMesh"
	add_child(body_mesh)

	var collision := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.38
	capsule_shape.height = 1.7
	collision.shape = capsule_shape
	collision.position.y = 0.85
	add_child(collision)

	var health_text := Label3D.new()
	health_text.name = "HealthText"
	health_text.text = "100 HP"
	health_text.position = Vector3(0, 2.0, 0)
	health_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	health_text.font_size = 32
	add_child(health_text)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.position = Vector3(0, 1.58, 0)
	camera.current = true
	camera.fov = 85.0
	add_child(camera)
	(get_node("BodyMesh") as MeshInstance3D).visible = false
	(get_node("HealthText") as Label3D).visible = false

func _build_touch_controls() -> void:
	var layer := CanvasLayer.new()
	layer.name = "TouchControls"
	add_child(layer)
	var ui := Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(ui)

	vitals_label = Label.new()
	vitals_label.position = Vector2(18, 42)
	vitals_label.add_theme_font_size_override("font_size", 20)
	ui.add_child(vitals_label)
	_update_vitals()

	_make_hold_button(ui, "◀", "move_left", 24, -104, false)
	_make_hold_button(ui, "▶", "move_right", 168, -104, false)
	_make_hold_button(ui, "▲", "move_forward", 96, -176, false)
	_make_hold_button(ui, "▼", "move_back", 96, -104, false)
	_make_hold_button(ui, "PULAR", "ui_accept", -104, -104, true)
	_make_action_button(ui, "ATIRAR", -112, -184, _fire_weapon)
	_make_action_button(ui, "PEGAR", -112, -108, _try_pickup)

func _make_action_button(parent: Control, caption: String, x: float, y: float, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(88, 64)
	button.anchor_left = 1.0
	button.anchor_top = 1.0
	button.anchor_right = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = x
	button.offset_top = y
	button.offset_right = x + 88
	button.offset_bottom = y + 64
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	parent.add_child(button)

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

func _input(event: InputEvent) -> void:
	if not is_multiplayer_authority() or camera == null:
		return
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.position.x > get_viewport().get_visible_rect().size.x * 0.38:
			_rotate_view(drag.relative)
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_view((event as InputEventMouseMotion).relative)

func _rotate_view(relative: Vector2) -> void:
	rotate_y(-relative.x * LOOK_SENSITIVITY)
	look_pitch = clampf(look_pitch - relative.y * LOOK_SENSITIVITY, deg_to_rad(-75), deg_to_rad(75))
	camera.rotation.x = look_pitch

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
	var direction := (global_transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction.length() > 0.0:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED * delta * 4.0)
		velocity.z = move_toward(velocity.z, 0, SPEED * delta * 4.0)
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("ui_accept"):
		velocity.y = JUMP_VELOCITY
	move_and_slide()

func _fire_weapon() -> void:
	if health <= 0 or camera == null:
		return
	var direction := -camera.global_transform.basis.z.normalized()
	if multiplayer.is_server():
		_server_process_shot(direction, multiplayer.get_unique_id())
	else:
		_request_shot.rpc_id(1, direction)

@rpc("any_peer", "call_remote", "reliable")
func _request_shot(direction: Vector3) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id != get_multiplayer_authority():
		return
	_server_process_shot(direction, sender_id)

func _server_process_shot(direction: Vector3, shooter_id: int) -> void:
	var now := Time.get_ticks_msec()
	if now - last_shot_msec < SHOT_COOLDOWN_MS or health <= 0:
		return
	if direction.length_squared() < 0.9 or direction.length_squared() > 1.1:
		return
	last_shot_msec = now
	var origin := global_position + Vector3(0, 1.58, 0)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction.normalized() * SHOT_RANGE)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var target := hit.get("collider") as Node
	if target == null or not target.is_in_group("players") or target == self:
		return
	if target.has_method("_receive_server_damage"):
		target._receive_server_damage(SHOT_DAMAGE, shooter_id)

func _receive_server_damage(amount: int, attacker_id: int) -> void:
	if not multiplayer.is_server() or health <= 0:
		return
	var absorbed := mini(armor, amount)
	armor -= absorbed
	health = maxi(health - (amount - absorbed), 0)
	_update_vitals()
	_sync_vitals.rpc(health, armor)
	if health == 0:
		print("[LIGHT WARS AR] Jogador %s eliminado por %s" % [name, attacker_id])

func _apply_loot(kind: String) -> bool:
	if not multiplayer.is_server() or health <= 0:
		return false
	if kind == "heal":
		if health >= 100:
			return false
		health = mini(health + HEAL_AMOUNT, 100)
	elif kind == "armor":
		if armor >= 100:
			return false
		armor = mini(armor + ARMOR_AMOUNT, 100)
	else:
		return false
	_update_vitals()
	_sync_vitals.rpc(health, armor)
	return true

@rpc("any_peer", "call_remote", "reliable")
func _sync_vitals(new_health: int, new_armor: int) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	health = clampi(new_health, 0, 100)
	armor = clampi(new_armor, 0, 100)
	_update_vitals()

func _update_vitals() -> void:
	var label := get_node_or_null("HealthText") as Label3D
	if label != null:
		label.text = "%d HP" % health
		label.visible = health > 0
	if vitals_label != null:
		vitals_label.text = "VIDA %d   COLETE %d" % [health, armor]
	visible = health > 0
	var body := get_node_or_null("BodyMesh") as MeshInstance3D
	if body != null:
		body.visible = health > 0 and not is_multiplayer_authority()
	if label != null:
		label.visible = health > 0 and not is_multiplayer_authority()

func _try_pickup() -> void:
	if camera == null:
		return
	var origin := camera.global_position
	var end := origin + (-camera.global_transform.basis.z * 3.0)
	var query := PhysicsRayQueryParameters3D.create(origin, end)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var pickup := hit.get("collider") as Node
	if pickup == null or not pickup.is_in_group("loot"):
		return
	var main := get_tree().current_scene
	if main != null and main.has_method("_request_pickup"):
		main._request_pickup(str(pickup.name))

@rpc("authority", "call_remote", "unreliable")
func _sync_state(pos: Vector3, yaw: float) -> void:
	remote_target = pos
	rotation.y = yaw
	if multiplayer.is_server():
		global_position = pos
