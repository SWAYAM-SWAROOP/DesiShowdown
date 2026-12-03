extends Node3D

const ROSTER_ORDER: Array[String] = ["kamakoti", "modi", "trump"]

const ROSTER: Dictionary = {
	"kamakoti": {
		"name": "Prof. V. Kamakoti",
		"tier": "S-TIER • IITM DIRECTOR",
		"ult_name": "SHAKTI OVERCLOCK!",
		"win_banner": "PROF. V. KAMAKOTI WINS — 100% CLOCK SPEED!",
		"max_hp": 125,
		"speed": 6.2,
		"punch_dmg": 15,
		"kick_dmg": 20,
		"ult_dmg": 38,
		"attack_cd": 0.24,
		"shakti_mult": 1.5,
		"block_mult": 0.10,
		"suit": Color("#1E293B"),
		"inner": Color("#7DD3FC"),
		"pants": Color("#334155"),
		"skin": Color("#B87D56"),
		"hair": Color("#1C1C1C"),
		"beard": false,
		"glasses": true,
		"tie": false,
		"s_aura": true,
		"ult_color": Color("#00E5FF"),
		"ult_shape": "chip",
		"face_path": "res://faces/kamakoti.png"
	},
	"modi": {
		"name": "Narendra Modi",
		"tier": "A-TIER • SAFFRON STRATEGIST",
		"ult_name": "SHAKTI CHAKRA!",
		"win_banner": "NARENDRA MODI WINS THE BRAWL!",
		"max_hp": 105,
		"speed": 5.4,
		"punch_dmg": 12,
		"kick_dmg": 16,
		"ult_dmg": 28,
		"attack_cd": 0.34,
		"shakti_mult": 1.0,
		"block_mult": 0.25,
		"suit": Color("#FF8F00"),
		"inner": Color("#FFF8E1"),
		"pants": Color("#ECEFF1"),
		"skin": Color("#C68E67"),
		"hair": Color("#F5F5F5"),
		"beard": true,
		"glasses": true,
		"tie": false,
		"s_aura": false,
		"ult_color": Color("#FF6D00"),
		"ult_shape": "chakra",
		"face_path": "res://faces/modi.png"
	},
	"trump": {
		"name": "Donald Trump",
		"tier": "A-TIER • TARIFF TITAN",
		"ult_name": "TARIFF TSUNAMI!",
		"win_banner": "DONALD TRUMP WINS THE BRAWL!",
		"max_hp": 110,
		"speed": 4.6,
		"punch_dmg": 14,
		"kick_dmg": 19,
		"ult_dmg": 30,
		"attack_cd": 0.40,
		"shakti_mult": 1.0,
		"block_mult": 0.25,
		"suit": Color("#1A237E"),
		"inner": Color("#FFFFFF"),
		"pants": Color("#1A237E"),
		"skin": Color("#E0A882"),
		"hair": Color("#FBC02D"),
		"beard": false,
		"glasses": false,
		"tie": true,
		"s_aura": false,
		"ult_color": Color("#FFD600"),
		"ult_shape": "wall",
		"face_path": "res://faces/trump.png"
	}
}

const GRAVITY: float = 24.0
const JUMP_VEL: float = 9.4
const ARENA_LIMIT_X: float = 4.5

var camera: Camera3D
var camera_mode: int = 0
var camera_shake: float = 0.0
var hitstop_timer: float = 0.0

var crowd_nodes: Array[Node3D] = []
var crowd_phases: Array[float] = []
var crowd_base_y: Array[float] = []
var crowd_hype: float = 0.0

var two_player_mode: bool = false
var p1_choice: String = "kamakoti"
var p2_choice: String = "modi"

var p1: Dictionary = {}
var p2: Dictionary = {}
var projectiles: Array[Dictionary] = []
var sparks: Array[Dictionary] = []

var sfx_player: AudioStreamPlayer
var sfx_hit: AudioStreamWAV
var sfx_block: AudioStreamWAV
var sfx_ult: AudioStreamWAV
var sfx_ko: AudioStreamWAV

var in_menu: bool = true
var match_over: bool = false
var round_num: int = 1
var p1_rounds: int = 0
var p2_rounds: int = 0
var round_timer: float = 60.0
var banner_timer: float = 0.0
var round_reset_timer: float = 0.0

var ai_state: String = "APPROACH"
var ai_timer: float = 0.6

var prev_j: bool = false
var prev_k: bool = false
var prev_l: bool = false
var prev_u: bool = false
var prev_i: bool = false
var prev_o: bool = false
var prev_r: bool = false
var prev_c: bool = false
var prev_esc: bool = false

var hud_layer: CanvasLayer
var menu_panel: Control
var fight_hud: Control
var mode_btn: Button
var p1_name_lbl: Label
var p2_name_lbl: Label
var p1_hp_bar: ProgressBar
var p2_hp_bar: ProgressBar
var p1_shakti_bar: ProgressBar
var p2_shakti_bar: ProgressBar
var timer_lbl: Label
var round_lbl: Label
var banner_lbl: Label
var cam_mode_lbl: Label
var ctrl_lbl: Label
var p1_select_lbl: Label
var p2_select_lbl: Label


func _ready() -> void:
	_setup_audio()
	_setup_lighting_and_camera()
	_build_3d_arena_and_audience()
	_build_ui()
	_show_menu()


func _make_tone_wav(duration: float, start_freq: float, end_freq: float, noise_mix: float, vol: float) -> AudioStreamWAV:
	var mix_rate: int = 22050
	var sample_count: int = maxi(1, int(duration * float(mix_rate)))
	var pcm: PackedByteArray = PackedByteArray()
	pcm.resize(sample_count * 2)

	var phase: float = 0.0
	for i: int in range(sample_count):
		var t: float = float(i) / float(sample_count)
		var freq: float = lerpf(start_freq, end_freq, t)
		phase += (freq * TAU) / float(mix_rate)
		var env: float = (1.0 - t) * (1.0 - t)
		var tone: float = sin(phase)
		var noise: float = randf_range(-1.0, 1.0)
		var sample_f: float = lerpf(tone, noise, noise_mix) * env * vol
		var sample_i: int = clampi(int(sample_f * 32767.0), -32768, 32767)
		pcm.encode_s16(i * 2, sample_i)

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = pcm
	return wav


func _setup_audio() -> void:
	sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)
	sfx_hit = _make_tone_wav(0.11, 210.0, 65.0, 0.55, 0.55)
	sfx_block = _make_tone_wav(0.09, 520.0, 340.0, 0.20, 0.40)
	sfx_ult = _make_tone_wav(0.32, 160.0, 740.0, 0.30, 0.60)
	sfx_ko = _make_tone_wav(0.45, 300.0, 75.0, 0.45, 0.65)


func _play_sfx(stream: AudioStreamWAV) -> void:
	if stream != null:
		sfx_player.stream = stream
		sfx_player.play()


func _setup_lighting_and_camera() -> void:
	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	var sky: Sky = Sky.new()
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#0A0E24")
	sky_mat.sky_horizon_color = Color("#1F1B4B")
	sky_mat.ground_bottom_color = Color("#080810")
	sky_mat.ground_horizon_color = Color("#141226")
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#B8C2EC")
	env.ambient_light_energy = 0.75
	env_node.environment = env
	add_child(env_node)

	var dir_light: DirectionalLight3D = DirectionalLight3D.new()
	dir_light.rotation_degrees = Vector3(-38.0, 22.0, 0.0)
	dir_light.light_energy = 1.55
	dir_light.shadow_enabled = true
	add_child(dir_light)

	var front_fill: OmniLight3D = OmniLight3D.new()
	front_fill.position = Vector3(0.0, 2.3, 4.8)
	front_fill.light_color = Color("#FFFDF7")
	front_fill.light_energy = 2.4
	front_fill.omni_range = 12.0
	add_child(front_fill)

	var spot_l: OmniLight3D = OmniLight3D.new()
	spot_l.position = Vector3(-4.5, 5.2, 3.0)
	spot_l.light_color = Color("#FFAB40")
	spot_l.light_energy = 2.4
	spot_l.omni_range = 14.0
	add_child(spot_l)

	var spot_r: OmniLight3D = OmniLight3D.new()
	spot_r.position = Vector3(4.5, 5.2, 3.0)
	spot_r.light_color = Color("#40C4FF")
	spot_r.light_energy = 2.4
	spot_r.omni_range = 14.0
	add_child(spot_r)

	camera = Camera3D.new()
	camera.fov = 44.0
	camera.position = Vector3(0.0, 2.25, 6.2)
	add_child(camera)
	camera.look_at(Vector3(0.0, 1.55, 0.0), Vector3.UP)


func _make_mat(col: Color, rough: float = 0.55, emit_energy: float = 0.0) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_energy
	return m


func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _spawn_hit_sparks(world_pos: Vector3, col: Color, count: int = 8) -> void:
	var mat: StandardMaterial3D = _make_mat(col, 0.2, 2.6)
	for _i: int in range(count):
		var sp: MeshInstance3D = _add_box(self, Vector3(0.14, 0.14, 0.14), world_pos, mat)
		var vel: Vector3 = Vector3(
			randf_range(-4.5, 4.5),
			randf_range(1.2, 5.2),
			randf_range(-2.2, 2.2)
		)
		sparks.append({
			"node": sp,
			"vel": vel,
			"life": 0.28
		})


func _update_sparks(delta: float) -> void:
	for i: int in range(sparks.size() - 1, -1, -1):
		var s: Dictionary = sparks[i]
		var sp: MeshInstance3D = s["node"]
		var vel: Vector3 = s["vel"]
		var life: float = float(s["life"]) - delta
		if life <= 0.0:
			sp.queue_free()
			sparks.remove_at(i)
		else:
			vel.y -= 16.0 * delta
			sp.position += vel * delta
			sp.rotation += Vector3(8.0, 10.0, 6.0) * delta
			sp.scale = Vector3.ONE * clampf(life / 0.28, 0.1, 1.0)
			s["vel"] = vel
			s["life"] = life


func _build_3d_arena_and_audience() -> void:
	var arena_root: Node3D = Node3D.new()
	arena_root.name = "Stadium"
	add_child(arena_root)

	_add_box(arena_root, Vector3(32.0, 0.5, 24.0), Vector3(0.0, -1.05, -2.0), _make_mat(Color("#121420"), 0.9))
	_add_box(arena_root, Vector3(11.4, 0.8, 5.4), Vector3(0.0, -0.4, 0.0), _make_mat(Color("#263238"), 0.5))
	_add_box(arena_root, Vector3(10.6, 0.06, 4.6), Vector3(0.0, -0.01, 0.0), _make_mat(Color("#D7CCC8"), 0.7))

	var ring_center: MeshInstance3D = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 1.25
	cyl.bottom_radius = 1.25
	cyl.height = 0.05
	ring_center.mesh = cyl
	ring_center.material_override = _make_mat(Color("#FF9800"), 0.4, 0.4)
	ring_center.position = Vector3(0.0, 0.0, 0.0)
	arena_root.add_child(ring_center)

	var corners: Array[Vector3] = [
		Vector3(-5.3, 0.9, -2.3),
		Vector3(5.3, 0.9, -2.3),
		Vector3(-5.3, 0.9, 2.3),
		Vector3(5.3, 0.9, 2.3)
	]
	var post_mat: StandardMaterial3D = _make_mat(Color("#455A64"), 0.3)
	var cap_mat: StandardMaterial3D = _make_mat(Color("#FFAB00"), 0.2, 1.8)
	for c: Vector3 in corners:
		_add_box(arena_root, Vector3(0.24, 1.9, 0.24), c, post_mat)
		_add_box(arena_root, Vector3(0.32, 0.16, 0.32), Vector3(c.x, 1.9, c.z), cap_mat)

	var rope_colors: Array[Color] = [Color("#FF9933"), Color("#FFFFFF"), Color("#138808")]
	var rope_heights: Array[float] = [1.55, 1.05, 0.55]
	for idx: int in range(3):
		var rmat: StandardMaterial3D = _make_mat(rope_colors[idx], 0.3, 0.9)
		_add_box(arena_root, Vector3(10.6, 0.07, 0.07), Vector3(0.0, rope_heights[idx], -2.3), rmat)
		_add_box(arena_root, Vector3(0.07, 0.07, 4.6), Vector3(-5.3, rope_heights[idx], 0.0), rmat)
		_add_box(arena_root, Vector3(0.07, 0.07, 4.6), Vector3(5.3, rope_heights[idx], 0.0), rmat)

	var stand_mat: StandardMaterial3D = _make_mat(Color("#1C2237"), 0.85)
	var shirt_palette: Array[Color] = [
		Color("#EF5350"), Color("#42A5F5"), Color("#66BB6A"),
		Color("#FFA726"), Color("#AB47BC"), Color("#26C6DA"), Color("#FFEE58")
	]
	var skin_palette: Array[Color] = [Color("#C68E67"), Color("#A66E4E"), Color("#E0AC8B"), Color("#8D5524")]

	for row: int in range(3):
		var rz: float = -4.2 - float(row) * 1.45
		var ry: float = 0.25 + float(row) * 0.95
		_add_box(arena_root, Vector3(20.0, 0.9, 1.4), Vector3(0.0, ry - 0.55, rz), stand_mat)

		for col: int in range(16):
			var sx: float = -8.6 + float(col) * 1.15 + randf_range(-0.18, 0.18)
			var spec: Node3D = Node3D.new()
			spec.position = Vector3(sx, ry, rz + 0.15)
			arena_root.add_child(spec)

			var body_col: Color = shirt_palette[(row * 16 + col) % shirt_palette.size()]
			var skin_col: Color = skin_palette[(col + row) % skin_palette.size()]
			_add_box(spec, Vector3(0.46, 0.65, 0.32), Vector3(0.0, 0.35, 0.0), _make_mat(body_col, 0.7))
			_add_box(spec, Vector3(0.32, 0.32, 0.32), Vector3(0.0, 0.88, 0.0), _make_mat(skin_col, 0.6))

			crowd_nodes.append(spec)
			crowd_phases.append(randf_range(0.0, TAU))
			crowd_base_y.append(ry)

	_add_box(arena_root, Vector3(18.0, 0.35, 0.2), Vector3(0.0, 4.6, -7.8), _make_mat(Color("#FF9100"), 0.2, 2.2))


func _create_fighter(id: String, start_x: float, facing_dir: int) -> Dictionary:
	var cfg: Dictionary = ROSTER[id]
	var root: Node3D = Node3D.new()
	root.position = Vector3(start_x, 0.0, 0.0)
	add_child(root)

	var visual: Node3D = Node3D.new()
	visual.rotation.y = (PI * 0.34) if facing_dir == 1 else (-PI * 0.34)
	root.add_child(visual)

	var suit_mat: StandardMaterial3D = _make_mat(cfg["suit"], 0.55)
	var inner_mat: StandardMaterial3D = _make_mat(cfg["inner"], 0.6)
	var pants_mat: StandardMaterial3D = _make_mat(cfg["pants"], 0.65)
	var skin_mat: StandardMaterial3D = _make_mat(cfg["skin"], 0.5)
	var hair_mat: StandardMaterial3D = _make_mat(cfg["hair"], 0.7)
	var shoe_mat: StandardMaterial3D = _make_mat(Color("#1A1A1A"), 0.4)
	var glass_mat: StandardMaterial3D = _make_mat(Color("#111111"), 0.2)

	var leg_l: Node3D = Node3D.new()
	leg_l.position = Vector3(-0.17, 0.85, 0.0)
	visual.add_child(leg_l)
	_add_box(leg_l, Vector3(0.22, 0.72, 0.24), Vector3(0.0, -0.38, 0.0), pants_mat)
	_add_box(leg_l, Vector3(0.24, 0.14, 0.34), Vector3(0.0, -0.78, 0.05), shoe_mat)

	var leg_r: Node3D = Node3D.new()
	leg_r.position = Vector3(0.17, 0.85, 0.0)
	visual.add_child(leg_r)
	_add_box(leg_r, Vector3(0.22, 0.72, 0.24), Vector3(0.0, -0.38, 0.0), pants_mat)
	_add_box(leg_r, Vector3(0.24, 0.14, 0.34), Vector3(0.0, -0.78, 0.05), shoe_mat)

	_add_box(visual, Vector3(0.62, 0.82, 0.36), Vector3(0.0, 1.28, 0.0), suit_mat)
	_add_box(visual, Vector3(0.22, 0.74, 0.38), Vector3(0.0, 1.29, 0.01), inner_mat)
	if bool(cfg["tie"]):
		_add_box(visual, Vector3(0.09, 0.58, 0.40), Vector3(0.0, 1.24, 0.02), _make_mat(Color("#D50000"), 0.4))

	if bool(cfg["s_aura"]):
		_add_box(visual, Vector3(0.65, 0.09, 0.39), Vector3(0.0, 1.66, 0.0), _make_mat(Color("#00E5FF"), 0.2, 1.2))
		_add_box(visual, Vector3(0.65, 0.09, 0.39), Vector3(0.0, 0.90, 0.0), _make_mat(Color("#00E5FF"), 0.2, 1.2))

	var arm_l: Node3D = Node3D.new()
	arm_l.position = Vector3(-0.42, 1.60, 0.0)
	visual.add_child(arm_l)
	_add_box(arm_l, Vector3(0.19, 0.62, 0.19), Vector3(0.0, -0.28, 0.0), suit_mat)
	_add_box(arm_l, Vector3(0.20, 0.20, 0.20), Vector3(0.0, -0.64, 0.0), skin_mat)

	var arm_r: Node3D = Node3D.new()
	arm_r.position = Vector3(0.42, 1.60, 0.0)
	visual.add_child(arm_r)
	_add_box(arm_r, Vector3(0.19, 0.62, 0.19), Vector3(0.0, -0.28, 0.0), suit_mat)
	_add_box(arm_r, Vector3(0.20, 0.20, 0.20), Vector3(0.0, -0.64, 0.0), skin_mat)

	var head: Node3D = Node3D.new()
	head.position = Vector3(0.0, 2.02, 0.0)
	visual.add_child(head)
	_add_box(head, Vector3(0.54, 0.58, 0.50), Vector3.ZERO, skin_mat)
	_add_box(head, Vector3(0.58, 0.17, 0.54), Vector3(0.0, 0.27, -0.01), hair_mat)

	var face_path: String = String(cfg["face_path"])
	if ResourceLoader.exists(face_path):
		var tex: Texture2D = load(face_path) as Texture2D
		if tex != null:
			var f_quad: MeshInstance3D = MeshInstance3D.new()
			var qm: QuadMesh = QuadMesh.new()
			qm.size = Vector2(0.52, 0.54)
			f_quad.mesh = qm
			var fm: StandardMaterial3D = StandardMaterial3D.new()
			fm.albedo_texture = tex
			fm.roughness = 0.5
			fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			f_quad.material_override = fm
			f_quad.position = Vector3(0.0, 0.0, 0.255)
			head.add_child(f_quad)
	else:
		_add_box(head, Vector3(0.08, 0.06, 0.04), Vector3(-0.11, 0.06, 0.25), glass_mat)
		_add_box(head, Vector3(0.08, 0.06, 0.04), Vector3(0.11, 0.06, 0.25), glass_mat)
		if bool(cfg["glasses"]):
			_add_box(head, Vector3(0.15, 0.11, 0.05), Vector3(-0.11, 0.06, 0.26), _make_mat(Color("#222222"), 0.2))
			_add_box(head, Vector3(0.15, 0.11, 0.05), Vector3(0.11, 0.06, 0.26), _make_mat(Color("#222222"), 0.2))
			_add_box(head, Vector3(0.08, 0.03, 0.05), Vector3(0.0, 0.07, 0.26), glass_mat)
		if bool(cfg["beard"]):
			_add_box(head, Vector3(0.46, 0.22, 0.14), Vector3(0.0, -0.17, 0.23), hair_mat)
		else:
			_add_box(head, Vector3(0.16, 0.04, 0.04), Vector3(0.0, -0.11, 0.25), _make_mat(Color("#6D4C41"), 0.6))

	var shield: MeshInstance3D = _add_box(visual, Vector3(0.95, 1.9, 0.14), Vector3(0.0, 1.1, 0.52), _make_mat(Color("#00E676"), 0.2, 1.5))
	shield.visible = false

	var m_hp: int = int(cfg["max_hp"])
	return {
		"id": id,
		"cfg": cfg,
		"root": root,
		"visual": visual,
		"arm_l": arm_l,
		"arm_r": arm_r,
		"leg_l": leg_l,
		"leg_r": leg_r,
		"shield": shield,
		"facing": facing_dir,
		"vy": 0.0,
		"hp": m_hp,
		"max_hp": m_hp,
		"shakti": 0,
		"blocking": false,
		"action": "IDLE",
		"action_timer": 0.0,
		"cooldown": 0.0,
		"hit_applied": false,
		"stun_timer": 0.0,
		"walk_phase": 0.0
	}


func _build_ui() -> void:
	hud_layer = CanvasLayer.new()
	add_child(hud_layer)

	menu_panel = ColorRect.new()
	(menu_panel as ColorRect).color = Color(0.05, 0.06, 0.13, 0.88)
	menu_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_layer.add_child(menu_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.offset_left = -430.0
	vbox.offset_right = 430.0
	vbox.offset_top = -290.0
	vbox.offset_bottom = 290.0
	vbox.add_theme_constant_override("separation", 9)
	menu_panel.add_child(vbox)

	var title: Label = Label.new()
	title.text = "DESI SHOWDOWN 3D"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	vbox.add_child(title)

	var notice: Label = Label.new()
	notice.text = "Lighthearted IITM Showcase Edition • Prof. V. Kamakoti Unlocked as S-Tier Boss!"
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_font_size_override("font_size", 15)
	vbox.add_child(notice)

	mode_btn = Button.new()
	mode_btn.custom_minimum_size = Vector2(260.0, 38.0)
	mode_btn.pressed.connect(func() -> void:
		two_player_mode = not two_player_mode
		_refresh_menu_labels()
	)
	vbox.add_child(mode_btn)

	var cards_row: HBoxContainer = HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 24)
	vbox.add_child(cards_row)
	for fid: String in ROSTER_ORDER:
		var card_box: VBoxContainer = VBoxContainer.new()
		card_box.alignment = BoxContainer.ALIGNMENT_CENTER
		cards_row.add_child(card_box)

		var fpath: String = String(ROSTER[fid]["face_path"])
		if ResourceLoader.exists(fpath):
			var tex: Texture2D = load(fpath) as Texture2D
			if tex != null:
				var tr: TextureRect = TextureRect.new()
				tr.texture = tex
				tr.custom_minimum_size = Vector2(68.0, 68.0)
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				card_box.add_child(tr)

		var clbl: Label = Label.new()
		clbl.text = String(ROSTER[fid]["name"])
		clbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		clbl.add_theme_font_size_override("font_size", 13)
		card_box.add_child(clbl)

	p1_select_lbl = Label.new()
	p1_select_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p1_select_lbl.add_theme_font_size_override("font_size", 17)
	vbox.add_child(p1_select_lbl)

	var p1_row: HBoxContainer = HBoxContainer.new()
	p1_row.alignment = BoxContainer.ALIGNMENT_CENTER
	p1_row.add_theme_constant_override("separation", 12)
	vbox.add_child(p1_row)
	for fid: String in ROSTER_ORDER:
		var b: Button = Button.new()
		b.text = String(ROSTER[fid]["name"]) + "\n[" + String(ROSTER[fid]["tier"]) + "]"
		b.custom_minimum_size = Vector2(250.0, 50.0)
		b.pressed.connect(func() -> void:
			p1_choice = fid
			_refresh_menu_labels()
		)
		p1_row.add_child(b)

	p2_select_lbl = Label.new()
	p2_select_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p2_select_lbl.add_theme_font_size_override("font_size", 17)
	vbox.add_child(p2_select_lbl)

	var p2_row: HBoxContainer = HBoxContainer.new()
	p2_row.alignment = BoxContainer.ALIGNMENT_CENTER
	p2_row.add_theme_constant_override("separation", 12)
	vbox.add_child(p2_row)
	for fid: String in ROSTER_ORDER:
		var b2: Button = Button.new()
		b2.text = String(ROSTER[fid]["name"]) + "\n[" + String(ROSTER[fid]["tier"]) + "]"
		b2.custom_minimum_size = Vector2(250.0, 50.0)
		b2.pressed.connect(func() -> void:
			p2_choice = fid
			_refresh_menu_labels()
		)
		p2_row.add_child(b2)

	var fight_btn: Button = Button.new()
	fight_btn.text = "START 3D FIGHT!"
	fight_btn.custom_minimum_size = Vector2(260.0, 52.0)
	fight_btn.add_theme_font_size_override("font_size", 24)
	fight_btn.pressed.connect(_start_match)
	vbox.add_child(fight_btn)

	fight_hud = Control.new()
	fight_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_layer.add_child(fight_hud)

	p1_name_lbl = _make_hud_label(Vector2(36.0, 14.0), Vector2(400.0, 28.0), 18, HORIZONTAL_ALIGNMENT_LEFT)
	p1_hp_bar = _make_bar(Vector2(36.0, 44.0), Vector2(390.0, 24.0), Color("#00E676"))
	p1_shakti_bar = _make_bar(Vector2(36.0, 72.0), Vector2(310.0, 13.0), Color("#FFD600"))

	p2_name_lbl = _make_hud_label(Vector2(716.0, 14.0), Vector2(400.0, 28.0), 18, HORIZONTAL_ALIGNMENT_RIGHT)
	p2_hp_bar = _make_bar(Vector2(726.0, 44.0), Vector2(390.0, 24.0), Color("#FF1744"))
	p2_shakti_bar = _make_bar(Vector2(806.0, 72.0), Vector2(310.0, 13.0), Color("#00E5FF"))

	timer_lbl = _make_hud_label(Vector2(506.0, 12.0), Vector2(140.0, 46.0), 36, HORIZONTAL_ALIGNMENT_CENTER)
	round_lbl = _make_hud_label(Vector2(476.0, 56.0), Vector2(200.0, 24.0), 16, HORIZONTAL_ALIGNMENT_CENTER)
	cam_mode_lbl = _make_hud_label(Vector2(416.0, 80.0), Vector2(320.0, 22.0), 13, HORIZONTAL_ALIGNMENT_CENTER)
	banner_lbl = _make_hud_label(Vector2(106.0, 220.0), Vector2(940.0, 80.0), 34, HORIZONTAL_ALIGNMENT_CENTER)

	var ctrl_bg: ColorRect = ColorRect.new()
	ctrl_bg.color = Color(0.04, 0.05, 0.1, 0.72)
	ctrl_bg.position = Vector2(20.0, 610.0)
	ctrl_bg.size = Vector2(1112.0, 28.0)
	fight_hud.add_child(ctrl_bg)

	ctrl_lbl = _make_hud_label(Vector2(20.0, 612.0), Vector2(1112.0, 24.0), 12, HORIZONTAL_ALIGNMENT_CENTER)

	_refresh_menu_labels()
	_update_cam_mode_label()


func _make_hud_label(pos: Vector2, sz: Vector2, fsize: int, align: HorizontalAlignment) -> Label:
	var l: Label = Label.new()
	l.position = pos
	l.size = sz
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", fsize)
	fight_hud.add_child(l)
	return l


func _make_bar(pos: Vector2, sz: Vector2, fill_col: Color) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.position = pos
	bar.size = sz
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 100.0
	bar.show_percentage = false
	var sb_fill: StyleBoxFlat = StyleBoxFlat.new()
	sb_fill.bg_color = fill_col
	var sb_bg: StyleBoxFlat = StyleBoxFlat.new()
	sb_bg.bg_color = Color(0.12, 0.14, 0.2, 0.85)
	bar.add_theme_stylebox_override("fill", sb_fill)
	bar.add_theme_stylebox_override("background", sb_bg)
	fight_hud.add_child(bar)
	return bar


func _update_cam_mode_label() -> void:
	var names: Array[String] = ["CAM [C]: Dynamic Broadcast", "CAM [C]: Face Close-Up", "CAM [C]: Wide Arena"]
	cam_mode_lbl.text = names[camera_mode]


func _refresh_menu_labels() -> void:
	var c1: Dictionary = ROSTER[p1_choice]
	var c2: Dictionary = ROSTER[p2_choice]
	mode_btn.text = "MODE:  2P LOCAL (Click for 1P vs CPU)" if two_player_mode else "MODE:  1P vs CPU (Click for 2P Local)"
	p1_select_lbl.text = "PLAYER 1:  %s  (HP %d | SPD %.1f | PWR %d)" % [String(c1["name"]), int(c1["max_hp"]), float(c1["speed"]), int(c1["punch_dmg"])]
	var p2_prefix: String = "PLAYER 2 (P2):  " if two_player_mode else "OPPONENT (CPU):  "
	p2_select_lbl.text = p2_prefix + "%s  (HP %d | SPD %.1f | PWR %d)" % [String(c2["name"]), int(c2["max_hp"]), float(c2["speed"]), int(c2["punch_dmg"])]


func _show_menu() -> void:
	in_menu = true
	menu_panel.visible = true
	fight_hud.visible = false
	_clear_match_entities()


func _clear_match_entities() -> void:
	if p1.has("root") and is_instance_valid(p1["root"]):
		(p1["root"] as Node3D).queue_free()
	if p2.has("root") and is_instance_valid(p2["root"]):
		(p2["root"] as Node3D).queue_free()
	for pr: Dictionary in projectiles:
		if is_instance_valid(pr["node"]):
			(pr["node"] as Node3D).queue_free()
	projectiles.clear()
	for sp: Dictionary in sparks:
		if is_instance_valid(sp["node"]):
			(sp["node"] as Node3D).queue_free()
	sparks.clear()
	p1.clear()
	p2.clear()


func _start_match() -> void:
	in_menu = false
	match_over = false
	round_num = 1
	p1_rounds = 0
	p2_rounds = 0
	menu_panel.visible = false
	fight_hud.visible = true
	if two_player_mode:
		ctrl_lbl.text = "P1: A/D Move, W Jump, S Block, J/K Hit, L Shakti  |  P2: Left/Right Move, Up Jump, Down Block, U/I Hit, O Shakti  |  C Cam  |  R Rematch  |  Esc Menu"
	else:
		ctrl_lbl.text = "A/D Move  |  W/Space Jump  |  S Block  |  J Punch  |  K Kick  |  L Shakti Ultimate  |  C Camera Angle  |  R Rematch  |  Esc Menu"
	_setup_round()


func _setup_round() -> void:
	_clear_match_entities()
	p1 = _create_fighter(p1_choice, -2.2, 1)
	p2 = _create_fighter(p2_choice, 2.2, -1)
	p1_hp_bar.max_value = float(int(p1["max_hp"]))
	p2_hp_bar.max_value = float(int(p2["max_hp"]))
	round_timer = 60.0
	round_reset_timer = 0.0
	ai_state = "APPROACH"
	ai_timer = 0.6
	_show_banner("ROUND %d — FIGHT!" % round_num, 1.4)
	_update_hud()


func _show_banner(txt: String, duration: float) -> void:
	banner_lbl.text = txt
	banner_lbl.visible = true
	banner_timer = duration


func _process(delta: float) -> void:
	_animate_crowd(delta)
	_update_camera(delta)
	_update_sparks(delta)

	var esc_now: bool = Input.is_key_pressed(KEY_ESCAPE)
	if esc_now and not prev_esc and not in_menu:
		_show_menu()
	prev_esc = esc_now

	var c_now: bool = Input.is_key_pressed(KEY_C)
	if c_now and not prev_c and not in_menu:
		camera_mode = (camera_mode + 1) % 3
		_update_cam_mode_label()
	prev_c = c_now

	if in_menu:
		return

	if banner_timer > 0.0 and not match_over:
		banner_timer -= delta
		if banner_timer <= 0.0:
			banner_lbl.visible = false

	if hitstop_timer > 0.0:
		hitstop_timer -= delta
		return

	var r_now: bool = Input.is_key_pressed(KEY_R)
	if match_over:
		if r_now and not prev_r:
			_start_match()
		prev_r = r_now
		return
	prev_r = r_now

	if round_reset_timer > 0.0:
		round_reset_timer -= delta
		if round_reset_timer <= 0.0:
			round_num += 1
			_setup_round()
		return

	round_timer = maxf(0.0, round_timer - delta)
	_update_facing()
	_handle_p1(delta)
	if two_player_mode:
		_handle_p2(delta)
	else:
		_handle_ai(delta)
	_update_fighter_physics_and_anim(p1, p2, delta)
	_update_fighter_physics_and_anim(p2, p1, delta)
	_update_projectiles(delta)
	_check_round_end()
	_update_hud()


func _animate_crowd(delta: float) -> void:
	crowd_hype = maxf(0.0, crowd_hype - delta * 1.4)
	var amp: float = 0.08 + crowd_hype * 0.25
	var spd: float = 4.2 + crowd_hype * 6.0
	for i: int in range(crowd_nodes.size()):
		crowd_phases[i] += delta * spd
		var n: Node3D = crowd_nodes[i]
		n.position.y = crowd_base_y[i] + absf(sin(crowd_phases[i])) * amp


func _update_camera(delta: float) -> void:
	var mid_x: float = 0.0
	var dist_x: float = 4.0
	if not in_menu and p1.has("root") and p2.has("root"):
		var r1: Node3D = p1["root"]
		var r2: Node3D = p2["root"]
		mid_x = clampf((r1.position.x + r2.position.x) * 0.45, -1.8, 1.8)
		dist_x = absf(r1.position.x - r2.position.x)

	var desired_pos: Vector3
	var desired_look: Vector3

	if in_menu:
		desired_pos = Vector3(0.0, 2.25, 6.2)
		desired_look = Vector3(0.0, 1.55, 0.0)
	elif camera_mode == 1:
		desired_pos = Vector3(mid_x * 0.65, 2.08, 4.35)
		desired_look = Vector3(mid_x, 1.82, 0.0)
	elif camera_mode == 2:
		desired_pos = Vector3(mid_x * 0.35, 3.15, 9.6)
		desired_look = Vector3(mid_x * 0.4, 1.35, 0.0)
	else:
		var z_dist: float = clampf(4.6 + dist_x * 0.38, 4.8, 6.8)
		desired_pos = Vector3(mid_x * 0.55, 2.15, z_dist)
		desired_look = Vector3(mid_x, 1.68, 0.0)

	var shake_off: Vector3 = Vector3.ZERO
	if camera_shake > 0.0:
		camera_shake = maxf(0.0, camera_shake - delta * 3.0)
		shake_off = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * camera_shake * 0.24

	camera.position = camera.position.lerp(desired_pos, delta * 6.5) + shake_off
	camera.look_at(desired_look, Vector3.UP)


func _update_facing() -> void:
	var r1: Node3D = p1["root"]
	var r2: Node3D = p2["root"]
	if r1.position.x <= r2.position.x:
		p1["facing"] = 1
		p2["facing"] = -1
	else:
		p1["facing"] = -1
		p2["facing"] = 1


func _handle_p1(delta: float) -> void:
	var j_now: bool = Input.is_key_pressed(KEY_J)
	var k_now: bool = Input.is_key_pressed(KEY_K)
	var l_now: bool = Input.is_key_pressed(KEY_L)

	if float(p1["stun_timer"]) <= 0.0:
		var move_dir: float = 0.0
		if Input.is_key_pressed(KEY_A) or (not two_player_mode and Input.is_key_pressed(KEY_LEFT)):
			move_dir -= 1.0
		if Input.is_key_pressed(KEY_D) or (not two_player_mode and Input.is_key_pressed(KEY_RIGHT)):
			move_dir += 1.0

		p1["blocking"] = Input.is_key_pressed(KEY_S) or (not two_player_mode and Input.is_key_pressed(KEY_DOWN))
		if bool(p1["blocking"]):
			move_dir = 0.0

		var r1: Node3D = p1["root"]
		var cfg1: Dictionary = p1["cfg"]
		var spd: float = float(cfg1["speed"])
		var cd: float = float(cfg1["attack_cd"])

		if String(p1["action"]) == "IDLE":
			r1.position.x = clampf(r1.position.x + move_dir * spd * delta, -ARENA_LIMIT_X, ARENA_LIMIT_X)
			if absf(move_dir) > 0.1:
				p1["walk_phase"] = float(p1["walk_phase"]) + delta * 12.0

		var jump_pressed: bool = Input.is_key_pressed(KEY_W) or (not two_player_mode and (Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_SPACE)))
		if r1.position.y <= 0.01 and jump_pressed:
			p1["vy"] = JUMP_VEL

		if j_now and not prev_j and float(p1["cooldown"]) <= 0.0 and not bool(p1["blocking"]):
			_start_attack(p1, "PUNCH", 0.22, cd)
		elif k_now and not prev_k and float(p1["cooldown"]) <= 0.0 and not bool(p1["blocking"]):
			_start_attack(p1, "KICK", 0.30, cd + 0.10)
		elif l_now and not prev_l and int(p1["shakti"]) >= 100:
			_fire_shakti(p1)

	prev_j = j_now
	prev_k = k_now
	prev_l = l_now


func _handle_p2(delta: float) -> void:
	var u_now: bool = Input.is_key_pressed(KEY_U)
	var i_now: bool = Input.is_key_pressed(KEY_I)
	var o_now: bool = Input.is_key_pressed(KEY_O)

	if float(p2["stun_timer"]) <= 0.0:
		var move_dir: float = 0.0
		if Input.is_key_pressed(KEY_LEFT):
			move_dir -= 1.0
		if Input.is_key_pressed(KEY_RIGHT):
			move_dir += 1.0

		p2["blocking"] = Input.is_key_pressed(KEY_DOWN)
		if bool(p2["blocking"]):
			move_dir = 0.0

		var r2: Node3D = p2["root"]
		var cfg2: Dictionary = p2["cfg"]
		var spd: float = float(cfg2["speed"])
		var cd: float = float(cfg2["attack_cd"])

		if String(p2["action"]) == "IDLE":
			r2.position.x = clampf(r2.position.x + move_dir * spd * delta, -ARENA_LIMIT_X, ARENA_LIMIT_X)
			if absf(move_dir) > 0.1:
				p2["walk_phase"] = float(p2["walk_phase"]) + delta * 12.0

		if r2.position.y <= 0.01 and Input.is_key_pressed(KEY_UP):
			p2["vy"] = JUMP_VEL

		if u_now and not prev_u and float(p2["cooldown"]) <= 0.0 and not bool(p2["blocking"]):
			_start_attack(p2, "PUNCH", 0.22, cd)
		elif i_now and not prev_i and float(p2["cooldown"]) <= 0.0 and not bool(p2["blocking"]):
			_start_attack(p2, "KICK", 0.30, cd + 0.10)
		elif o_now and not prev_o and int(p2["shakti"]) >= 100:
			_fire_shakti(p2)

	prev_u = u_now
	prev_i = i_now
	prev_o = o_now


func _handle_ai(delta: float) -> void:
	if float(p2["stun_timer"]) > 0.0:
		return

	ai_timer -= delta
	var r1: Node3D = p1["root"]
	var r2: Node3D = p2["root"]
	var cfg2: Dictionary = p2["cfg"]
	var dx: float = r1.position.x - r2.position.x
	var dist: float = absf(dx)
	var spd: float = float(cfg2["speed"]) * 0.78
	var cd: float = float(cfg2["attack_cd"]) * 1.25

	p2["blocking"] = false
	if int(p2["shakti"]) >= 100 and dist > 1.8 and float(p2["cooldown"]) <= 0.0:
		_fire_shakti(p2)
		return

	match ai_state:
		"APPROACH":
			if dist > 1.35:
				r2.position.x = clampf(r2.position.x + signf(dx) * spd * delta, -ARENA_LIMIT_X, ARENA_LIMIT_X)
				p2["walk_phase"] = float(p2["walk_phase"]) + delta * 10.0
			else:
				ai_state = "ATTACK"
				ai_timer = 0.26
		"ATTACK":
			if ai_timer <= 0.0 and float(p2["cooldown"]) <= 0.0:
				if randf() < 0.55:
					_start_attack(p2, "PUNCH", 0.24, cd)
				else:
					_start_attack(p2, "KICK", 0.32, cd + 0.10)
				ai_state = "RECOVER"
				ai_timer = 0.55
		"BLOCK":
			p2["blocking"] = true
			if ai_timer <= 0.0:
				ai_state = "APPROACH"
				ai_timer = 0.45
		"RECOVER":
			if ai_timer <= 0.0:
				ai_state = "BLOCK" if randf() < 0.32 else "APPROACH"
				ai_timer = 0.5


func _start_attack(f: Dictionary, kind: String, dur: float, cd: float) -> void:
	f["action"] = kind
	f["action_timer"] = dur
	f["cooldown"] = cd
	f["hit_applied"] = false


func _fire_shakti(f: Dictionary) -> void:
	var cfg: Dictionary = f["cfg"]
	f["shakti"] = 0
	f["cooldown"] = 0.55
	_play_sfx(sfx_ult)
	_show_banner(String(cfg["ult_name"]), 1.1)
	crowd_hype = 1.0
	camera_shake = 0.8

	var root: Node3D = f["root"]
	var dir: int = int(f["facing"])
	var ult_col: Color = cfg["ult_color"]
	var shape: String = String(cfg["ult_shape"])

	var proj: MeshInstance3D = MeshInstance3D.new()
	if shape == "chakra":
		var tm: TorusMesh = TorusMesh.new()
		tm.inner_radius = 0.28
		tm.outer_radius = 0.62
		proj.mesh = tm
	elif shape == "wall":
		var bm: BoxMesh = BoxMesh.new()
		bm.size = Vector3(0.45, 1.5, 1.1)
		proj.mesh = bm
	else:
		var cm: BoxMesh = BoxMesh.new()
		cm.size = Vector3(0.92, 0.92, 0.92)
		proj.mesh = cm

	proj.material_override = _make_mat(ult_col, 0.15, 2.8)
	proj.position = Vector3(root.position.x + float(dir) * 0.9, root.position.y + 1.25, 0.0)
	add_child(proj)

	projectiles.append({
		"owner": f,
		"node": proj,
		"dir": dir,
		"speed": 11.2 if shape == "chip" else 10.2,
		"dmg": int(cfg["ult_dmg"])
	})


func _update_fighter_physics_and_anim(f: Dictionary, other: Dictionary, delta: float) -> void:
	var root: Node3D = f["root"]
	var vis: Node3D = f["visual"]
	var arm_l: Node3D = f["arm_l"]
	var arm_r: Node3D = f["arm_r"]
	var leg_l: Node3D = f["leg_l"]
	var leg_r: Node3D = f["leg_r"]
	var shield: MeshInstance3D = f["shield"]

	f["cooldown"] = maxf(0.0, float(f["cooldown"]) - delta)
	f["stun_timer"] = maxf(0.0, float(f["stun_timer"]) - delta)

	f["vy"] = float(f["vy"]) - GRAVITY * delta
	root.position.y += float(f["vy"]) * delta
	if root.position.y < 0.0:
		root.position.y = 0.0
		f["vy"] = 0.0

	var base_yaw: float = (PI * 0.34) if int(f["facing"]) == 1 else (-PI * 0.34)
	vis.rotation.y = lerpf(vis.rotation.y, base_yaw, delta * 14.0)
	shield.visible = bool(f["blocking"])

	var wp: float = float(f["walk_phase"])
	arm_l.rotation.x = sin(wp) * 0.35
	arm_r.rotation.x = -sin(wp) * 0.35
	leg_l.rotation.x = -sin(wp) * 0.45
	leg_r.rotation.x = sin(wp) * 0.45

	if bool(f["blocking"]):
		arm_l.rotation.x = -1.1
		arm_r.rotation.x = -1.1

	var act: String = String(f["action"])
	if act != "IDLE":
		f["action_timer"] = float(f["action_timer"]) - delta
		if act == "PUNCH":
			arm_r.rotation.x = -1.55
		elif act == "KICK":
			leg_r.rotation.x = -1.45

		if not bool(f["hit_applied"]) and float(f["action_timer"]) < 0.15:
			f["hit_applied"] = true
			var r_other: Node3D = other["root"]
			var reach: float = 1.55 if act == "PUNCH" else 1.85
			var dx: float = absf(root.position.x - r_other.position.x)
			var dy: float = absf(root.position.y - r_other.position.y)
			if dx <= reach and dy <= 1.2:
				var cfg: Dictionary = f["cfg"]
				var final_dmg: int = int(cfg["punch_dmg"]) if act == "PUNCH" else int(cfg["kick_dmg"])
				_apply_damage(f, other, final_dmg, 0.55 * float(int(f["facing"])))

		if float(f["action_timer"]) <= 0.0:
			f["action"] = "IDLE"


func _update_projectiles(delta: float) -> void:
	for i: int in range(projectiles.size() - 1, -1, -1):
		var pr: Dictionary = projectiles[i]
		var node: MeshInstance3D = pr["node"]
		var owner_f: Dictionary = pr["owner"]
		var target_f: Dictionary = p2 if owner_f == p1 else p1
		var target_root: Node3D = target_f["root"]

		node.position.x += float(int(pr["dir"])) * float(pr["speed"]) * delta
		node.rotation.z += delta * 9.0
		node.rotation.y += delta * 5.0

		var hit_x: float = absf(node.position.x - target_root.position.x)
		var hit_y: float = absf(node.position.y - (target_root.position.y + 1.1))
		if hit_x < 0.85 and hit_y < 1.15:
			_apply_damage(owner_f, target_f, int(pr["dmg"]), 1.15 * float(int(pr["dir"])))
			node.queue_free()
			projectiles.remove_at(i)
		elif absf(node.position.x) > 7.5:
			node.queue_free()
			projectiles.remove_at(i)


func _apply_damage(attacker: Dictionary, defender: Dictionary, dmg: int, knockback: float) -> void:
	var blocked: bool = bool(defender["blocking"])
	var def_cfg: Dictionary = defender["cfg"]
	var atk_cfg: Dictionary = attacker["cfg"]
	var b_mult: float = float(def_cfg["block_mult"])
	var s_mult_atk: float = float(atk_cfg["shakti_mult"])
	var s_mult_def: float = float(def_cfg["shakti_mult"])

	var dealt: int = maxi(2, int(round(float(dmg) * b_mult))) if blocked else dmg
	defender["hp"] = maxi(0, int(defender["hp"]) - dealt)
	attacker["shakti"] = mini(100, int(round(float(int(attacker["shakti"])) + (8.0 if blocked else 20.0) * s_mult_atk)))
	defender["shakti"] = mini(100, int(round(float(int(defender["shakti"])) + 12.0 * s_mult_def)))

	var d_root: Node3D = defender["root"]
	d_root.position.x = clampf(d_root.position.x + knockback * (0.35 if blocked else 1.0), -ARENA_LIMIT_X, ARENA_LIMIT_X)

	var spark_pos: Vector3 = Vector3(d_root.position.x, d_root.position.y + 1.25, 0.15)
	if blocked:
		_play_sfx(sfx_block)
		_spawn_hit_sparks(spark_pos, Color("#00E676"), 5)
	else:
		_play_sfx(sfx_hit)
		_spawn_hit_sparks(spark_pos, atk_cfg["ult_color"], 10)
		defender["stun_timer"] = 0.18
		hitstop_timer = 0.045
		camera_shake = 0.65
		crowd_hype = minf(1.0, crowd_hype + 0.45)
		if defender == p2 and not two_player_mode and randf() < 0.4:
			ai_state = "BLOCK"
			ai_timer = 0.55


func _check_round_end() -> void:
	var p1_hp: int = int(p1["hp"])
	var p2_hp: int = int(p2["hp"])
	if p1_hp > 0 and p2_hp > 0 and round_timer > 0.0:
		return

	_play_sfx(sfx_ko)
	if p1_hp >= p2_hp:
		p1_rounds += 1
		_show_banner("K.O.! " + String((p1["cfg"] as Dictionary)["name"]) + " WINS ROUND!", 1.8)
	else:
		p2_rounds += 1
		_show_banner("K.O.! " + String((p2["cfg"] as Dictionary)["name"]) + " WINS ROUND!", 1.8)

	crowd_hype = 1.0
	if p1_rounds >= 2:
		match_over = true
		_show_banner(String((p1["cfg"] as Dictionary)["win_banner"]) + " (R)", 99.0)
	elif p2_rounds >= 2:
		match_over = true
		_show_banner(String((p2["cfg"] as Dictionary)["win_banner"]) + " (R)", 99.0)
	else:
		round_reset_timer = 2.0


func _update_hud() -> void:
	if not p1.has("cfg") or not p2.has("cfg"):
		return
	var c1: Dictionary = p1["cfg"]
	var c2: Dictionary = p2["cfg"]
	p1_name_lbl.text = "%s (%d/%d HP) [%d/2]" % [String(c1["name"]), int(p1["hp"]), int(p1["max_hp"]), p1_rounds]
	p2_name_lbl.text = "[%d/2] %s (%d/%d HP)" % [p2_rounds, String(c2["name"]), int(p2["hp"]), int(p2["max_hp"])]
	p1_hp_bar.value = float(int(p1["hp"]))
	p2_hp_bar.value = float(int(p2["hp"]))
	p1_shakti_bar.value = float(int(p1["shakti"]))
	p2_shakti_bar.value = float(int(p2["shakti"]))
	timer_lbl.text = str(int(ceilf(round_timer)))
	round_lbl.text = "ROUND " + str(round_num)
