extends Node3D

const PLAYER_SCENE := preload("res://scenes/Player.tscn")
const PORT := 2456
const MAX_PLAYERS := 8
var peer: ENetMultiplayerPeer
var players_root: Node3D
var menu: Control
var status_label: Label
var ip_input: LineEdit

func _ready() -> void:
	_build_arena()
	_build_menu()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func _build_arena() -> void:
	var world := Node3D.new()
	world.name = "World"
	add_child(world)
	players_root = Node3D.new()
	players_root.name = "Players"
	world.add_child(players_root)
	var floor_body := StaticBody3D.new()
	world.add_child(floor_body)
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(24, 24)
	mesh.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.025, 0.055, 0.12)
	mat.metallic = 0.3
	mesh.material_override = mat
	floor_body.add_child(mesh)
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(24, 0.2, 24)
	floor_collision.shape = floor_shape
	floor_collision.position.y = -0.1
	floor_body.add_child(floor_collision)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 1.3
	world.add_child(sun)
	for i in range(8):
		var obstacle := StaticBody3D.new()
		obstacle.position = Vector3(cos(i * TAU / 8.0) * 6.0, 0.8, sin(i * TAU / 8.0) * 6.0)
		world.add_child(obstacle)
		var block_mesh := MeshInstance3D.new()
		var cube := BoxMesh.new()
		cube.size = Vector3(1.5, 1.6, 1.5)
		block_mesh.mesh = cube
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(0.04, 0.25, 0.42)
		glow.emission_enabled = true
		glow.emission = Color(0.0, 0.25, 0.65)
		block_mesh.material_override = glow
		obstacle.add_child(block_mesh)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = cube.size
		collision.shape = shape
		obstacle.add_child(collision)

func _build_menu() -> void:
	menu = Control.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(menu)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-210, -175)
	panel.size = Vector2(420, 350)
	menu.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	var title := Label.new()
	title.text = "LIGHT WARS AR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	col.add_child(title)
	var host_button := Button.new()
	host_button.text = "CRIAR SALA (HOST)"
	host_button.custom_minimum_size.y = 48
	host_button.pressed.connect(_host_game)
	col.add_child(host_button)
	ip_input = LineEdit.new()
	ip_input.placeholder_text = "IP do host"
	ip_input.text = "127.0.0.1"
	col.add_child(ip_input)
	var join_button := Button.new()
	join_button.text = "ENTRAR NA SALA"
	join_button.custom_minimum_size.y = 48
	join_button.pressed.connect(_join_game)
	col.add_child(join_button)
	status_label = Label.new()
	status_label.text = "Até 8 jogadores • teste inicial em rede local"
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(status_label)

func _host_game() -> void:
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, MAX_PLAYERS - 1)
	if err != OK:
		_set_status("Falha ao criar sala: %s" % err)
		return
	multiplayer.multiplayer_peer = peer
	menu.hide()
	_spawn_player(1)
	_set_status("Sala local criada na porta %d" % PORT)

func _join_game() -> void:
	peer = ENetMultiplayerPeer.new()
	var address := ip_input.text.strip_edges()
	if address.is_empty():
		address = "127.0.0.1"
	var err := peer.create_client(address, PORT)
	if err != OK:
		_set_status("Falha ao conectar: %s" % err)
		return
	multiplayer.multiplayer_peer = peer
	_set_status("Conectando a %s..." % address)

func _on_connected() -> void:
	menu.hide()
	_set_status("Conectado ao host.")

func _on_connection_failed() -> void:
	_set_status("Conexão falhou. Confira o IP e a rede.")
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()

func _on_server_disconnected() -> void:
	_set_status("Host desconectado.")
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	menu.show()

func _on_peer_connected(id: int) -> void:
	if multiplayer.is_server():
		_spawn_player.rpc(id)
		for existing in players_root.get_children():
			_spawn_existing.rpc_id(id, int(existing.name), existing.global_position)

@rpc("authority", "call_remote", "reliable")
func _spawn_player(id: int) -> void:
	if players_root.has_node(str(id)):
		return
	var player := PLAYER_SCENE.instantiate()
	player.name = str(id)
	player.set_multiplayer_authority(id)
	players_root.add_child(player)
	player.global_position = Vector3(float((id - 1) % 4) * 2.0 - 3.0, 0.2, float((id - 1) / 4) * 3.0 - 1.5)

@rpc("authority", "call_remote", "reliable")
func _spawn_existing(id: int, at: Vector3) -> void:
	if players_root.has_node(str(id)):
		return
	var player := PLAYER_SCENE.instantiate()
	player.name = str(id)
	player.set_multiplayer_authority(id)
	players_root.add_child(player)
	player.global_position = at

func _on_peer_disconnected(id: int) -> void:
	if players_root.has_node(str(id)):
		players_root.get_node(str(id)).queue_free()
	_set_status("Jogador saiu: %d | %d/8" % [id, players_root.get_child_count()])

func _set_status(message: String) -> void:
	status_label.text = message
	print("[LIGHT WARS AR] ", message)
