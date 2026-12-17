# =============================================================================
# scripts/main.gd  –  ПРОДУКТЫ  |  Survival Horror  |  Master Controller
# =============================================================================
extends Node3D

const STORE_W   := 36.0
const STORE_L   := 28.0
const STORE_H   := 5.5
const SPAWN_POS := Vector3(0.0, 1.5, -10.0)

var player         = null   # duck-typed (player.gd / CharacterBody3D)
var hud_node       = null   # duck-typed (hud.gd   / CanvasLayer)
var zombies: Array = []
var kills:   int   = 0
var game_over: bool = false

var flicker_lights: Array = []
var flicker_timers: Array = []
var food_zones:     Array = []   # [{pos:Vector3, food_left:int}]

# =============================================================================
func _ready() -> void:
	_setup_input()
	_setup_world_environment()
	_build_store()
	_add_lighting()
	_add_dust_particles()
	_spawn_player()
	_spawn_zombies(5)
	_add_hud()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _process(delta: float) -> void:
	if game_over: return
	_update_flicker_lights(delta)
	_check_food_zones()
	_check_player_oob()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		if event.keycode == KEY_R and game_over:
			get_tree().reload_current_scene()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

# =============================================================================
#  INPUT SETUP
# =============================================================================
func _setup_input() -> void:
	var binds := {
		"move_forward":      KEY_W,
		"move_left":         KEY_A,
		"move_right":        KEY_D,
		"jump":              KEY_SHIFT,
		"attack":            KEY_P,
		"interact":          KEY_E,
		"toggle_flashlight": KEY_F,
	}
	for aname in binds:
		if not InputMap.has_action(aname):
			InputMap.add_action(aname)
		else:
			InputMap.action_erase_events(aname)
		var ev := InputEventKey.new()
		ev.keycode = binds[aname]
		InputMap.action_add_event(aname, ev)

# =============================================================================
#  WORLD ENVIRONMENT (MIDDAY)
# =============================================================================
func _setup_world_environment() -> void:
	var env := Environment.new()

	# Midday procedural sky
	var sky     := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color        = Color(0.24, 0.48, 0.78)
	sky_mat.sky_horizon_color    = Color(0.994, 0.693, 0.464, 1.0)
	sky_mat.ground_bottom_color  = Color(0.18, 0.16, 0.14)
	sky_mat.ground_horizon_color = Color(0.48, 0.50, 0.52)
	sky_mat.sun_angle_max        = 30.0
	sky.sky_material             = sky_mat

	env.background_mode                = Environment.BG_SKY
	env.sky                            = sky
	env.ambient_light_source           = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.45
	env.ambient_light_color            = Color(0.52, 0.55, 0.58)
	env.ambient_light_energy           = 0.55

	# Volumetric dust fog for midday sunbeams filtering through broken ceiling
	env.volumetric_fog_enabled         = true
	env.volumetric_fog_density         = 0.018
	env.volumetric_fog_albedo          = Color(0.92, 0.88, 0.80)
	env.volumetric_fog_emission        = Color(0.06, 0.06, 0.05)
	env.volumetric_fog_emission_energy = 0.15

	env.tonemap_mode  = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.5

	env.glow_enabled    = true
	env.glow_normalized = true
	env.glow_strength   = 0.6
	env.glow_bloom      = 0.12
	env.glow_mix        = 0.2

	env.adjustment_enabled    = true
	env.adjustment_saturation = 0.70
	env.adjustment_contrast   = 1.16
	env.adjustment_brightness = 0.96

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

# =============================================================================
#  GEOMETRY HELPER
# =============================================================================
func _make_box(sz: Vector3, pos: Vector3, col: Color, rough: float = 0.92, metal: float = 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos

	var mi   := MeshInstance3D.new()
	var bmsh := BoxMesh.new()
	bmsh.size = sz
	mi.mesh   = bmsh
	var mat   := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness    = rough
	mat.metallic     = metal
	mi.material_override = mat
	body.add_child(mi)

	var cs  := CollisionShape3D.new()
	var bsh := BoxShape3D.new()
	bsh.size  = sz
	cs.shape  = bsh
	body.add_child(cs)

	add_child(body)
	return body

# =============================================================================
#  STORE BUILD
# =============================================================================
func _build_store() -> void:
	# Floor
	_make_box(Vector3(STORE_W, 0.4, STORE_L), Vector3(0, -0.2, 0), Color(0.185, 0.165, 0.145))

	# Walls
	_make_box(Vector3(STORE_W, STORE_H, 0.5), Vector3(0, STORE_H * .5,  STORE_L * .5), Color(0.21, 0.19, 0.16))  # Back
	_make_box(Vector3(0.5, STORE_H, STORE_L), Vector3(-STORE_W * .5, STORE_H * .5, 0), Color(0.714, 0.141, 0.149, 1.0))  # Left
	_make_box(Vector3(0.5, STORE_H, STORE_L), Vector3( STORE_W * .5, STORE_H * .5, 0), Color(0.141, 0.557, 0.094, 1.0))  # Right
	# Front: flanks of entrance gap
	_make_box(Vector3(STORE_W * .3, STORE_H, .5), Vector3(-STORE_W * .35, STORE_H * .5, -STORE_L * .5), Color(0.225, 0.155, 0.299, 1.0))
	_make_box(Vector3(STORE_W * .3, STORE_H, .5), Vector3( STORE_W * .35, STORE_H * .5, -STORE_L * .5), Color(0.047, 0.216, 0.741, 1.0))
	_make_box(Vector3(STORE_W, 1.0, .5), Vector3(0, STORE_H - .5, -STORE_L * .5), Color(0.243, 0.216, 0.451, 1.0)) # Lintel

	# Broken ceiling – leave gaps for god rays
	_make_box(Vector3(STORE_W, .3, STORE_L * .35), Vector3(0, STORE_H, STORE_L * .33),     Color(0.16, 0.14, 0.12))
	_make_box(Vector3(STORE_W * .38, .3, STORE_L), Vector3(-STORE_W * .31, STORE_H, 0),    Color(0.16, 0.14, 0.12))
	_make_box(Vector3(STORE_W * .22, .3, STORE_L * .38), Vector3(STORE_W * .3, STORE_H, -0.1), Color(0.15, 0.13, 0.11))

	# ПРОДУКТЫ sign
	var sign_b := _make_box(Vector3(8.5, 1.1, 0.12), Vector3(0, STORE_H - .65, -STORE_L * .5 + .4), Color(0.42, 0.06, 0.05))
	var sign_lbl := Label3D.new()
	sign_lbl.text         = "ПРОДУКТЫ"
	sign_lbl.font_size    = 80
	sign_lbl.modulate     = Color(0.98, 0.93, 0.88)
	sign_lbl.position     = Vector3(0, 0, .1)
	sign_lbl.double_sided = true
	sign_b.add_child(sign_lbl)

	# Checkout counters
	_make_box(Vector3(5.0, 1.0, 1.1), Vector3(-6.0, .5, -11.5), Color(0.26, 0.22, 0.18))
	_make_box(Vector3(5.0, 1.0, 1.1), Vector3( 6.0, .5, -11.5), Color(0.26, 0.22, 0.18))

	# ── 5 Shelf aisles ────────────────────────────────────────────────────────
	var item_cols := [Color(0.424, 0.224, 0.049, 1.0), Color(0.08, 0.36, 0.17), Color(0.46, 0.09, 0.05), Color(0.38, 0.38, 0.14)]
	for ai in range(5):
		var ax: float = -13.0 + ai * 6.5
		# Main shelf body
		_make_box(Vector3(1.1, 2.4, 22.0), Vector3(ax, 1.2, .5), Color(0.20, 0.18, 0.15), .9, .2)
		# Items on shelves
		for ji in range(7):
			if randf() > 0.4:
				_make_box(Vector3(.22, .26, .22), Vector3(ax + randf_range(-.25, .25), 2.55, -9.0 + ji * 3.0), item_cols[randi() % 4], .85)
		# Food zones
		for ji in range(3):
			food_zones.append({"pos": Vector3(ax, .5, -6.0 + ji * 6.0), "food_left": randi_range(0, 3)})
		# Fallen debris
		if ai % 2 == 0:
			var d := _make_box(Vector3(1.1, .22, 3.2), Vector3(ax + .9, .11, -3.5 + ai), Color(0.20, 0.18, 0.15))
			d.rotation.z = randf_range(.2, .5)

	# Shopping carts (overturned)
	for _ci in range(5):
		var cx := randf_range(-13.0, 13.0)
		var cz := randf_range(-9.0, 10.0)
		_make_box(Vector3(.9, .65, .65), Vector3(cx, .33, cz), Color(0.36, 0.36, 0.38), .5, .65)
		var cw := _make_box(Vector3(.72, .04, .88), Vector3(cx + .4, .68, cz), Color(0.278, 0.278, 0.263, 1.0), .4, .75)
		cw.rotation.z = randf_range(-.7, .7)

	# Broken glass puddles
	for _gi in range(10):
		_make_box(Vector3(randf_range(.4, 1.4), .025, randf_range(.4, 1.0)),
			Vector3(randf_range(-15.0, 15.0), .013, randf_range(-11.0, 11.0)),
			Color(0.55, 0.62, 0.72, .6), .06)

	# Hanging ceiling tiles
	for _pi in range(7):
		var ph := _make_box(Vector3(randf_range(1.2, 2.2), .065, randf_range(.9, 1.6)),
			Vector3(randf_range(-13.0, 13.0), STORE_H - randf_range(.6, 1.4), randf_range(-9.0, 10.0)),
			Color(0.13, 0.11, 0.09))
		ph.rotation.z = randf_range(-.65, .65)
		ph.rotation.x = randf_range(-.15, .15)

	# Spilled cans on floor
	for _si in range(12):
		_make_box(Vector3(.09, .14, .09),
			Vector3(randf_range(-14.0, 14.0), .07, randf_range(-10.0, 11.0)),
			Color(0.48, 0.32, 0.09), .72)

# =============================================================================
#  LIGHTING
# =============================================================================
func _add_lighting() -> void:
	# Midday bright directional sun streaming through damaged ceiling
	var dl := DirectionalLight3D.new()
	dl.rotation_degrees            = Vector3(-78.0, 18.0, 0.0) # High midday sun angle
	dl.light_color                 = Color(1.0, 0.97, 0.90)
	dl.light_energy                = 2.2
	dl.light_volumetric_fog_energy = 2.0
	dl.shadow_enabled              = true
	add_child(dl)

	# Emergency red accent lights
	for rp in [Vector3(-15, 4.8, -9), Vector3(15, 4.8, 4), Vector3(0, 4.8, 9), Vector3(-9, 4.8, 11)]:
		var rl := OmniLight3D.new()
		rl.position     = rp
		rl.light_color  = Color(0.95, 0.07, 0.04)
		rl.light_energy = 1.9
		rl.omni_range   = 9.0
		add_child(rl)

	# Green exit light
	var el := OmniLight3D.new()
	el.position     = Vector3(STORE_W * .5 - 1.0, 2.5, -STORE_L * .4)
	el.light_color  = Color(0.04, 0.9, 0.08)
	el.light_energy = 0.9
	el.omni_range   = 5.0
	add_child(el)

	# Flickering fluorescents
	var fl_xs := [-13.0, -6.5, 0.0, 6.5, 13.0]
	var fl_zs := [-6.0, 5.0]
	for fx in fl_xs:
		for fz in fl_zs:
			var fl := SpotLight3D.new()
			fl.position               = Vector3(fx, STORE_H - .2, fz)
			fl.rotation_degrees       = Vector3(-90, 0, 0)
			fl.light_color            = Color(0.66, 0.70, 0.56)
			fl.light_energy           = randf_range(.9, 2.3)
			fl.spot_range             = 9.5
			fl.spot_angle             = 48.0
			fl.spot_angle_attenuation = 0.6
			add_child(fl)
			if randf() > 0.3:
				flicker_lights.append(fl)
				flicker_timers.append(randf_range(0.0, 2.5))

	# God rays through ceiling holes
	for rp2 in [Vector3(-3.5, STORE_H, -1), Vector3(9, STORE_H, 7), Vector3(-11, STORE_H, 4)]:
		var gr := SpotLight3D.new()
		gr.position               = rp2
		gr.rotation_degrees       = Vector3(-90 + randf_range(-8, 8), randf_range(-10, 10), 0)
		gr.light_color            = Color(0.82, 0.76, 0.56)
		gr.light_energy           = 1.3
		gr.spot_range             = 10.0
		gr.spot_angle             = 11.0
		gr.spot_angle_attenuation = 0.1
		add_child(gr)

func _update_flicker_lights(delta: float) -> void:
	for i in flicker_lights.size():
		flicker_timers[i] -= delta
		if flicker_timers[i] <= 0.0:
			var l: SpotLight3D = flicker_lights[i]
			if l.light_energy > 0.2:
				l.light_energy    = randf_range(0.0, 0.2)
				flicker_timers[i] = randf_range(0.04, 0.22)
			else:
				l.light_energy    = randf_range(1.0, 2.6)
				flicker_timers[i] = randf_range(0.3, 2.2)

# =============================================================================
#  DUST PARTICLES
# =============================================================================
func _add_dust_particles() -> void:
	var p := GPUParticles3D.new()
	p.position     = Vector3(0, STORE_H * .5, 0)
	p.amount       = 100
	p.lifetime     = 15.0
	p.randomness   = 1.0
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-STORE_W * .5, -STORE_H * .5, -STORE_L * .5), Vector3(STORE_W, STORE_H + 2, STORE_L))

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape       = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.set("emission_box_extents", Vector3(STORE_W * .5, STORE_H * .5, STORE_L * .5))
	pm.gravity              = Vector3(0, -0.015, 0)
	pm.initial_velocity_min = 0.03
	pm.initial_velocity_max = 0.14
	pm.direction            = Vector3(0.1, 0, 0)
	pm.spread               = 180.0
	pm.scale_min            = 0.01
	pm.scale_max            = 0.04
	pm.color                = Color(0.9, 0.85, 0.75, 0.3)
	p.process_material      = pm

	var qm   := QuadMesh.new()
	qm.size  = Vector2(0.025, 0.025)
	var qmat := StandardMaterial3D.new()
	qmat.albedo_color   = Color(0.85, 0.80, 0.70, 0.5)
	qmat.transparency   = BaseMaterial3D.TRANSPARENCY_ALPHA
	qmat.shading_mode   = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.material         = qmat
	p.draw_pass_1       = qm
	add_child(p)

# =============================================================================
#  SPAWN PLAYER
# =============================================================================
func _spawn_player() -> void:
	player          = preload("res://scripts/player.gd").new()
	player.position = SPAWN_POS
	add_child(player)
	player.health_changed.connect(_on_player_health_changed)
	player.stamina_changed.connect(_on_player_stamina_changed)
	player.food_changed.connect(_on_player_food_changed)
	player.died.connect(_on_player_died)
	player.attacked.connect(_on_player_attacked)
	player.flashlight_toggled.connect(_on_player_flashlight_toggled)

# =============================================================================
#  SPAWN ZOMBIES
# =============================================================================
func _spawn_zombies(n: int) -> void:
	for _i in n:
		_spawn_one_zombie()

func _spawn_one_zombie() -> void:
	var z = preload("res://scripts/zombie.gd").new()
	z.position   = Vector3(randf_range(-13.0, 13.0), 1.5, randf_range(2.0, 11.0))
	z.player_ref = player
	add_child(z)
	zombies.append(z)
	z.died.connect(_on_zombie_died.bind(z))

# =============================================================================
#  HUD
# =============================================================================
func _add_hud() -> void:
	hud_node = preload("res://scripts/hud.gd").new()
	add_child(hud_node)
	hud_node.update_health(player.health,  player.max_health)
	hud_node.update_stamina(player.stamina, player.max_stamina)
	hud_node.update_food(player.food_count)
	hud_node.update_kills(0)

# =============================================================================
#  FOOD ZONE INTERACTION
# =============================================================================
func _check_food_zones() -> void:
	if not player or not is_instance_valid(player): return
	var nearest_d := INF
	var nearest_z: Dictionary = {}
	for zone in food_zones:
		var d: float = player.global_position.distance_to(zone["pos"])
		if d < nearest_d:
			nearest_d = d
			nearest_z = zone

	if nearest_d < 2.6 and not nearest_z.is_empty():
		if nearest_z["food_left"] > 0:
			hud_node.set_prompt("[ E ]  SEARCH SHELF")
			if Input.is_action_just_pressed("interact"):
				nearest_z["food_left"]  -= 1
				player.food_count        = min(player.food_count + 1, 10)
				player.food_changed.emit(player.food_count)
				hud_node.show_message("Found canned food!")
		else:
			hud_node.set_prompt("SHELF EMPTY")
	else:
		# Away from shelves: E key eats food
		if Input.is_action_just_pressed("interact") and player.food_count > 0 and player.health < player.max_health:
			player.food_count  -= 1
			player.health       = min(player.health + 30.0, player.max_health)
			player.health_changed.emit(player.health)
			player.food_changed.emit(player.food_count)
			hud_node.show_message("Ate canned food  (+30 HP)")
		hud_node.set_prompt("")

func _check_player_oob() -> void:
	if player and is_instance_valid(player) and player.global_position.y < -6.0:
		player.global_position = SPAWN_POS
		player.velocity        = Vector3.ZERO

# =============================================================================
#  SIGNAL HANDLERS
# =============================================================================
func _on_player_health_changed(val: float) -> void:
	if hud_node: hud_node.update_health(val, player.max_health)

func _on_player_stamina_changed(val: float) -> void:
	if hud_node: hud_node.update_stamina(val, player.max_stamina)

func _on_player_food_changed(count: int) -> void:
	if hud_node: hud_node.update_food(count)

func _on_player_died() -> void:
	game_over = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if hud_node: hud_node.show_game_over(false, kills)

func _on_player_attacked(attack_world_pos: Vector3) -> void:
	for z in zombies:
		if not is_instance_valid(z): continue
		if z.is_dead: continue
		if z.global_position.distance_to(attack_world_pos) < 2.6:
			z.take_damage(35.0)

func _on_zombie_died(z) -> void:
	kills += 1
	zombies.erase(z)
	if hud_node: hud_node.update_kills(kills)
	if not game_over:
		await get_tree().create_timer(12.0).timeout
		if not game_over:
			_spawn_one_zombie()

func _on_player_flashlight_toggled(is_on: bool) -> void:
	if hud_node:
		hud_node.show_message("Flashlight: " + ("ON" if is_on else "OFF"), 1.2)
