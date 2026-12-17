# =============================================================================
# scripts/player.gd  –  Third-person tank-controls survivor
# =============================================================================
extends CharacterBody3D

const WALK_SPEED      := 5.0
const TURN_SPEED      := 2.4
const JUMP_FORCE      := 7.0
const GRAVITY         := 20.0
const ATTACK_COOLDOWN := 0.75
const STAMINA_REGEN   := 12.0

var health:      float = 100.0
var max_health:  float = 100.0
var stamina:     float = 100.0
var max_stamina: float = 100.0
var food_count:  int   = 5
var is_dead:     bool  = false
var atk_cd:      float = 0.0
var is_swinging: bool  = false
var swing_t:     float = 0.0

var cam_pivot:        Node3D
var camera:           Camera3D
var bat_pivot:        Node3D
var flashlight_spot:  SpotLight3D
var flashlight_spill: OmniLight3D
var flashlight_lens:  MeshInstance3D
var flashlight_on:    bool = true

signal health_changed(val: float)
signal stamina_changed(val: float)
signal food_changed(count: int)
signal died
signal attacked(world_pos: Vector3)
signal flashlight_toggled(is_on: bool)

# ─────────────────────────────────────────────────────────────────────────────
func _ready() -> void:
	_build_visuals()
	_build_camera()
	_build_collision()
	collision_layer = 2
	collision_mask  = 5   # world(1) + zombies(4)

# ─────────────────────────────────────────────────────────────────────────────
func _build_visuals() -> void:
	# Torso – dark leather jacket
	var torso      := MeshInstance3D.new()
	var t_msh      := CapsuleMesh.new()
	t_msh.radius   = 0.28
	t_msh.height   = 0.95
	torso.mesh     = t_msh
	torso.position = Vector3(0, 0.62, 0)
	var jkt        := StandardMaterial3D.new()
	jkt.albedo_color = Color(0.09, 0.08, 0.075)
	jkt.roughness    = 0.78
	jkt.metallic     = 0.12
	torso.material_override = jkt
	add_child(torso)

	# Legs
	for si in 2:
		var leg    := MeshInstance3D.new()
		var l_msh  := CapsuleMesh.new()
		l_msh.radius = 0.12
		l_msh.height = 0.60
		leg.mesh     = l_msh
		leg.position = Vector3(-0.14 + si * 0.28, 0.0, 0)
		var pm       := StandardMaterial3D.new()
		pm.albedo_color = Color(0.14, 0.12, 0.10)
		pm.roughness    = 0.9
		leg.material_override = pm
		add_child(leg)

	# Head
	var head    := MeshInstance3D.new()
	var h_msh   := SphereMesh.new()
	h_msh.radius = 0.20
	h_msh.height = 0.40
	head.mesh    = h_msh
	head.position = Vector3(0, 1.26, 0)
	var skin     := StandardMaterial3D.new()
	skin.albedo_color = Color(0.58, 0.44, 0.34)
	skin.roughness    = 0.88
	head.material_override = skin
	add_child(head)

	# Grey hood
	var hood    := MeshInstance3D.new()
	var hd_msh  := SphereMesh.new()
	hd_msh.radius = 0.24
	hd_msh.height = 0.36
	hood.mesh    = hd_msh
	hood.position = Vector3(0, 1.34, 0)
	var hm       := StandardMaterial3D.new()
	hm.albedo_color = Color(0.33, 0.33, 0.34)
	hm.roughness    = 0.95
	hood.material_override = hm
	add_child(hood)

	# Arms
	for ai in 2:
		var arm    := MeshInstance3D.new()
		var a_msh  := CapsuleMesh.new()
		a_msh.radius = 0.08
		a_msh.height = 0.58
		arm.mesh     = a_msh
		arm.position = Vector3(-0.38 + ai * 0.76, 0.65, 0)
		arm.rotation_degrees = Vector3(0, 0, -50 + ai * 100)
		var am := StandardMaterial3D.new()
		am.albedo_color = Color(0.09, 0.08, 0.075)
		am.roughness    = 0.78
		arm.material_override = am
		add_child(arm)

	# Bat pivot
	bat_pivot          = Node3D.new()
	bat_pivot.position = Vector3(0.5, 0.75, 0.0)
	add_child(bat_pivot)

	var bat_mi        := MeshInstance3D.new()
	var b_msh         := CylinderMesh.new()
	b_msh.top_radius    = 0.038
	b_msh.bottom_radius = 0.025
	b_msh.height        = 1.1
	bat_mi.mesh         = b_msh
	bat_mi.rotation_degrees = Vector3(0, 0, -25)
	bat_mi.position    = Vector3(0, -0.25, -0.1)
	var bat_m          := StandardMaterial3D.new()
	bat_m.albedo_color   = Color(0.38, 0.28, 0.17)
	bat_m.roughness      = 0.68
	bat_mi.material_override = bat_m
	bat_pivot.add_child(bat_mi)

	# Barbed wire on bat
	var wire_m := StandardMaterial3D.new()
	wire_m.albedo_color = Color(0.52, 0.52, 0.52)
	wire_m.roughness    = 0.35
	wire_m.metallic     = 0.85
	for wi in range(5):
		var w         := MeshInstance3D.new()
		var torus_msh := TorusMesh.new()
		torus_msh.inner_radius = 0.028
		torus_msh.outer_radius = 0.065
		w.mesh         = torus_msh
		w.material_override   = wire_m
		w.rotation_degrees    = Vector3(0, 0, -25)
		w.position            = Vector3(0, -0.08 + wi * 0.11, -0.1)
		bat_pivot.add_child(w)

	# ── Shoulder/Chest Mounted Tactical Flashlight ───────────────────────────
	var fl_mount := Node3D.new()
	fl_mount.position = Vector3(-0.24, 0.95, -0.18)
	fl_mount.rotation_degrees = Vector3(-2.0, 0.0, 0.0)
	add_child(fl_mount)

	var fl_body     := MeshInstance3D.new()
	var fl_body_msh := CylinderMesh.new()
	fl_body_msh.top_radius    = 0.032
	fl_body_msh.bottom_radius = 0.028
	fl_body_msh.height        = 0.22
	fl_body.mesh              = fl_body_msh
	fl_body.rotation_degrees  = Vector3(90, 0, 0)
	var fl_body_mat := StandardMaterial3D.new()
	fl_body_mat.albedo_color = Color(0.12, 0.12, 0.14)
	fl_body_mat.metallic     = 0.85
	fl_body_mat.roughness    = 0.35
	fl_body.material_override = fl_body_mat
	fl_mount.add_child(fl_body)

	# Flashlight front glowing lens
	flashlight_lens     = MeshInstance3D.new()
	var lens_msh        := CylinderMesh.new()
	lens_msh.top_radius    = 0.034
	lens_msh.bottom_radius = 0.034
	lens_msh.height        = 0.02
	flashlight_lens.mesh   = lens_msh
	flashlight_lens.rotation_degrees = Vector3(90, 0, 0)
	flashlight_lens.position         = Vector3(0, 0, -0.115)
	var lens_mat := StandardMaterial3D.new()
	lens_mat.albedo_color          = Color(1.0, 0.98, 0.90)
	lens_mat.emission_enabled      = true
	lens_mat.emission              = Color(1.0, 0.95, 0.82)
	lens_mat.emission_energy_multiplier = 3.5
	flashlight_lens.material_override = lens_mat
	fl_mount.add_child(flashlight_lens)

	# Primary focused spotlight
	flashlight_spot = SpotLight3D.new()
	flashlight_spot.position               = Vector3(0, 0, -0.14)
	flashlight_spot.light_color            = Color(0.98, 0.96, 0.90)
	flashlight_spot.light_energy           = 3.8
	flashlight_spot.spot_range             = 26.0
	flashlight_spot.spot_angle             = 34.0
	flashlight_spot.spot_angle_attenuation = 0.55
	flashlight_spot.shadow_enabled         = true
	fl_mount.add_child(flashlight_spot)

	# Soft ambient bounce around the player
	flashlight_spill = OmniLight3D.new()
	flashlight_spill.position     = Vector3(0, 0, -0.1)
	flashlight_spill.light_color  = Color(0.96, 0.92, 0.82)
	flashlight_spill.light_energy = 0.55
	flashlight_spill.omni_range   = 4.0
	fl_mount.add_child(flashlight_spill)

# ─────────────────────────────────────────────────────────────────────────────
func _build_camera() -> void:
	cam_pivot          = Node3D.new()
	cam_pivot.position = Vector3(0, 1.5, 0)
	add_child(cam_pivot)

	camera           = Camera3D.new()
	camera.position  = Vector3(0.4, 0.9, 4.2)
	camera.rotation_degrees = Vector3(-11, 0, 0)
	camera.fov       = 72.0

	var attr := CameraAttributesPractical.new()
	attr.dof_blur_far_enabled    = true
	attr.dof_blur_far_distance   = 20.0
	attr.dof_blur_far_transition = 8.0
	attr.dof_blur_amount         = 0.08
	camera.attributes = attr

	cam_pivot.add_child(camera)

func _build_collision() -> void:
	var cs  := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.33
	cap.height = 1.65
	cs.shape   = cap
	cs.position = Vector3(0, 0.825, 0)
	add_child(cs)

# ─────────────────────────────────────────────────────────────────────────────
func toggle_flashlight() -> void:
	flashlight_on = not flashlight_on
	if flashlight_spot:
		flashlight_spot.visible = flashlight_on
	if flashlight_spill:
		flashlight_spill.visible = flashlight_on
	if flashlight_lens and flashlight_lens.material_override is StandardMaterial3D:
		var lm := flashlight_lens.material_override as StandardMaterial3D
		lm.emission_enabled = flashlight_on
	flashlight_toggled.emit(flashlight_on)

func _input(event: InputEvent) -> void:
	if is_dead: return
	if event is InputEventMouseMotion:
		rotation.y -= event.relative.x * 0.003
	if Input.is_action_just_pressed("toggle_flashlight"):
		toggle_flashlight()

func _physics_process(delta: float) -> void:
	if is_dead: return
	_apply_gravity(delta)
	_handle_movement(delta)
	_handle_stamina(delta)
	_handle_attack(delta)
	move_and_slide()

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

func _handle_movement(delta: float) -> void:
	if Input.is_action_pressed("move_left"):
		rotation.y += TURN_SPEED * delta
	if Input.is_action_pressed("move_right"):
		rotation.y -= TURN_SPEED * delta

	if Input.is_action_pressed("move_forward"):
		var fwd   := -transform.basis.z
		velocity.x = fwd.x * WALK_SPEED
		velocity.z = fwd.z * WALK_SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, WALK_SPEED * 3 * delta)
		velocity.z = move_toward(velocity.z, 0, WALK_SPEED * 3 * delta)

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_FORCE

func _handle_stamina(delta: float) -> void:
	stamina = min(max_stamina, stamina + STAMINA_REGEN * delta)
	stamina_changed.emit(stamina)

func _handle_attack(delta: float) -> void:
	atk_cd -= delta
	if is_swinging:
		swing_t += delta * 10.0
		bat_pivot.rotation.x = sin(swing_t) * 1.4
		if swing_t >= PI:
			is_swinging = false
			swing_t     = 0.0
			bat_pivot.rotation.x = 0.0

	if Input.is_action_just_pressed("attack") and atk_cd <= 0.0:
		atk_cd      = ATTACK_COOLDOWN
		is_swinging = true
		swing_t     = 0.0
		var hit_pos := global_position + (-transform.basis.z * 1.6) + Vector3(0, 0.8, 0)
		attacked.emit(hit_pos)

# ─────────────────────────────────────────────────────────────────────────────
func take_damage(dmg: float) -> void:
	if is_dead: return
	health -= dmg
	health_changed.emit(health)
	if health <= 0.0:
		health  = 0.0
		is_dead = true
		died.emit()
