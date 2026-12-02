extends Node2D

@onready var floor_rect: ColorRect = $ArenaFloor
@onready var player: ColorRect = $Player
@onready var enemy: ColorRect = $Enemy
@onready var hitbox: ColorRect = $PlayerHitbox
@onready var shakti_wave: ColorRect = $ShaktiWave
@onready var status_label: Label = $HUD/StatusLabel

const GRAVITY: float = 1400.0
const MOVE_SPEED: float = 340.0
const JUMP_VELOCITY: float = -580.0

var ground_y: float = 480.0
var player_vy: float = 0.0
var player_hp: int = 100
var player_shakti: int = 0
var facing: int = 1
var attack_timer: float = 0.0
var attack_cooldown: float = 0.0

var enemy_hp: int = 100
var enemy_state: String = "APPROACH"
var enemy_timer: float = 0.8
var enemy_hit_cooldown: float = 0.0

var active_shakti: bool = false
var shakti_x: float = 0.0
var shakti_dir: int = 1
var game_over: bool = false
var result_text: String = ""

func _ready() -> void:
	ground_y = floor_rect.position.y
	hitbox.visible = false
	shakti_wave.visible = false
	_reset_match()
	_update_hud()

func _reset_match() -> void:
	player.position = Vector2(260.0, ground_y - player.size.y)
	enemy.position = Vector2(760.0, ground_y - enemy.size.y)
	player_vy = 0.0
	player_hp = 100
	player_shakti = 0
	facing = 1
	attack_timer = 0.0
	attack_cooldown = 0.0
	enemy_hp = 100
	enemy_state = "APPROACH"
	enemy_timer = 0.8
	enemy_hit_cooldown = 0.0
	active_shakti = false
	shakti_wave.visible = false
	hitbox.visible = false
	game_over = false
	result_text = ""

func _process(delta: float) -> void:
	if game_over:
		if Input.is_key_pressed(KEY_R):
			_reset_match()
			_update_hud()
		return

	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	enemy_hit_cooldown = maxf(0.0, enemy_hit_cooldown - delta)

	_handle_player(delta)
	_update_shakti(delta)
	_update_enemy(delta)
	_check_end()
	_update_hud()

func _handle_player(delta: float) -> void:
	var dir: int = 0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir += 1

	if dir != 0:
		facing = dir
		player.position.x += float(dir) * MOVE_SPEED * delta
		player.position.x = clampf(player.position.x, floor_rect.position.x, floor_rect.position.x + floor_rect.size.x - player.size.x)

	var on_ground: bool = player.position.y + player.size.y >= ground_y - 0.5
	if on_ground and (Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_SPACE)):
		player_vy = JUMP_VELOCITY

	player_vy += GRAVITY * delta
	player.position.y += player_vy * delta
	if player.position.y + player.size.y >= ground_y:
		player.position.y = ground_y - player.size.y
		player_vy = 0.0

	if (Input.is_key_pressed(KEY_J) or Input.is_key_pressed(KEY_Z)) and attack_cooldown <= 0.0:
		attack_timer = 0.16
		attack_cooldown = 0.35
		hitbox.visible = true
		var hx: float = player.position.x + player.size.x if facing == 1 else player.position.x - hitbox.size.x
		hitbox.position = Vector2(hx, player.position.y + 18.0)
		if _rects_overlap(hitbox.position, hitbox.size, enemy.position, enemy.size):
			_damage_enemy(14, 18.0 * float(facing))
			player_shakti = mini(100, player_shakti + 25)

	if (Input.is_key_pressed(KEY_K) or Input.is_key_pressed(KEY_X)) and player_shakti >= 100 and not active_shakti:
		player_shakti = 0
		active_shakti = true
		shakti_dir = facing
		shakti_x = player.position.x + (player.size.x if facing == 1 else -shakti_wave.size.x)
		shakti_wave.position = Vector2(shakti_x, player.position.y + 14.0)
		shakti_wave.visible = true

	if attack_timer > 0.0:
		attack_timer -= delta
		if attack_timer <= 0.0:
			hitbox.visible = false

func _update_shakti(delta: float) -> void:
	if not active_shakti:
		return
	shakti_wave.position.x += float(shakti_dir) * 680.0 * delta
	if _rects_overlap(shakti_wave.position, shakti_wave.size, enemy.position, enemy.size):
		_damage_enemy(35, 65.0 * float(shakti_dir))
		active_shakti = false
		shakti_wave.visible = false
	elif shakti_wave.position.x < floor_rect.position.x - 100.0 or shakti_wave.position.x > floor_rect.position.x + floor_rect.size.x + 100.0:
		active_shakti = false
		shakti_wave.visible = false

func _update_enemy(delta: float) -> void:
	enemy_timer -= delta
	var dx: float = player.position.x - enemy.position.x
	var abs_dx: float = absf(dx)

	match enemy_state:
		"APPROACH":
			enemy.color = Color("#FF1744")
			if abs_dx > 85.0:
				enemy.position.x += signf(dx) * 190.0 * delta
			else:
				enemy_state = "ATTACK"
				enemy_timer = 0.45
		"ATTACK":
			enemy.color = Color("#FF9100")
			if enemy_timer <= 0.0:
				if absf(player.position.x - enemy.position.x) < 95.0 and absf(player.position.y - enemy.position.y) < 55.0:
					_damage_player(12)
				enemy_state = "RECOVER"
				enemy_timer = 0.65
		"BLOCK":
			enemy.color = Color("#00E676")
			if enemy_timer <= 0.0:
				enemy_state = "APPROACH"
				enemy_timer = 0.5
		"RECOVER":
			enemy.color = Color("#8E24AA")
			if enemy_timer <= 0.0:
				enemy_state = "APPROACH"
				enemy_timer = 0.4

	enemy.position.x = clampf(enemy.position.x, floor_rect.position.x, floor_rect.position.x + floor_rect.size.x - enemy.size.x)

func _damage_enemy(dmg: int, knockback: float) -> void:
	if enemy_hit_cooldown > 0.0:
		return
	enemy_hit_cooldown = 0.15
	if enemy_state == "BLOCK":
		enemy_hp = maxi(0, enemy_hp - int(float(dmg) * 0.25))
		enemy_state = "APPROACH"
		enemy_timer = 0.3
	else:
		enemy_hp = maxi(0, enemy_hp - dmg)
		enemy.position.x = clampf(enemy.position.x + knockback, floor_rect.position.x, floor_rect.position.x + floor_rect.size.x - enemy.size.x)
		if randf() < 0.35 and enemy_state != "ATTACK":
			enemy_state = "BLOCK"
			enemy_timer = 0.55

func _damage_player(dmg: int) -> void:
	player_hp = maxi(0, player_hp - dmg)
	player_shakti = mini(100, player_shakti + 15)

func _check_end() -> void:
	if enemy_hp <= 0:
		game_over = true
		result_text = "YOU WIN! Press R to Rematch"
	elif player_hp <= 0:
		game_over = true
		result_text = "GAME OVER! Press R to Rematch"

func _update_hud() -> void:
	var base: String = "Player HP: %d | Enemy HP: %d | Shakti: %d%%\nMove: A/D or Arrows | Jump: W/Space | Punch: J | Shakti (100%%): K" % [player_hp, enemy_hp, player_shakti]
	if game_over:
		status_label.text = result_text + "\n" + base
	else:
		status_label.text = base

func _rects_overlap(pos_a: Vector2, size_a: Vector2, pos_b: Vector2, size_b: Vector2) -> bool:
	return pos_a.x < pos_b.x + size_b.x and pos_a.x + size_a.x > pos_b.x and pos_a.y < pos_b.y + size_b.y and pos_a.y + size_a.y > pos_b.y
