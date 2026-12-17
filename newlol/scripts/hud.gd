# =============================================================================
# scripts/hud.gd  –  Survival HUD for ПРОДУКТЫ
# =============================================================================
extends CanvasLayer

var health_bar:  ProgressBar
var stamina_bar: ProgressBar
var food_lbl:    Label
var kills_lbl:   Label
var prompt_lbl:  Label
var msg_lbl:     Label
var go_panel:    Panel
var msg_timer:   float = 0.0

func _ready() -> void:
	_build()

func _process(delta: float) -> void:
	if msg_timer > 0.0:
		msg_timer -= delta
		if msg_timer <= 0.0 and msg_lbl:
			msg_lbl.visible = false

func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# ── Top-left dark panel ──────────────────────────────────────────────────
	var tl_bg := Panel.new()
	tl_bg.position = Vector2(16, 14)
	tl_bg.size     = Vector2(236, 76)
	var sty_bg := StyleBoxFlat.new()
	sty_bg.bg_color = Color(0, 0, 0, 0.55)
	sty_bg.corner_radius_top_left     = 6
	sty_bg.corner_radius_top_right    = 6
	sty_bg.corner_radius_bottom_left  = 6
	sty_bg.corner_radius_bottom_right = 6
	tl_bg.add_theme_stylebox_override("panel", sty_bg)
	tl_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tl_bg)

	var tl := VBoxContainer.new()
	tl.position = Vector2(26, 20)
	tl.add_theme_constant_override("separation", 6)
	root.add_child(tl)

	# Health
	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 6)
	tl.add_child(hp_row)
	var hp_ico := Label.new()
	hp_ico.text = "♥"
	hp_ico.add_theme_color_override("font_color", Color(0.95, 0.15, 0.15))
	hp_ico.add_theme_font_size_override("font_size", 15)
	hp_row.add_child(hp_ico)
	health_bar = _make_bar(hp_row, Color(0.72, 0.05, 0.05), 170, 18)

	# Stamina
	var st_row := HBoxContainer.new()
	st_row.add_theme_constant_override("separation", 6)
	tl.add_child(st_row)
	var st_ico := Label.new()
	st_ico.text = "⚡"
	st_ico.add_theme_color_override("font_color", Color(0.22, 0.72, 0.95))
	st_ico.add_theme_font_size_override("font_size", 15)
	st_row.add_child(st_ico)
	stamina_bar = _make_bar(st_row, Color(0.06, 0.45, 0.70), 170, 18)

	# ── Food (top-right) ─────────────────────────────────────────────────────
	var tr := HBoxContainer.new()
	tr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr.offset_left   = -148
	tr.offset_top    = 18
	tr.offset_right  = -16
	tr.offset_bottom = 60
	tr.alignment = BoxContainer.ALIGNMENT_END
	tr.add_theme_constant_override("separation", 5)
	root.add_child(tr)

	var food_ico := Label.new()
	food_ico.text = "🥫"
	food_ico.add_theme_color_override("font_color", Color(0.92, 0.70, 0.28))
	food_ico.add_theme_font_size_override("font_size", 26)
	tr.add_child(food_ico)

	food_lbl = Label.new()
	food_lbl.text = "x5"
	food_lbl.add_theme_color_override("font_color", Color(0.95, 0.95, 0.90))
	food_lbl.add_theme_font_size_override("font_size", 22)
	tr.add_child(food_lbl)

	# Kill counter
	kills_lbl = Label.new()
	kills_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	kills_lbl.offset_left   = -120
	kills_lbl.offset_top    = 60
	kills_lbl.offset_right  = -16
	kills_lbl.offset_bottom = 86
	kills_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	kills_lbl.text = "☠ 0"
	kills_lbl.add_theme_color_override("font_color", Color(0.60, 0.60, 0.60))
	kills_lbl.add_theme_font_size_override("font_size", 15)
	root.add_child(kills_lbl)

	# ── Centre interaction prompt ─────────────────────────────────────────────
	prompt_lbl = Label.new()
	prompt_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_lbl.offset_left   = -260
	prompt_lbl.offset_right  = 260
	prompt_lbl.offset_top    = -105
	prompt_lbl.offset_bottom = -75
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_lbl.add_theme_color_override("font_color", Color(0.92, 0.88, 0.72, 0.85))
	prompt_lbl.add_theme_font_size_override("font_size", 15)
	root.add_child(prompt_lbl)

	# ── Pop-up message ────────────────────────────────────────────────────────
	msg_lbl = Label.new()
	msg_lbl.set_anchors_preset(Control.PRESET_CENTER)
	msg_lbl.offset_left   = -220
	msg_lbl.offset_right  = 220
	msg_lbl.offset_top    = 40
	msg_lbl.offset_bottom = 70
	msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg_lbl.add_theme_color_override("font_color", Color(0.80, 0.90, 0.60, 0.90))
	msg_lbl.add_theme_font_size_override("font_size", 17)
	msg_lbl.visible = false
	root.add_child(msg_lbl)

	# ── Controls hint (bottom-left) ───────────────────────────────────────────
	var hint := Label.new()
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.offset_left   = 16
	hint.offset_top    = -68
	hint.offset_right  = 400
	hint.offset_bottom = -14
	hint.text = "W – Move   A/D – Turn   SHIFT – Jump\nP – Swing bat   E – Eat / Search   F – Flashlight"
	hint.add_theme_color_override("font_color", Color(0.52, 0.52, 0.52, 0.65))
	hint.add_theme_font_size_override("font_size", 12)
	root.add_child(hint)

	# ── Crosshair dot ─────────────────────────────────────────────────────────
	var ch := Label.new()
	ch.set_anchors_preset(Control.PRESET_CENTER)
	ch.offset_left   = -8
	ch.offset_right  = 8
	ch.offset_top    = -12
	ch.offset_bottom = 12
	ch.text = "·"
	ch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ch.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	ch.add_theme_font_size_override("font_size", 28)
	root.add_child(ch)

	# ── Vignette ──────────────────────────────────────────────────────────────
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.color        = Color(0, 0, 0, 0)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig.material     = _make_vignette()
	root.add_child(vig)

	# ── Game Over panel ───────────────────────────────────────────────────────
	go_panel = Panel.new()
	go_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	go_panel.visible = false
	var go_sty := StyleBoxFlat.new()
	go_sty.bg_color = Color(0, 0, 0, 0.78)
	go_panel.add_theme_stylebox_override("panel", go_sty)
	root.add_child(go_panel)

	var go_vb := VBoxContainer.new()
	go_vb.name = "VBoxContainer"
	go_vb.set_anchors_preset(Control.PRESET_CENTER)
	go_vb.offset_left   = -220
	go_vb.offset_right  = 220
	go_vb.offset_top    = -150
	go_vb.offset_bottom = 150
	go_vb.alignment     = BoxContainer.ALIGNMENT_CENTER
	go_vb.add_theme_constant_override("separation", 20)
	go_panel.add_child(go_vb)

	var go_title := Label.new()
	go_title.name = "Title"
	go_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	go_title.add_theme_font_size_override("font_size", 56)
	go_vb.add_child(go_title)

	var go_sub := Label.new()
	go_sub.name = "Sub"
	go_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	go_sub.add_theme_color_override("font_color", Color(0.80, 0.80, 0.80))
	go_sub.add_theme_font_size_override("font_size", 22)
	go_vb.add_child(go_sub)

	var go_hint := Label.new()
	go_hint.text = "[ R ]  Restart"
	go_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	go_hint.add_theme_color_override("font_color", Color(0.52, 0.52, 0.52))
	go_hint.add_theme_font_size_override("font_size", 16)
	go_vb.add_child(go_hint)

# ── Helpers ───────────────────────────────────────────────────────────────────
func _make_bar(parent: Control, fill_col: Color, w: int, h: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value  = 0
	bar.max_value  = 100
	bar.value      = 100
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(w, h)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.corner_radius_top_left     = 3
	fill.corner_radius_top_right    = 3
	fill.corner_radius_bottom_left  = 3
	fill.corner_radius_bottom_right = 3
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.07, 0.07, 0.07, 0.75)
	bg.corner_radius_top_left     = 3
	bg.corner_radius_top_right    = 3
	bg.corner_radius_bottom_left  = 3
	bg.corner_radius_bottom_right = 3
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	parent.add_child(bar)
	return bar

func _make_vignette() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	float v  = dot(uv, uv);
	COLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.25, 1.15, v) * 0.70);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat

# ── Public API ────────────────────────────────────────────────────────────────
func update_health(val: float, max_val: float) -> void:
	if health_bar:
		health_bar.max_value = max_val
		health_bar.value     = val

func update_stamina(val: float, max_val: float) -> void:
	if stamina_bar:
		stamina_bar.max_value = max_val
		stamina_bar.value     = val

func update_food(count: int) -> void:
	if food_lbl: food_lbl.text = "x%d" % count

func update_kills(count: int) -> void:
	if kills_lbl: kills_lbl.text = "☠ %d" % count

func set_prompt(text: String) -> void:
	if prompt_lbl: prompt_lbl.text = text

func show_message(text: String, duration: float = 2.5) -> void:
	if msg_lbl:
		msg_lbl.text    = text
		msg_lbl.visible = true
		msg_timer       = duration

func show_game_over(survived: bool, kill_count: int) -> void:
	if not go_panel: return
	go_panel.visible = true
	var title: Label = go_panel.get_node("VBoxContainer/Title")
	var sub:   Label = go_panel.get_node("VBoxContainer/Sub")
	if survived:
		title.text = "YOU SURVIVED"
		title.add_theme_color_override("font_color", Color(0.1, 0.9, 0.1))
		sub.text   = "Zombies killed: %d" % kill_count
	else:
		title.text = "YOU DIED"
		title.add_theme_color_override("font_color", Color(0.92, 0.07, 0.07))
		sub.text   = "Zombies killed: %d\n\nThe darkness took you…" % kill_count
