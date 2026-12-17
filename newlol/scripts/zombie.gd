# =============================================================================
# scripts/zombie.gd  –  Pale blood-stained zombie AI
# =============================================================================
extends CharacterBody3D

const WANDER_SPEED  := 1.3
const CHASE_SPEED   := 3.6
const DETECT_RANGE  := 11.0
const ATCK_RANGE    := 1.6
const ATCK_COOLDOWN := 1.5
const ATCK_DAMAGE   := 12.0
const GRAVITY       := 20.0

var health:     float  = 80.0
var is_dead:    bool   = false
var player_ref         = null   # duck-typed CharacterBody3D
var state:      String = "wander"
var wander_tgt: Vector3 = Vector3.ZERO
var wander_t:   float   = 0.0
var atk_cd:     float   = 0.0

signal died

var body_pivot: Node3D

# ─────────────────────────────────────────────────────────────────────────────
func _ready() -> void:
	_build_visuals()
	_build_collision()
	_new_wander_target()
	collision_layer = 4
	collision_mask  = 3   # world(1) + player(2)

func _build_visuals() -> void:
	body_pivot = Node3D.new()
	add_child(body_pivot)

	# Torso – dirty blood-stained shirt
	var t     := MeshInstance3D.new()
	var t_msh := CapsuleMesh.new()
	t_msh.radius = 0.26
	t_msh.height = 0.90
	t.mesh    = t_msh
	t.position = Vector3(0, 0.56, 0)
	var t_m   := StandardMaterial3D.new()
	t_m.albedo_color          = Color(0.23, 0.17, 0.15)
	t_m.roughness             = 0.96
	t_m.emission_enabled      = true
	t_m.emission              = Color(0.4, 0.0, 0.0)
	t_m.emission_energy_multiplier = 0.08
	t.material_override = t_m
	body_pivot.add_child(t)

	# Head – pale decayed
	var h     := MeshInstance3D.new()
	var h_msh := SphereMesh.new()
	h_msh.radius = 0.20
	h_msh.height = 0.40
	h.mesh    = h_msh
	h.position = Vector3(0, 1.17, 0)
	var h_m   := StandardMaterial3D.new()
	h_m.albedo_color = Color(0.70, 0.63, 0.55)
	h_m.roughness    = 1.0
	h.material_override = h_m
	body_pivot.add_child(h)

	# Blood mouth
	var bm     := MeshInstance3D.new()
	var bm_msh := SphereMesh.new()
	bm_msh.radius = 0.08
	bm_msh.height = 0.04
	bm.mesh    = bm_msh
	bm.position = Vector3(0, 1.08, 0.18)
	var bm_m  := StandardMaterial3D.new()
	bm_m.albedo_color = Color(0.58, 0.0, 0.0)
	bm_m.roughness    = 0.25
	bm.material_override = bm_m
	body_pivot.add_child(bm)

	# Legs
	for si in 2:
		var l     := MeshInstance3D.new()
		var l_msh := CapsuleMesh.new()
		l_msh.radius = 0.11
		l_msh.height = 0.58
		l.mesh    = l_msh
		l.position = Vector3(-0.13 + si * 0.26, 0.0, 0)
		var l_m   := StandardMaterial3D.new()
		l_m.albedo_color = Color(0.19, 0.21, 0.26)
		l_m.roughness    = 0.9
		l.material_override = l_m
		body_pivot.add_child(l)

	# Arms – outstretched grab
	for ai in 2:
		var a     := MeshInstance3D.new()
		var a_msh := CapsuleMesh.new()
		a_msh.radius = 0.075
		a_msh.height = 0.60
		a.mesh    = a_msh
		a.position = Vector3(-0.38 + ai * 0.76, 0.65, 0)
		a.rotation_degrees = Vector3(-30, 0, -55 + ai * 110)
		var a_m   := StandardMaterial3D.new()
		a_m.albedo_color = Color(0.66, 0.58, 0.50)
		a_m.roughness    = 1.0
		a.material_override = a_m
		body_pivot.add_child(a)

func _build_collision() -> void:
	var cs  := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.30
	cap.height = 1.5
	cs.shape   = cap
	cs.position = Vector3(0, 0.75, 0)
	add_child(cs)

func _new_wander_target() -> void:
	wander_tgt = Vector3(randf_range(-13.0, 13.0), 0.0, randf_range(-9.0, 11.0))
	wander_t   = randf_range(3.5, 7.0)

# ─────────────────────────────────────────────────────────────────────────────
func _physics_process(delta: float) -> void:
	if is_dead: return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	if atk_cd > 0: atk_cd -= delta
	_run_ai(delta)
	_animate()
	move_and_slide()

func _run_ai(delta: float) -> void:
	var dist := INF
	if player_ref and is_instance_valid(player_ref):
		dist = global_position.distance_to(player_ref.global_position)

	match state:
		"wander":
			_do_wander(delta)
			if dist < DETECT_RANGE: state = "chase"
		"chase":
			_do_chase()
			if dist > DETECT_RANGE * 1.5:
				state = "wander"; _new_wander_target()
			elif dist < ATCK_RANGE:
				state = "attack"
		"attack":
			_do_attack()
			if dist > ATCK_RANGE * 1.5: state = "chase"

func _do_wander(delta: float) -> void:
	wander_t -= delta
	if wander_t <= 0.0: _new_wander_target()
	var diff := wander_tgt - global_position
	diff.y = 0
	if diff.length() > 0.8:
		var d := diff.normalized()
		velocity.x = d.x * WANDER_SPEED
		velocity.z = d.z * WANDER_SPEED
		look_at(global_position + d, Vector3.UP)
	else:
		velocity.x = 0; velocity.z = 0

func _do_chase() -> void:
	if not player_ref or not is_instance_valid(player_ref): return
	var diff: Vector3 = player_ref.global_position - global_position
	diff.y = 0
	if diff.length() > 0.1:
		var d: Vector3 = diff.normalized()
		velocity.x = d.x * CHASE_SPEED
		velocity.z = d.z * CHASE_SPEED
		look_at(player_ref.global_position, Vector3.UP)

func _do_attack() -> void:
	velocity.x = 0; velocity.z = 0
	if player_ref and is_instance_valid(player_ref):
		look_at(player_ref.global_position, Vector3.UP)
		if atk_cd <= 0.0 and not player_ref.is_dead:
			atk_cd = ATCK_COOLDOWN
			player_ref.take_damage(ATCK_DAMAGE)

func _animate() -> void:
	if velocity.length() > 0.4 and body_pivot:
		var t := Time.get_ticks_msec() * 0.0045
		body_pivot.position.y = abs(sin(t)) * 0.07
		body_pivot.rotation.z = sin(t * 0.5) * 0.06

# ─────────────────────────────────────────────────────────────────────────────
func take_damage(dmg: float) -> void:
	if is_dead: return
	health -= dmg
	_flash_red()
	if health <= 0.0: _die()

func _flash_red() -> void:
	for child in body_pivot.get_children():
		if child is MeshInstance3D and child.material_override is StandardMaterial3D:
			(child.material_override as StandardMaterial3D).emission_enabled = true
			(child.material_override as StandardMaterial3D).emission_energy_multiplier = 1.8
	await get_tree().create_timer(0.12).timeout
	if not is_dead and body_pivot:
		for child in body_pivot.get_children():
			if child is MeshInstance3D and child.material_override is StandardMaterial3D:
				(child.material_override as StandardMaterial3D).emission_energy_multiplier = 0.08

func _die() -> void:
	is_dead = true
	died.emit()
	if body_pivot:
		body_pivot.rotation.x = PI * 0.47
		body_pivot.position.y = -0.5
	for child in get_children():
		if child is CollisionShape3D:
			child.disabled = true
	await get_tree().create_timer(5.0).timeout
	queue_free()
