extends Node2D

const Rules = preload("res://game_rules.gd")
const Model = preload("res://run_model.gd")
const HERO: Texture2D = preload("res://hero_scrapper.svg")
const ENEMY_SLUG: Texture2D = preload("res://enemy_scrapslug.svg")
const ENEMY_PIZZA: Texture2D = preload("res://enemy_pizzabiter.svg")
const ENEMY_SODA: Texture2D = preload("res://enemy_soda_imp.svg")
const ENEMY_BOSS: Texture2D = preload("res://enemy_roastboss.svg")
const ICON_NAILGUN: Texture2D = preload("res://weapon_nailgun.svg")
const ICON_SHOTGUN: Texture2D = preload("res://weapon_shotgun.svg")
const ICON_BAT: Texture2D = preload("res://weapon_bat.svg")
const ENEMY_PICKLE: Texture2D = preload("res://enemy_pickle_punk.svg")
const ENEMY_MUSHROOM: Texture2D = preload("res://enemy_mushroom_marauder.svg")
const ENEMY_MUSTARD: Texture2D = preload("res://enemy_mustard_mortar.svg")
const ICON_MINE: Texture2D = preload("res://weapon_tinmine.svg")
const ICON_ROCKET: Texture2D = preload("res://weapon_canlauncher.svg")
const ICON_CRATE: Texture2D = preload("res://supply_crate.svg")
const GEM_SPRITE: Texture2D = preload("res://gem_crystal.svg")
const SCRAP_SPRITE: Texture2D = preload("res://scrap_bolt.svg")
const AMBIENCE_GRASS: Texture2D = preload("res://wasteland_grass.svg")
const AMBIENCE_WEED: Texture2D = preload("res://wasteland_tumbleweed.svg")
const AMBIENCE_TREE: Texture2D = preload("res://wasteland_scrap_tree.svg")
const AMBIENCE_LEAF: Texture2D = preload("res://wasteland_leaf.svg")

var model = Model.new()
var mode := "title"
var selected_starter := "nailgun"
var paused := false
var clock := 0.0
var shake_time := 0.0
var shake_amount := 0.0
var screen_message := ""
var message_time := 0.0
var mouse_position := Vector2.ZERO
var touch_move_index := -1
var touch_move_origin := Vector2.ZERO
var touch_move_axis := Vector2.ZERO
var touch_aim_index := -1
var touch_aim_axis := Vector2.ZERO
var joystick_active := false
var settings_open := false
var settings_from_pause := false
var kill_freeze_seconds := 0.052
var combo_hit_threshold := 3
var combo_kill_threshold := 3
var screen_shake_enabled := true
var world_zoom := 1.0
var world_center := Vector2.ZERO
var world_transform_active := false
var visual_aim_direction: Vector2 = Vector2.RIGHT
var ambient_decor: Array[Dictionary] = []
var wind_leaves: Array[Dictionary] = []
var ambient_rng := RandomNumberGenerator.new()
var wind_player: AudioStreamPlayer
var footsteps_player: AudioStreamPlayer
var music_player: AudioStreamPlayer
var garage_player: AudioStreamPlayer
var supply_player: AudioStreamPlayer
var shot_player: AudioStreamPlayer
var impact_player: AudioStreamPlayer
var gem_player: AudioStreamPlayer
var parry_player: AudioStreamPlayer
var dash_player: AudioStreamPlayer
var blur_rect: ColorRect
var blur_material: ShaderMaterial
var upgrade_transition_phase := "none"
var upgrade_transition_elapsed := 0.0
var upgrade_transition_target_mode := "play"
var wave_clear_flash := 0.0
var wave_clear_number := 1
var wave_clear_gems := 0
var wave_clear_scrap := 0
var last_audio_shot_serial := 0
var last_audio_hit_serial := 0
var last_audio_gem_serial := 0
var last_audio_supply_serial := 0
var last_audio_parry_serial := 0
var last_audio_dash_serial := 0
var last_audio_hit_clock := -10.0
var footstep_clock := 0.12
var hud_health_smooth := 100.0
var hud_xp_smooth := 0.0
var hud_scrap_smooth := 0.0
var hud_remaining_smooth := 0.0
var card_hover_mix: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
var card_buy_flash: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
var upgrade_enter_clock := 0.0

func _ready() -> void:
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_load_settings()
	model.screen_size = get_viewport_rect().size
	var blur_layer := CanvasLayer.new()
	blur_layer.layer = 20
	add_child(blur_layer)
	var back_copy := BackBufferCopy.new()
	back_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	blur_layer.add_child(back_copy)
	blur_rect = ColorRect.new()
	blur_rect.name = "UpgradeBlurAndGarageDoor"
	blur_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blur_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blur_material = ShaderMaterial.new()
	blur_material.shader = load("res://upgrade_blur.gdshader") as Shader
	blur_rect.material = blur_material
	blur_layer.add_child(blur_rect)
	var fx_layer := CanvasLayer.new()
	fx_layer.layer = 30
	add_child(fx_layer)
	var vignette := ColorRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader_material := ShaderMaterial.new()
	shader_material.shader = load("res://screen_fx.gdshader") as Shader
	vignette.material = shader_material
	fx_layer.add_child(vignette)
	_setup_ambience_audio()
	_update_screen_fx(get_viewport_rect().size)
	queue_redraw()
func _generate_ambient_map() -> void:
	ambient_decor.clear()
	wind_leaves.clear()
	ambient_rng.randomize()
	for i in range(108):
		var pos := Vector2(ambient_rng.randf_range(-Rules.ARENA_HALF.x, Rules.ARENA_HALF.x), ambient_rng.randf_range(-Rules.ARENA_HALF.y, Rules.ARENA_HALF.y))
		if pos.length_squared() < 280.0 * 280.0 and ambient_rng.randf() < 0.72:
			continue
		var tint := Color(0.90 + ambient_rng.randf() * 0.10, 0.91 + ambient_rng.randf() * 0.08, 0.80 + ambient_rng.randf() * 0.15, 1.0)
		ambient_decor.append({"kind":"grass", "pos":pos, "scale":ambient_rng.randf_range(0.55, 1.25), "phase":ambient_rng.randf_range(0.0, TAU), "rotation":ambient_rng.randf_range(-0.2, 0.2), "velocity":Vector2.ZERO, "tint":tint})
	for i in range(18):
		var pos := Vector2(ambient_rng.randf_range(-Rules.ARENA_HALF.x + 70.0, Rules.ARENA_HALF.x - 70.0), ambient_rng.randf_range(-Rules.ARENA_HALF.y + 70.0, Rules.ARENA_HALF.y - 70.0))
		var tint := Color(0.87 + ambient_rng.randf() * 0.13, 0.88 + ambient_rng.randf() * 0.11, 0.76 + ambient_rng.randf() * 0.18, 1.0)
		ambient_decor.append({"kind":"tree", "pos":pos, "scale":ambient_rng.randf_range(0.62, 1.10), "phase":ambient_rng.randf_range(0.0, TAU), "rotation":0.0, "velocity":Vector2.ZERO, "tint":tint})
	for i in range(6):
		var angle := ambient_rng.randf_range(0.0, TAU)
		var pos := Vector2(ambient_rng.randf_range(-Rules.ARENA_HALF.x, Rules.ARENA_HALF.x), ambient_rng.randf_range(-Rules.ARENA_HALF.y, Rules.ARENA_HALF.y))
		var velocity := Vector2.from_angle(angle) * ambient_rng.randf_range(12.0, 30.0)
		ambient_decor.append({"kind":"weed", "pos":pos, "scale":ambient_rng.randf_range(0.75, 1.18), "phase":ambient_rng.randf_range(0.0, TAU), "rotation":ambient_rng.randf_range(0.0, TAU), "velocity":velocity, "tint":Color.WHITE})
	for i in range(28):
		var pos := Vector2(ambient_rng.randf_range(-Rules.ARENA_HALF.x, Rules.ARENA_HALF.x), ambient_rng.randf_range(-Rules.ARENA_HALF.y, Rules.ARENA_HALF.y))
		wind_leaves.append({"pos":pos, "phase":ambient_rng.randf_range(0.0, TAU), "rotation":ambient_rng.randf_range(0.0, TAU), "spin":ambient_rng.randf_range(-2.5, 2.5), "speed":ambient_rng.randf_range(32.0, 92.0), "scale":ambient_rng.randf_range(0.72, 1.35)})

func _update_ambience_motion(delta: float) -> void:
	var wind := Vector2(cos(clock * 0.13), sin(clock * 0.09) * 0.45).normalized()
	for decor in ambient_decor:
		if str(decor["kind"]) != "weed":
			continue
		var pos: Vector2 = decor["pos"]
		var velocity: Vector2 = decor["velocity"]
		var side := Vector2(-wind.y, wind.x) * sin(clock * 0.8 + float(decor["phase"])) * 9.0
		pos += (velocity + wind * 18.0 + side) * delta
		if pos.x > Rules.ARENA_HALF.x + 50.0:
			pos.x = -Rules.ARENA_HALF.x - 50.0
		elif pos.x < -Rules.ARENA_HALF.x - 50.0:
			pos.x = Rules.ARENA_HALF.x + 50.0
		if pos.y > Rules.ARENA_HALF.y + 50.0:
			pos.y = -Rules.ARENA_HALF.y - 50.0
		elif pos.y < -Rules.ARENA_HALF.y - 50.0:
			pos.y = Rules.ARENA_HALF.y + 50.0
		decor["pos"] = pos
		decor["rotation"] = float(decor["rotation"]) + velocity.length() * delta * 0.035
	for leaf in wind_leaves:
		var pos: Vector2 = leaf["pos"]
		var speed: float = float(leaf["speed"])
		var flutter := Vector2(-wind.y, wind.x) * sin(clock * 2.0 + float(leaf["phase"])) * 28.0
		pos += (wind * speed + flutter) * delta
		if pos.x > Rules.ARENA_HALF.x + 35.0:
			pos.x = -Rules.ARENA_HALF.x - 35.0
		elif pos.x < -Rules.ARENA_HALF.x - 35.0:
			pos.x = Rules.ARENA_HALF.x + 35.0
		if pos.y > Rules.ARENA_HALF.y + 35.0:
			pos.y = -Rules.ARENA_HALF.y - 35.0
		elif pos.y < -Rules.ARENA_HALF.y - 35.0:
			pos.y = Rules.ARENA_HALF.y + 35.0
		leaf["pos"] = pos
		leaf["rotation"] = float(leaf["rotation"]) + float(leaf["spin"]) * delta

func _update_ambience_audio(delta: float) -> void:
	var speed: float = clampf(model.player_velocity.length() / 360.0, 0.0, 1.0)
	if speed < 0.10:
		return
	footstep_clock -= delta
	if footstep_clock > 0.0:
		return
	footstep_clock = lerpf(0.47, 0.255, speed)
	if footsteps_player != null:
		footsteps_player.pitch_scale = ambient_rng.randf_range(0.92, 1.08)
		footsteps_player.volume_db = lerpf(-24.0, -15.0, speed)
		footsteps_player.play()
	var trail: Vector2 = -model.player_velocity.normalized()
	model._add_effect(model.player_position + trail * 22.0, "footstep_dust", 0.42, 18.0 + speed * 7.0)

func _tween_weapon_aim(delta: float) -> void:
	var weapon: Dictionary = model.primary_weapon()
	var desired: Vector2 = _combat_direction()
	if not weapon.is_empty() and str(weapon["kind"]) == "bat" and float(weapon["swing_time"]) > 0.0:
		desired = weapon["swing_direction"]
	if desired.length_squared() < 0.001:
		return
	var current_angle := visual_aim_direction.angle()
	var target_angle := desired.angle()
	visual_aim_direction = Vector2.from_angle(lerp_angle(current_angle, target_angle, 1.0 - exp(-13.0 * delta))).normalized()

func _update_presentation_tweens(delta: float) -> void:
	var weight := 1.0 - exp(-12.0 * delta)
	hud_health_smooth = lerpf(hud_health_smooth, float(model.player_health), weight)
	hud_xp_smooth = lerpf(hud_xp_smooth, float(model.xp), weight)
	hud_scrap_smooth = lerpf(hud_scrap_smooth, float(model.scrap), weight)
	hud_remaining_smooth = lerpf(hud_remaining_smooth, float(model.remaining_enemies()), weight)
	for i in range(3):
		var target := 0.0
		if mode == "upgrade" and i < model.offer_cards.size() and _upgrade_card_rect(get_viewport_rect().size, i).has_point(mouse_position):
			target = 1.0
		card_hover_mix[i] = move_toward(card_hover_mix[i], target, delta * 7.0)
		card_buy_flash[i] = maxf(0.0, card_buy_flash[i] - delta * 1.7)

func _setup_ambience_audio() -> void:
	wind_player = AudioStreamPlayer.new()
	wind_player.name = "WastelandWind"
	wind_player.stream = _make_wind_stream()
	wind_player.volume_db = -26.0
	add_child(wind_player)
	wind_player.play()
	footsteps_player = AudioStreamPlayer.new()
	footsteps_player.name = "SoftFootsteps"
	footsteps_player.stream = _make_footstep_stream()
	footsteps_player.volume_db = -20.0
	add_child(footsteps_player)
	music_player = AudioStreamPlayer.new()
	music_player.name = "FireTheme"
	music_player.stream = _make_fire_theme_stream()
	music_player.volume_db = -22.0
	add_child(music_player)
	music_player.play()
	garage_player = AudioStreamPlayer.new()
	garage_player.stream = _make_sfx_stream("garage")
	garage_player.volume_db = -10.0
	add_child(garage_player)
	supply_player = AudioStreamPlayer.new()
	supply_player.stream = _make_sfx_stream("supply")
	supply_player.volume_db = -8.0
	add_child(supply_player)
	shot_player = AudioStreamPlayer.new()
	shot_player.stream = _make_sfx_stream("shot")
	shot_player.volume_db = -22.0
	add_child(shot_player)
	impact_player = AudioStreamPlayer.new()
	impact_player.stream = _make_sfx_stream("impact")
	impact_player.volume_db = -17.0
	add_child(impact_player)
	gem_player = AudioStreamPlayer.new()
	gem_player.stream = _make_sfx_stream("gem")
	gem_player.volume_db = -14.0
	add_child(gem_player)
	parry_player = AudioStreamPlayer.new()
	parry_player.stream = _make_sfx_stream("parry")
	parry_player.volume_db = -8.0
	add_child(parry_player)
	dash_player = AudioStreamPlayer.new()
	dash_player.stream = _make_sfx_stream("dash")
	dash_player.volume_db = -13.0
	add_child(dash_player)

func _process_audio_events() -> void:
	if model.audio_shot_serial != last_audio_shot_serial:
		last_audio_shot_serial = model.audio_shot_serial
		shot_player.pitch_scale = ambient_rng.randf_range(0.92, 1.08)
		shot_player.play()
	if model.audio_hit_serial != last_audio_hit_serial:
		last_audio_hit_serial = model.audio_hit_serial
		if clock - last_audio_hit_clock > 0.07:
			last_audio_hit_clock = clock
			impact_player.pitch_scale = ambient_rng.randf_range(0.88, 1.14)
			impact_player.play()
	if model.audio_gem_serial != last_audio_gem_serial:
		last_audio_gem_serial = model.audio_gem_serial
		gem_player.pitch_scale = ambient_rng.randf_range(0.94, 1.12)
		gem_player.play()
	if model.audio_supply_serial != last_audio_supply_serial:
		last_audio_supply_serial = model.audio_supply_serial
		supply_player.pitch_scale = ambient_rng.randf_range(0.95, 1.05)
		supply_player.play()
	if model.audio_parry_serial != last_audio_parry_serial:
		last_audio_parry_serial = model.audio_parry_serial
		parry_player.pitch_scale = ambient_rng.randf_range(0.94, 1.08)
		parry_player.play()
	if model.audio_dash_serial != last_audio_dash_serial:
		last_audio_dash_serial = model.audio_dash_serial
		dash_player.pitch_scale = ambient_rng.randf_range(0.94, 1.08)
		dash_player.play()

func _make_fire_theme_stream() -> AudioStreamWAV:
	var rate := 16000
	var beat := 60.0 / 108.0
	var step_duration := beat * 0.5
	var notes := [440.0, 0.0, 523.25, 659.25, 523.25, 440.0, 392.0, 0.0, 329.63, 392.0, 440.0, 523.25, 440.0, 0.0, 329.63, 293.66, 261.63, 0.0, 329.63, 392.0, 523.25, 392.0, 329.63, 0.0, 293.66, 349.23, 392.0, 440.0, 392.0, 329.63, 293.66, 0.0]
	var bass_notes := [110.0, 82.41, 98.0, 73.42]
	var frames := int(rate * beat * 16.0)
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	var noise := RandomNumberGenerator.new()
	noise.randomize()
	for i in range(frames):
		var t := float(i) / float(rate)
		var step := int(t / step_duration) % notes.size()
		var note: float = notes[step]
		var local_step := fposmod(t, step_duration)
		var envelope := minf(1.0, local_step * 40.0) * exp(-local_step * 3.8)
		var lead := 0.0
		if note > 0.0:
			lead = (sin(TAU * note * t) + sin(TAU * note * 2.0 * t) * 0.30 + sin(TAU * note * 3.0 * t) * 0.12) * envelope * 0.20
		var bar_index := int(t / (beat * 4.0)) % bass_notes.size()
		var bass := sin(TAU * bass_notes[bar_index] * t) * 0.12
		var beat_phase := fposmod(t, beat)
		var beat_index := int(t / beat) % 4
		var kick := sin(TAU * (72.0 - beat_phase * 85.0) * beat_phase) * exp(-beat_phase * 22.0) * 0.20
		var snare := 0.0
		if beat_index == 2:
			snare = noise.randf_range(-1.0, 1.0) * exp(-beat_phase * 34.0) * 0.035
		var edge := minf(1.0, minf(float(i) / 700.0, float(frames - i - 1) / 700.0))
		var sample_value := clampf((lead + bass + kick + snare) * edge, -0.75, 0.75)
		var sample := int(sample_value * 32767.0) & 65535
		bytes[i * 2] = sample & 255
		bytes[i * 2 + 1] = (sample >> 8) & 255
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = frames
	stream.data = bytes
	return stream

func _make_sfx_stream(kind: String) -> AudioStreamWAV:
	var rate := 16000
	var duration: float = 0.18
	if kind == "garage":
		duration = 0.62
	elif kind == "supply":
		duration = 0.46
	elif kind == "parry":
		duration = 0.30
	elif kind == "dash":
		duration = 0.20
	elif kind == "shot":
		duration = 0.12
	elif kind == "impact":
		duration = 0.24
	var frames := int(rate * duration)
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	var noise := RandomNumberGenerator.new()
	noise.randomize()
	var filtered := 0.0
	for i in range(frames):
		var t := float(i) / float(rate)
		filtered = lerpf(filtered, noise.randf_range(-1.0, 1.0), 0.18)
		var envelope := exp(-t * (4.8 if kind == "garage" else 10.0)) * clampf(t * 40.0, 0.0, 1.0)
		var tone := 0.0
		if kind == "garage":
			var sweep := 82.0 + 34.0 * sin(TAU * t * 1.5)
			tone = sin(TAU * sweep * t) * 0.26 + sin(TAU * 43.0 * t) * 0.20
			tone += sin(TAU * 390.0 * t) * exp(-absf(fposmod(t, 0.085) - 0.025) * 100.0) * 0.05
		elif kind == "supply":
			var note := 660.0 + 330.0 * sin(TAU * 2.8 * t)
			tone = (sin(TAU * note * t) + sin(TAU * note * 2.0 * t) * 0.24) * 0.22
			tone += filtered * exp(-t * 6.0) * 0.08
		elif kind == "gem":
			var note := 780.0 + 320.0 * (1.0 - t / duration)
			tone = (sin(TAU * note * t) + sin(TAU * note * 2.0 * t) * 0.22) * 0.24
		elif kind == "shot":
			tone = filtered * 0.55 + sin(TAU * (105.0 - 35.0 * t / duration) * t) * 0.22
		elif kind == "parry":
			var sweep := 440.0 + 860.0 * (1.0 - t / duration)
			tone = sin(TAU * sweep * t) * exp(-t * 6.0) * 0.30 + sin(TAU * sweep * 1.5 * t) * exp(-t * 8.0) * 0.12
			tone += filtered * exp(-t * 11.0) * 0.10
		elif kind == "dash":
			var sweep := 180.0 + 420.0 * (1.0 - t / duration)
			tone = sin(TAU * sweep * t) * exp(-t * 13.0) * 0.24 + filtered * exp(-t * 18.0) * 0.24
		else:
			tone = filtered * 0.42 + sin(TAU * 92.0 * t) * exp(-t * 16.0) * 0.25
		var sample_value := clampf(tone * envelope, -0.9, 0.9)
		var sample := int(sample_value * 32767.0) & 65535
		bytes[i * 2] = sample & 255
		bytes[i * 2 + 1] = (sample >> 8) & 255
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = bytes
	return stream

func _make_wind_stream() -> AudioStreamWAV:
	var rate := 12000
	var frames := rate * 6
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	var noise := RandomNumberGenerator.new()
	noise.randomize()
	var filtered := 0.0
	for i in range(frames):
		var t := float(i) / float(rate)
		filtered = lerpf(filtered, noise.randf_range(-1.0, 1.0), 0.035)
		var gust := 0.45 + 0.24 * sin(TAU * t / 5.7) + 0.12 * sin(TAU * t / 2.8)
		var edge := minf(1.0, minf(float(i) / 500.0, float(frames - i - 1) / 500.0))
		var sample_value := clampf((filtered * 0.75 + noise.randf_range(-1.0, 1.0) * 0.025) * gust * edge, -1.0, 1.0)
		var sample := int(sample_value * 32767.0) & 65535
		bytes[i * 2] = sample & 255
		bytes[i * 2 + 1] = (sample >> 8) & 255
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = frames
	stream.data = bytes
	return stream

func _make_footstep_stream() -> AudioStreamWAV:
	var rate := 16000
	var frames := int(rate * 0.17)
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	var noise := RandomNumberGenerator.new()
	noise.randomize()
	var filtered := 0.0
	for i in range(frames):
		var t := float(i) / float(rate)
		filtered = lerpf(filtered, noise.randf_range(-1.0, 1.0), 0.22)
		var envelope := exp(-t * 21.0) * clampf(t * 85.0, 0.0, 1.0)
		var thud := sin(TAU * 58.0 * t) * exp(-t * 25.0)
		var sample_value := clampf((filtered * 0.23 + thud * 0.18) * envelope, -1.0, 1.0)
		var sample := int(sample_value * 32767.0) & 65535
		bytes[i * 2] = sample & 255
		bytes[i * 2 + 1] = (sample >> 8) & 255
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = bytes
	return stream

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load("user://crumbageddon.settings") == OK:
		kill_freeze_seconds = clampf(float(config.get_value("juice", "kill_freeze", 0.052)), 0.0, 0.12)
		combo_hit_threshold = clampi(int(config.get_value("juice", "multi_hit", 3)), 2, 6)
		combo_kill_threshold = clampi(int(config.get_value("juice", "multi_kill", 3)), 2, 6)
		screen_shake_enabled = bool(config.get_value("juice", "screen_shake", true))

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("juice", "kill_freeze", kill_freeze_seconds)
	config.set_value("juice", "multi_hit", combo_hit_threshold)
	config.set_value("juice", "multi_kill", combo_kill_threshold)
	config.set_value("juice", "screen_shake", screen_shake_enabled)
	config.save("user://crumbageddon.settings")
	model.kill_hitstop = kill_freeze_seconds
	model.multihit_threshold = combo_hit_threshold
	model.multikill_threshold = combo_kill_threshold

func _adjust_setting(option: int, step: int) -> void:
	if option == 0:
		kill_freeze_seconds = clampf(kill_freeze_seconds + float(step) * 0.01, 0.0, 0.12)
	elif option == 1:
		combo_hit_threshold = clampi(combo_hit_threshold + step, 2, 6)
	elif option == 2:
		combo_kill_threshold = clampi(combo_kill_threshold + step, 2, 6)
	_save_settings()

func _on_viewport_size_changed() -> void:
	model.screen_size = get_viewport_rect().size
	queue_redraw()

func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_advance_upgrade_transition(dt)
	var slow_scale := 1.0
	if upgrade_transition_phase == "returning":
		var return_progress := clampf(upgrade_transition_elapsed / 0.92, 0.0, 1.0)
		var eased_return := 1.0 - pow(1.0 - return_progress, 3.0)
		slow_scale = lerpf(0.12, 1.0, eased_return)
	clock += dt * slow_scale
	shake_time = maxf(0.0, shake_time - dt)
	message_time = maxf(0.0, message_time - dt)
	wave_clear_flash = maxf(0.0, wave_clear_flash - dt)
	_update_presentation_tweens(dt)
	if mode == "play" and not paused and upgrade_transition_phase in ["none", "returning"]:
		var sim_dt := dt * slow_scale
		model.screen_size = get_viewport_rect().size
		_update_ambience_motion(sim_dt)
		_update_ambience_audio(sim_dt)
		_tween_weapon_aim(sim_dt)
		if model.hitstop_time > 0.0:
			model.hitstop_time = maxf(0.0, model.hitstop_time - sim_dt)
		else:
			var old_health: float = model.player_health
			var old_kills: int = model.total_kills
			var old_level: int = model.level
			var old_impact: int = model.impact_pulse
			model.update(sim_dt, _movement_input(), _aim_input())
			_process_audio_events()
			if model.level > old_level:
				_set_message(model.last_mastery_message + "  •  LEVEL %02d" % model.level)
			if model.player_health < old_health:
				shake_time = 0.24
				shake_amount = 10.0 if screen_shake_enabled else 0.0
			elif model.impact_pulse > old_impact:
				shake_time = 0.24
				shake_amount = 9.0 if screen_shake_enabled else 0.0
			elif model.total_kills > old_kills:
				shake_time = maxf(shake_time, 0.10)
				shake_amount = maxf(shake_amount, 3.5) if screen_shake_enabled else 0.0
		if model.dead:
			mode = "gameover"
			upgrade_transition_phase = "none"
		elif model.store_pending:
			_open_upgrade_menu()
		elif model.wave_complete:
			wave_clear_flash = 1.45
			wave_clear_number = model.wave
			wave_clear_gems = model.last_wave_gem_reward
			wave_clear_scrap = model.last_wave_scrap_reward
			_advance_wave()
	_update_screen_fx(get_viewport_rect().size)
	queue_redraw()
func _movement_input() -> Vector2:
	var axis := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		axis.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		axis.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		axis.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		axis.y += 1.0
	if touch_move_index >= 0:
		axis += touch_move_axis
	return axis.limit_length(1.0)

func _aim_input() -> Vector2:
	if touch_aim_index >= 0:
		return touch_aim_axis.limit_length(1.0)
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		return (mouse_position - get_viewport_rect().size * 0.5).limit_length(1.0)
	return Vector2.ZERO

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_position = event.position
	elif event is InputEventMouseButton and event.pressed:
		mouse_position = event.position
		if event.button_index == MOUSE_BUTTON_LEFT:
			_handle_click(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if settings_open:
				settings_open = false
			elif mode == "play":
				paused = not paused
		elif event.keycode == KEY_SPACE and mode == "play" and not paused:
			model.request_dash(_movement_input())
		elif event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
			if mode == "title":
				_start_run()
			elif mode == "upgrade":
				_skip_upgrade()
			elif mode == "shop":
				_leave_shop()
			elif mode == "gameover" or mode == "victory":
				_to_title()
	elif event is InputEventScreenTouch:
		var view := get_viewport_rect().size
		if event.pressed:
			if _dash_button_rect(view).has_point(event.position):
				pass
			elif event.position.x < view.x * 0.52 and touch_move_index < 0:
				touch_move_index = event.index
				touch_move_origin = event.position
				touch_move_axis = Vector2.ZERO
			elif event.position.x >= view.x * 0.52 and touch_aim_index < 0:
				touch_aim_index = event.index
				touch_aim_axis = (event.position - view * 0.5).limit_length(1.0)
		else:
			if event.index == touch_move_index:
				touch_move_index = -1
				touch_move_axis = Vector2.ZERO
			if event.index == touch_aim_index:
				touch_aim_index = -1
				touch_aim_axis = Vector2.ZERO
			_handle_click(event.position)
	elif event is InputEventScreenDrag:
		if event.index == touch_move_index:
			touch_move_axis = ((event.position - touch_move_origin) / 78.0).limit_length(1.0)
		elif event.index == touch_aim_index:
			touch_aim_axis = (event.position - get_viewport_rect().size * 0.5).limit_length(1.0)

func _handle_click(point: Vector2) -> void:
	var view := get_viewport_rect().size
	if settings_open:
		if _settings_close_rect(view).has_point(point):
			settings_open = false
			if not settings_from_pause:
				paused = false
			return
		for option in range(3):
			if _settings_minus_rect(view, option).has_point(point):
				_adjust_setting(option, -1)
				return
			if _settings_plus_rect(view, option).has_point(point):
				_adjust_setting(option, 1)
				return
		if _settings_shake_rect(view).has_point(point):
			screen_shake_enabled = not screen_shake_enabled
			_save_settings()
			return
		return
	if mode == "title":
		if _settings_title_rect(view).has_point(point):
			settings_open = true
			settings_from_pause = false
			return
		if _lobby_upgrade_rect(view).has_point(point):
			var permanent_cost := model.permanent_damage_cost()
			if model.buy_permanent_damage_upgrade():
				_set_message("ALL TOOLS  +5%% PERMANENT DAMAGE  •  %d%% TOTAL" % model.permanent_damage_percent())
			else:
				_set_message("ARMORY MASTERED" if permanent_cost <= 0 else "NEED %d MORE SCRAP FOR THE ARMORY" % maxi(0, permanent_cost - model.banked_scrap))
			return
		for i in range(5):
			if _menu_card_rect(view, i).has_point(point):
				var id := _menu_weapon_id(i)
				if model.unlocked_ids.has(id):
					selected_starter = id
				else:
					_set_message("UNLOCK THIS TOOL AT A MILESTONE SHOP")
				return
		if _menu_start_rect(view).has_point(point):
			_start_run()
		return
	if mode == "play" and not paused:
		if _dash_button_rect(view).has_point(point):
			model.request_dash(_movement_input())
			return
		if _pause_button_rect(view).has_point(point):
			paused = true
			return
	if mode == "play" and paused:
		if _pause_settings_rect(view).has_point(point):
			settings_open = true
			settings_from_pause = true
		elif _pause_resume_rect(view).has_point(point):
			paused = false
		elif _pause_title_rect(view).has_point(point):
			_to_title()
		return
	if mode == "upgrade":
		if upgrade_transition_phase != "none":
			return
		if _upgrade_player_tab_rect(view).has_point(point):
			model.select_upgrade_player()
			return
		for weapon_tab_index in range(model.weapons.size()):
			if _upgrade_tab_rect(view, weapon_tab_index + 1).has_point(point):
				model.select_upgrade_weapon(weapon_tab_index)
				return
		for card_index in range(3):
			if _upgrade_card_rect(view, card_index).has_point(point):
				if model.buy_offer(card_index):
					card_buy_flash[card_index] = 1.0
					_set_message("UPGRADE BOUGHT  •  %d SCRAP LEFT" % model.scrap)
				elif bool(model.offer_cards[card_index].get("bought", false)):
					_set_message("THAT UPGRADE IS ALREADY IN YOUR KIT")
				else:
					_set_message("NEED %d MORE SCRAP" % maxi(0, int(model.offer_cards[card_index]["cost"]) - model.scrap))
				return
		if _reroll_rect(view).has_point(point):
			if model.reroll_offers():
				card_buy_flash.fill(0.0)
			else:
				_set_message("A REROLL COSTS 2 SCRAP")
			return
		if _skip_rect(view).has_point(point):
			_skip_upgrade()
		return
	if mode == "shop":
		for i in range(mini(3, model.shop_options.size())):
			if _shop_card_rect(view, i).has_point(point):
				if not model.buy_shop_weapon(i):
					_set_message("SAVE A FEW MORE SCRAP")
				return
		if _shop_continue_rect(view).has_point(point):
			_leave_shop()
		return
	if mode == "gameover":
		if _retry_rect(view).has_point(point):
			_start_run()
		elif _title_rect(view).has_point(point):
			_to_title()
		return
	if mode == "victory":
		if _title_rect(view).has_point(point):
			_to_title()

func _menu_weapon_id(index: int) -> String:
	var ids := ["nailgun", "shotgun", "bat", "tinmine", "canlauncher"]
	return ids[index]

func _start_run() -> void:
	model.start_run(selected_starter)
	model.kill_hitstop = kill_freeze_seconds
	model.multihit_threshold = combo_hit_threshold
	model.multikill_threshold = combo_kill_threshold
	_generate_ambient_map()
	visual_aim_direction = Vector2.RIGHT
	footstep_clock = 0.12
	hud_health_smooth = model.player_health
	hud_xp_smooth = model.xp
	hud_scrap_smooth = model.scrap
	hud_remaining_smooth = model.remaining_enemies()
	card_hover_mix.fill(0.0)
	card_buy_flash.fill(0.0)
	mode = "play"
	paused = false
	upgrade_transition_phase = "none"
	upgrade_transition_elapsed = 0.0
	wave_clear_flash = 0.0
	last_audio_shot_serial = model.audio_shot_serial
	last_audio_hit_serial = model.audio_hit_serial
	last_audio_gem_serial = model.audio_gem_serial
	last_audio_supply_serial = model.audio_supply_serial
	last_audio_parry_serial = model.audio_parry_serial
	last_audio_dash_serial = model.audio_dash_serial
	shake_time = 0.28
	shake_amount = 4.0
	touch_move_index = -1
	touch_aim_index = -1
func _to_title() -> void:
	model.bank_run_scrap()
	mode = "title"
	paused = false
	touch_move_index = -1
	touch_aim_index = -1

func _open_upgrade_menu() -> void:
	model.level_pending = false
	model.store_pending = false
	model.roll_upgrade_offers()
	upgrade_enter_clock = clock
	mode = "upgrade"
	upgrade_transition_phase = "enter"
	upgrade_transition_elapsed = 0.0
	if garage_player != null:
		garage_player.pitch_scale = 1.04
		garage_player.play()

func _begin_upgrade_exit(target_mode: String) -> void:
	upgrade_transition_target_mode = target_mode
	upgrade_transition_phase = "closing"
	upgrade_transition_elapsed = 0.0
	if garage_player != null:
		garage_player.pitch_scale = 0.88
		garage_player.play()

func _advance_upgrade_transition(dt: float) -> void:
	if upgrade_transition_phase == "enter":
		upgrade_transition_elapsed += dt
		if upgrade_transition_elapsed >= 0.72:
			upgrade_transition_phase = "none"
			upgrade_transition_elapsed = 0.0
	elif upgrade_transition_phase == "closing":
		upgrade_transition_elapsed += dt
		if upgrade_transition_elapsed >= 0.42:
			mode = upgrade_transition_target_mode
			upgrade_transition_elapsed = 0.0
			if mode == "play":
				upgrade_transition_phase = "returning"
			else:
				upgrade_transition_phase = "none"
	elif upgrade_transition_phase == "returning":
		upgrade_transition_elapsed += dt
		if upgrade_transition_elapsed >= 0.92:
			upgrade_transition_phase = "none"
			upgrade_transition_elapsed = 0.0

func _update_screen_fx(view: Vector2) -> void:
	if blur_material == null or blur_rect == null or view.x <= 0.0 or view.y <= 0.0:
		return
	var blur_strength := 0.0
	var dim_strength := 0.0
	var preserve_panel := false
	var door_visible := false
	var door_bounds := Vector2(-1.0, 0.0)
	if mode == "upgrade":
		blur_strength = 0.96
		dim_strength = 0.14
		preserve_panel = true
	if upgrade_transition_phase == "enter":
		blur_strength = 0.96
		dim_strength = 0.14
		preserve_panel = true
		door_visible = true
		var enter_p := clampf(upgrade_transition_elapsed / 0.72, 0.0, 1.0)
		var enter_ease := 1.0 - pow(1.0 - enter_p, 3.0)
		door_bounds = Vector2(-enter_ease, 1.0 - enter_ease)
	elif upgrade_transition_phase == "closing":
		blur_strength = 0.96
		dim_strength = 0.14
		preserve_panel = true
		door_visible = true
		var close_p := clampf(upgrade_transition_elapsed / 0.42, 0.0, 1.0)
		var close_ease := close_p * close_p * (3.0 - 2.0 * close_p)
		door_bounds = Vector2(close_ease - 1.0, close_ease)
	elif upgrade_transition_phase == "returning":
		var return_p := clampf(upgrade_transition_elapsed / 0.92, 0.0, 1.0)
		var return_ease := 1.0 - pow(1.0 - return_p, 3.0)
		blur_strength = 1.0 - return_p
		dim_strength = 0.14 * (1.0 - return_p)
		door_visible = true
		door_bounds = Vector2(-return_ease, 1.0 - return_ease)
	var clear_rect := Rect2(20.0 / view.x, 40.0 / view.y, (view.x - 40.0) / view.x, (view.y - 80.0) / view.y)
	blur_material.set_shader_parameter("blur_strength", blur_strength)
	blur_material.set_shader_parameter("dim_strength", dim_strength)
	blur_material.set_shader_parameter("clear_rect", Vector4(clear_rect.position.x, clear_rect.position.y, clear_rect.end.x, clear_rect.end.y))
	blur_material.set_shader_parameter("preserve_rect", preserve_panel)
	blur_material.set_shader_parameter("garage_visible", door_visible)
	blur_material.set_shader_parameter("garage_bounds", door_bounds)
	blur_rect.visible = blur_strength > 0.001 or door_visible

func _advance_wave() -> void:
	if model.advance_wave():
		mode = "play"
		paused = false
		if model.level_pending:
			_open_upgrade_menu()
	else:
		mode = "victory"
		upgrade_transition_phase = "none"
func _skip_upgrade() -> void:
	if upgrade_transition_phase != "none":
		return
	_after_upgrade()
func _after_upgrade() -> void:
	model.finish_shop()
	_begin_upgrade_exit("play")
func _leave_shop() -> void:
	model.finish_shop()
	if model.level_pending:
		model.level_pending = false
		model.roll_upgrade_offers()
		upgrade_enter_clock = clock
		mode = "upgrade"
	else:
		mode = "play"
func _set_message(value: String) -> void:
	screen_message = value
	message_time = 1.8

func _menu_start_rect(view: Vector2) -> Rect2:
	return Rect2(view.x * 0.5 - 190.0, view.y - 112.0, 380.0, 70.0)

func _lobby_upgrade_rect(view: Vector2) -> Rect2:
	return Rect2(42.0, view.y - 142.0, 332.0, 84.0)

func _menu_card_rect(view: Vector2, index: int) -> Rect2:
	var width: float = minf(170.0, maxf(112.0, (view.x - 350.0 - 48.0) / 5.0))
	var gap := 12.0
	var left := maxf(295.0, (view.x - (width * 5.0 + gap * 4.0)) * 0.5 + 108.0)
	return Rect2(left + float(index) * (width + gap), 307.0, width, 200.0)

func _reroll_rect(view: Vector2) -> Rect2:
	return Rect2(view.x * 0.5 - 244.0, view.y - 114.0, 220.0, 60.0)

func _skip_rect(view: Vector2) -> Rect2:
	return Rect2(view.x * 0.5 + 24.0, view.y - 114.0, 220.0, 60.0)

func _shop_card_rect(view: Vector2, index: int) -> Rect2:
	var width := minf(292.0, (view.x - 170.0) / 3.3)
	var gap := 22.0
	var left := (view.x - (width * 3.0 + gap * 2.0)) * 0.5
	return Rect2(left + float(index) * (width + gap), view.y * 0.35, width, 245.0)

func _shop_continue_rect(view: Vector2) -> Rect2:
	return Rect2(view.x * 0.5 - 185.0, view.y - 101.0, 370.0, 62.0)



func _dash_button_rect(view: Vector2) -> Rect2:
	return Rect2(view.x - 216.0, 126.0, 126.0, 48.0)

func _pause_button_rect(view: Vector2) -> Rect2:
	return Rect2(view.x - 74.0, 126.0, 52.0, 52.0)

func _pause_resume_rect(view: Vector2) -> Rect2:
	return Rect2(view.x * 0.5 - 165.0, view.y * 0.57, 330.0, 62.0)

func _pause_title_rect(view: Vector2) -> Rect2:
	return Rect2(view.x * 0.5 - 165.0, view.y * 0.76, 330.0, 54.0)

func _retry_rect(view: Vector2) -> Rect2:
	return Rect2(view.x * 0.5 - 190.0, view.y * 0.66, 380.0, 64.0)

func _title_rect(view: Vector2) -> Rect2:
	return Rect2(view.x * 0.5 - 180.0, view.y * 0.76, 360.0, 54.0)

func _settings_title_rect(view: Vector2) -> Rect2:
	return Rect2(view.x - 176.0, 34.0, 138.0, 42.0)

func _pause_settings_rect(view: Vector2) -> Rect2:
	return Rect2(view.x * 0.5 - 165.0, view.y * 0.66, 330.0, 54.0)

func _settings_panel_rect(view: Vector2) -> Rect2:
	return Rect2(view.x * 0.5 - 350.0, view.y * 0.5 - 265.0, 700.0, 530.0)

func _settings_close_rect(view: Vector2) -> Rect2:
	return Rect2(view.x * 0.5 - 150.0, view.y * 0.5 + 181.0, 300.0, 58.0)

func _settings_minus_rect(view: Vector2, index: int) -> Rect2:
	return Rect2(view.x * 0.5 + 176.0, view.y * 0.5 - 109.0 + float(index) * 75.0, 48.0, 42.0)

func _settings_plus_rect(view: Vector2, index: int) -> Rect2:
	return Rect2(view.x * 0.5 + 234.0, view.y * 0.5 - 109.0 + float(index) * 75.0, 48.0, 42.0)

func _settings_shake_rect(view: Vector2) -> Rect2:
	return Rect2(view.x * 0.5 - 270.0, view.y * 0.5 + 121.0, 540.0, 46.0)

func _upgrade_card_rect(view: Vector2, index: int) -> Rect2:
	var gap := 14.0
	var left := 366.0
	var width := maxf(190.0, (view.x - left - 56.0 - gap * 2.0) / 3.0)
	return Rect2(left + float(index) * (width + gap), 226.0, width, minf(300.0, view.y - 348.0))

func _upgrade_tab_rect(view: Vector2, index: int) -> Rect2:
	var count := maxi(1, model.weapons.size() + 1)
	var gap := 10.0
	var available := view.x - 104.0
	var width := minf(230.0, (available - gap * float(count - 1)) / float(count))
	var row_width := width * float(count) + gap * float(count - 1)
	var left := (view.x - row_width) * 0.5
	return Rect2(left + float(index) * (width + gap), 158.0, width, 48.0)

func _upgrade_player_tab_rect(view: Vector2) -> Rect2:
	return _upgrade_tab_rect(view, 0)

func _draw_player_upgrade_tab(view: Vector2) -> void:
	var rect := _upgrade_player_tab_rect(view)
	var selected: bool = model.upgrade_is_player
	var edge := Color("#f0bd52") if selected else Color("#5b7772")
	_draw_panel(rect, Color("#43504d") if selected else Color("#263337"), edge, 3.0 if selected else 1.5)
	_label("SCRAPPER", Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 19.0), 12, Color("#fff1ca") if selected else Color("#b5c3b9"), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 12.0)
	_label("PLAYER LV %d" % model.player_upgrade_level, Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 39.0), 10, Color("#f0c967") if selected else Color("#839890"), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 12.0)

func _draw() -> void:
	var view := get_viewport_rect().size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	_draw_backdrop(view)
	if mode == "title":
		_draw_title(view)
		if settings_open:
			_draw_settings(view)
		return
	_draw_world(view)
	_draw_hud(view)
	if settings_open:
		_draw_settings(view)
	elif paused:
		_draw_pause(view)
	elif mode == "upgrade":
		_draw_upgrade(view)
	elif mode == "shop":
		_draw_shop(view)
	elif mode == "gameover":
		_draw_game_over(view)
	elif mode == "victory":
		_draw_victory(view)
	if message_time > 0.0:
		_draw_message(view)
func _draw_backdrop(view: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, view), Color("#18212a"))
	for i in range(7):
		var radius := 120.0 + float(i) * 62.0
		var alpha := 0.022 - float(i) * 0.0015
		draw_circle(Vector2(view.x * 0.5, view.y * 0.36), radius, Color(0.15, 0.8, 0.68, alpha))
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.02, 0.04, 0.055, 0.16))

func _draw_title(view: Vector2) -> void:
	var panel := Rect2(26.0, 20.0, view.x - 52.0, view.y - 40.0)
	_draw_panel(panel, Color("#27333a"), Color("#f0bd52"))
	_label("WASTELAND SNACK SURVIVOR", Vector2(view.x * 0.5, 66.0), 16, Color("#83d8c6"), HORIZONTAL_ALIGNMENT_CENTER, view.x)
	_label("CRUMBAGEDDON", Vector2(view.x * 0.5, 126.0), 54, Color("#fff1c8"), HORIZONTAL_ALIGNMENT_CENTER, view.x)
	_label("THE LAST LUNCH BREAK", Vector2(view.x * 0.5, 160.0), 17, Color("#ffb96a"), HORIZONTAL_ALIGNMENT_CENTER, view.x)
	_draw_icon(HERO, Vector2(170.0, 369.0), Vector2(226.0, 226.0), sin(clock * 2.0) * 0.035, Color.WHITE, 1.0 + sin(clock * 4.0) * 0.025)
	_label("SCRAPPER", Vector2(170.0, 508.0), 19, Color("#fff1c8"), HORIZONTAL_ALIGNMENT_CENTER, 180.0)
	_label("WASD / STICK TO DODGE", Vector2(170.0, 540.0), 13, Color("#b5c3b9"), HORIZONTAL_ALIGNMENT_CENTER, 210.0)
	_label("TOOLS FIRE ON THEIR OWN", Vector2(170.0, 558.0), 13, Color("#b5c3b9"), HORIZONTAL_ALIGNMENT_CENTER, 210.0)
	_label("CHOOSE YOUR STARTER TOOL", Vector2(view.x * 0.66, 260.0), 15, Color("#a5c4b8"), HORIZONTAL_ALIGNMENT_CENTER, view.x * 0.64)
	for i in range(5):
		_draw_loadout_card(view, i)
	var armory := _lobby_upgrade_rect(view)
	_draw_button(armory, "", Color("#40564e"), Color("#f0c967"), 14)
	_draw_icon(SCRAP_SPRITE, Vector2(armory.position.x + 34.0, armory.position.y + 42.0), Vector2(27.0, 27.0), sin(clock * 3.0) * 0.05)
	_label("JUNKYARD ARMORY", Vector2(armory.position.x + 190.0, armory.position.y + 25.0), 13, Color("#d6edcf"), HORIZONTAL_ALIGNMENT_CENTER, 260.0)
	_label("ALL TOOLS  +5% DAMAGE", Vector2(armory.position.x + 190.0, armory.position.y + 47.0), 14, Color("#fff1c8"), HORIZONTAL_ALIGNMENT_CENTER, 260.0)
	var armory_status := "ARMORY MASTERED" if model.permanent_damage_cost() <= 0 else "%d%% BONUS  •  %d SCRAP BANKED  •  NEXT %d" % [model.permanent_damage_percent(), model.banked_scrap, model.permanent_damage_cost()]
	_label(armory_status, Vector2(armory.position.x + 190.0, armory.position.y + 68.0), 11, Color("#e0c779"), HORIZONTAL_ALIGNMENT_CENTER, 260.0)
	_draw_button(_menu_start_rect(view), "DROP INTO THE WASTELAND", Color("#f0bd52"), Color("#322b1c"), 22)
	_label("AUTO-AIM  •  RIGHT-CLICK / SECOND TOUCH TO AIM  •  ESC TO PAUSE", Vector2(view.x * 0.5, view.y - 19.0), 12, Color("#91a39f"), HORIZONTAL_ALIGNMENT_CENTER, view.x)
	_draw_button(_settings_title_rect(view), "SETTINGS", Color("#42544f"), Color("#fff0c8"), 13)

func _draw_loadout_card(view: Vector2, index: int) -> void:
	var id := _menu_weapon_id(index)
	var weapon: Dictionary = Rules.WEAPONS[id]
	var card := _menu_card_rect(view, index)
	var unlocked: bool = model.unlocked_ids.has(id)
	var selected: bool = id == selected_starter
	var fill := Color("#344148") if unlocked else Color("#232b31")
	var accent := Color("#f0bd52") if selected else Color("#59706e")
	_draw_panel(card, fill, accent if unlocked else Color("#465158"), 4 if selected else 2)
	var icon := _weapon_texture(id)
	_draw_icon(icon, Vector2(card.position.x + card.size.x * 0.5, card.position.y + 66.0), Vector2(92.0, 92.0), sin(clock * 1.9 + float(index)) * 0.07, Color(1.0, 1.0, 1.0, 1.0 if unlocked else 0.30), 1.0 + sin(clock * 4.0 + float(index)) * 0.02)
	_label(str(weapon["name"]), Vector2(card.position.x + card.size.x * 0.5, card.position.y + 133.0), 13, Color("#fff0c8") if unlocked else Color("#81908e"), HORIZONTAL_ALIGNMENT_CENTER, card.size.x - 12.0)
	_label(str(weapon["tagline"]), Vector2(card.position.x + card.size.x * 0.5, card.position.y + 157.0), 11, Color("#b6c5bb") if unlocked else Color("#67736f"), HORIZONTAL_ALIGNMENT_CENTER, card.size.x - 14.0)
	if not unlocked:
		_draw_badge(Rect2(card.position.x + 8.0, card.position.y + card.size.y - 27.0, card.size.x - 16.0, 20.0), "MILESTONE SHOP", Color("#263038"), Color("#f2c65f"), 10)
	elif selected:
		_draw_badge(Rect2(card.position.x + 8.0, card.position.y + card.size.y - 27.0, card.size.x - 16.0, 20.0), "EQUIPPED", Color("#f0bd52"), Color("#352c1c"), 10)

func _draw_world(view: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, view), Color("#242e32"))
	world_zoom = 1.0
	if model.impact_zoom_time > 0.0:
		var progress := 1.0 - clampf(model.impact_zoom_time / 0.22, 0.0, 1.0)
		world_zoom = 1.0 + 0.075 * sin(progress * PI)
	world_center = view * 0.5
	world_transform_active = true
	draw_set_transform(world_center * (1.0 - world_zoom), 0.0, Vector2(world_zoom, world_zoom))
	var camera: Vector2 = model.player_position - view * 0.5
	var shake := Vector2.ZERO
	if shake_time > 0.0:
		var strength := shake_amount * shake_time / 0.24
		shake = Vector2(sin(clock * 84.0), cos(clock * 71.0)) * strength
	camera -= shake
	var arena := Rect2(-Rules.ARENA_HALF, Rules.ARENA_HALF * 2.0)
	var screen_arena := Rect2(arena.position - camera, arena.size)
	draw_rect(screen_arena, Color("#65726d"))
	var tile_size := 96
	var gx_start := int(floor(camera.x / float(tile_size))) * tile_size
	var gy_start := int(floor(camera.y / float(tile_size))) * tile_size
	for gy in range(gy_start, int(camera.y + view.y) + tile_size, tile_size):
		for gx in range(gx_start, int(camera.x + view.x) + tile_size, tile_size):
			if gx < -int(Rules.ARENA_HALF.x) or gx >= int(Rules.ARENA_HALF.x) or gy < -int(Rules.ARENA_HALF.y) or gy >= int(Rules.ARENA_HALF.y):
				continue
			var parity := int(abs(float(gx) / float(tile_size)) + abs(float(gy) / float(tile_size))) % 2
			var tile_color := Color("#6a7771") if parity == 0 else Color("#626f69")
			var screen_tile := Rect2(Vector2(float(gx), float(gy)) - camera, Vector2(tile_size, tile_size))
			draw_rect(screen_tile, tile_color)
			var scuff := Vector2(20.0 + float((gx * 13 + gy * 7) % 46), 24.0 + float((gy * 5 + gx * 11) % 48))
			draw_line(screen_tile.position + scuff, screen_tile.position + scuff + Vector2(14.0, -6.0), Color("#758078"), 2.0, true)
			if parity == 0:
				draw_circle(screen_tile.position + Vector2(70.0, 22.0), 2.0, Color("#515d58"))
	for i in range(82):
		var hx := absf(sin(float(i) * 127.1) * 43758.5)
		var hy := absf(sin(float(i) * 269.5 + 4.2) * 96321.9)
		var world_pos := Vector2(fposmod(hx, Rules.ARENA_HALF.x * 2.0) - Rules.ARENA_HALF.x, fposmod(hy, Rules.ARENA_HALF.y * 2.0) - Rules.ARENA_HALF.y)
		var screen_pos: Vector2 = world_pos - camera
		if screen_pos.x < -18.0 or screen_pos.x > view.x + 18.0 or screen_pos.y < -18.0 or screen_pos.y > view.y + 18.0:
			continue
		draw_line(screen_pos, screen_pos + Vector2(7.0 + float(i % 5), -3.0), Color("#4c5853"), 3.0, true)
		if i % 4 == 0:
			draw_circle(screen_pos + Vector2(9.0, 7.0), 2.5, Color("#879082"))
	draw_rect(screen_arena, Color("#28343a"), false, 18.0, true)
	_draw_ambience(camera, view)
	_draw_arena_marks(screen_arena)
	_draw_pickups(camera)
	_draw_event_beacon(camera)
	_draw_mines(camera)
	_draw_enemies(camera)
	_draw_projectiles(camera)
	_draw_effects(camera)
	_draw_damage_numbers(camera)
	_draw_player(camera, view)
	world_transform_active = false
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_ambience(camera: Vector2, view: Vector2) -> void:
	for decor in ambient_decor:
		var world_pos: Vector2 = decor["pos"]
		var p: Vector2 = world_pos - camera
		var scale_value: float = float(decor["scale"])
		if p.x < -150.0 or p.x > view.x + 150.0 or p.y < -160.0 or p.y > view.y + 160.0:
			continue
		var phase: float = float(decor["phase"])
		var angle := sin(clock * 1.8 + phase) * 0.06
		var tint: Color = decor["tint"]
		match str(decor["kind"]):
			"grass":
				_draw_icon(AMBIENCE_GRASS, p, Vector2(44.0, 34.0) * scale_value, angle, tint, 1.0 + sin(clock * 3.0 + phase) * 0.06)
			"tree":
				draw_circle(p + Vector2(0.0, 38.0 * scale_value), 19.0 * scale_value, Color("#17212a", 0.23))
				_draw_icon(AMBIENCE_TREE, p, Vector2(82.0, 104.0) * scale_value, angle * 0.55, tint, 1.0 + sin(clock * 1.5 + phase) * 0.025)
			"weed":
				draw_circle(p + Vector2(0.0, 17.0 * scale_value), 19.0 * scale_value, Color("#17212a", 0.25))
				_draw_icon(AMBIENCE_WEED, p, Vector2(51.0, 51.0) * scale_value, float(decor["rotation"]), Color.WHITE, 1.0 + sin(clock * 5.0 + phase) * 0.05)
	for leaf in wind_leaves:
		var leaf_screen: Vector2 = leaf["pos"] - camera
		if leaf_screen.x < -40.0 or leaf_screen.x > view.x + 40.0 or leaf_screen.y < -40.0 or leaf_screen.y > view.y + 40.0:
			continue
		var alpha := 0.46 + 0.38 * sin(clock * 1.7 + float(leaf["phase"]))
		_draw_icon(AMBIENCE_LEAF, leaf_screen, Vector2(17.0, 17.0) * float(leaf["scale"]), float(leaf["rotation"]), Color(1.0, 1.0, 1.0, alpha), 0.85 + sin(clock * 3.0 + float(leaf["phase"])) * 0.12)

func _draw_arena_marks(arena: Rect2) -> void:
	var stripe := Color("#d8b15e", 0.42)
	for side in range(4):
		var a := Vector2.ZERO
		var b := Vector2.ZERO
		if side == 0:
			a = arena.position + Vector2(24.0, 32.0)
			b = a + Vector2(150.0, 0.0)
		elif side == 1:
			a = Vector2(arena.end.x - 174.0, arena.position.y + 32.0)
			b = a + Vector2(150.0, 0.0)
		elif side == 2:
			a = arena.position + Vector2(24.0, arena.size.y - 32.0)
			b = a + Vector2(150.0, 0.0)
		else:
			a = Vector2(arena.end.x - 174.0, arena.end.y - 32.0)
			b = a + Vector2(150.0, 0.0)
		draw_line(a, b, stripe, 7.0, true)
		draw_circle(a, 8.0, Color("#e6bc62"))

func _draw_pickups(camera: Vector2) -> void:
	for pickup in model.pickups:
		var p: Vector2 = pickup["pos"] - camera
		var bob := sin(clock * 8.0 + float(pickup["age"]) * 5.0) * 4.0
		if pickup["kind"] == "xp":
			draw_circle(p + Vector2(0, 3.0), 13.0, Color("#101820", 0.30))
			draw_circle(p + Vector2(0, bob), 11.0, Color("#4a9c74"))
			draw_circle(p + Vector2(-2.0, bob - 2.0), 7.0, Color("#a0ef9b"))
			draw_circle(p + Vector2(-4.0, bob - 4.0), 2.0, Color("#e5ffc1"))
		else:
			draw_circle(p + Vector2(0, 8.0), 13.0, Color("#162127", 0.32))
			_draw_icon(SCRAP_SPRITE, p + Vector2(0, bob), Vector2(27.0, 27.0), clock * 1.7 + float(pickup["age"]), Color.WHITE, 1.0 + sin(clock * 8.0 + float(pickup["age"])) * 0.06)
func _draw_event_beacon(camera: Vector2) -> void:
	if not model.event_active:
		return
	var p: Vector2 = model.event_position - camera
	var pulse := 1.0 + sin(clock * 9.0) * 0.12
	var is_shop: bool = model.event_kind == "shop"
	var warm := Color("#f0b957") if is_shop else Color("#ffde75")
	var label := "SCRAP SHOP INBOUND!" if is_shop else "SUPPLY DROP!"
	if model.event_warning > 0.0:
		draw_circle(p, 50.0 * pulse, Color(warm.r, warm.g, warm.b, 0.18))
		draw_arc(p, 56.0 * pulse, 0.0, TAU, 48, warm, 4.0, true)
		_label(label, p + Vector2(0, -74.0), 14, Color("#fff1c8"), HORIZONTAL_ALIGNMENT_CENTER, 210.0)
	else:
		draw_circle(p, 46.0 * pulse, Color("#78d8ba", 0.20) if not is_shop else Color("#f0b957", 0.20))
		draw_arc(p, 53.0 * pulse, 0.0, TAU, 48, warm, 4.0, true)
		_draw_icon(ICON_CRATE, p + Vector2(0, -3.0), Vector2(78.0, 78.0), sin(clock * 3.0) * 0.08)
		_label("WALK UP TO SHOP" if is_shop else "SALVAGE!", p + Vector2(0, -64.0), 13, Color("#edfff0"), HORIZONTAL_ALIGNMENT_CENTER, 180.0)
func _draw_mines(camera: Vector2) -> void:
	for mine in model.mines:
		var p: Vector2 = mine["pos"] - camera
		var armed: bool = float(mine["armed"]) <= 0.0
		draw_circle(p + Vector2(0, 9.0), 19.0, Color("#15202a", 0.32))
		_draw_icon(ICON_MINE, p, Vector2(48.0, 48.0), sin(clock * 2.0 + float(mine["life"])) * 0.04)
		if armed:
			draw_arc(p, 20.0 + sin(clock * 8.0) * 2.0, 0.0, TAU, 24, Color("#ffc550"), 2.0, true)

func _draw_enemies(camera: Vector2) -> void:
	for enemy in model.enemies:
		var p: Vector2 = enemy["pos"] - camera
		var radius: float = float(enemy["radius"])
		var size := radius * 2.22
		if enemy["state"] == "warning":
			var pulse: float = 1.0 + sin(clock * 18.0 + float(enemy["bump"])) * 0.09
			draw_circle(p, radius * 1.35 * pulse, Color("#fa655d", 0.15))
			draw_arc(p, radius * 1.45 * pulse, 0.0, TAU, 36, Color("#ff8c65", 0.88), 4.0, true)
			draw_arc(p, radius * 1.0 * pulse, clock * 3.0, clock * 3.0 + PI * 1.5, 28, Color("#fff0c5", 0.75), 2.0, true)
			continue
		if enemy["state"] == "windup":
			var info: Dictionary = Rules.ENEMIES[enemy["kind"]]
			var attack_range: float = float(info["range"])
			if str(info.get("attack", "melee")) == "ranged":
				var target: Vector2 = enemy.get("attack_target", model.player_position) - camera
				var telegraph_color := Color("#a5f181") if str(enemy["kind"]) == "picklepunk" else Color("#ffdc6b")
				draw_line(p, target, Color(telegraph_color.r, telegraph_color.g, telegraph_color.b, 0.26), 12.0, true)
				draw_line(p, target, Color(telegraph_color.r, telegraph_color.g, telegraph_color.b, 0.88), 3.0, true)
				draw_circle(target, 23.0 + sin(clock * 22.0) * 4.0, Color(telegraph_color.r, telegraph_color.g, telegraph_color.b, 0.14))
				draw_arc(target, 30.0 + sin(clock * 22.0) * 4.0, 0.0, TAU, 28, telegraph_color, 4.0, true)
				for tick in range(4):
					var tick_angle := clock * 2.0 + TAU * float(tick) / 4.0
					var tick_dir := Vector2.from_angle(tick_angle)
					draw_line(target + tick_dir * 34.0, target + tick_dir * 43.0, telegraph_color, 3.0, true)
			else:
				draw_circle(p, attack_range * 0.48, Color("#f35d5b", 0.12))
				draw_arc(p, attack_range * 0.9, clock * 2.2, clock * 2.2 + PI * 1.35, 40, Color("#ff7061", 0.85), 4.0, true)
				var attack_direction: Vector2 = enemy.get("attack_direction", Vector2.RIGHT)
				draw_line(p, p + attack_direction * attack_range, Color("#ff9380", 0.8), 3.0, true)
		var moving := str(enemy["state"]) == "chase"
		var walk_phase := clock * (9.0 + radius * 0.025) + float(enemy["bump"])
		var bounce := absf(sin(walk_phase)) * radius * 0.085 * (1.0 if moving else 0.12)
		p.y -= bounce
		draw_circle(p + Vector2(0, radius * 0.72), radius * 0.86, Color("#17212a", 0.28))
		if float(enemy["flash"]) > 0.0:
			var hit_alpha := clampf(float(enemy["flash"]) / 0.20, 0.0, 1.0)
			draw_circle(p, radius * 1.12, Color(1.0, 0.82, 0.38, 0.12 * hit_alpha))
			draw_arc(p, radius * 1.08, 0.0, TAU, 32, Color(1.0, 0.93, 0.69, 0.9 * hit_alpha), 4.0, true)
		var tex := _enemy_texture(str(enemy["kind"]))
		var idle_breathe := sin(clock * 2.7 + float(enemy["bump"])) * 0.025
		var squash := 1.0 + idle_breathe + sin(walk_phase * 2.0) * 0.045 * (1.0 if moving else 0.0)
		var stretch := sin(walk_phase) * 0.035 * (1.0 if moving else 0.0)
		if enemy["state"] == "windup":
			squash = 0.86 + sin(clock * 24.0) * 0.04
		var tint := Color("#fff1de") if float(enemy["flash"]) > 0.0 else Color.WHITE
		var body_size := Vector2(size * (1.0 - stretch), size * (1.0 + stretch))
		_draw_icon(tex, p, body_size, sin(walk_phase) * 0.045 * (1.0 if moving else 0.15), tint, squash)
		var bar_visible: bool = str(enemy["kind"]) == "roastboss" or float(enemy.get("health_bar_time", 0.0)) > 0.0
		if bar_visible:
			var bar_width := radius * 1.85
			var bar := Rect2(p.x - bar_width * 0.5, p.y - size * 0.63, bar_width, 9.0)
			draw_rect(bar, Color("#172329"))
			var inner_pos := bar.position + Vector2(2.0, 2.0)
			var inner_width := maxf(0.0, bar.size.x - 4.0)
			var max_hp := maxf(1.0, float(enemy["max_hp"]))
			var current_ratio := clampf(float(enemy["hp"]) / max_hp, 0.0, 1.0)
			var ghost_ratio := maxf(current_ratio, clampf(float(enemy.get("hp_ghost", enemy["hp"])) / max_hp, 0.0, 1.0))
			var ghost_width := inner_width * ghost_ratio
			if ghost_width > 0.0:
				draw_rect(Rect2(inner_pos, Vector2(ghost_width, 5.0)), Color("#f4ca70"))
			var current_width := inner_width * current_ratio
			if current_width > 0.0:
				draw_rect(Rect2(inner_pos, Vector2(current_width, 5.0)), Color("#f36b61"))
				draw_rect(Rect2(inner_pos, Vector2(current_width, 1.5)), Color("#ffd7a3", 0.62))
		if enemy["kind"] == "roastboss":
			_label("BIG BAD", p + Vector2(0, -size * 0.65 - 10.0), 13, Color("#ffe4a0"), HORIZONTAL_ALIGNMENT_CENTER, 140.0)
func _draw_projectiles(camera: Vector2) -> void:
	for shot in model.enemy_projectiles:
		var p: Vector2 = shot["pos"] - camera
		var direction: Vector2 = shot["direction"]
		var side := Vector2(-direction.y, direction.x)
		var reflected: bool = bool(shot.get("reflected", false))
		var main_color := Color("#78f1da") if reflected else (Color("#9be77a") if str(shot["kind"]) == "picklepunk" else Color("#ffd15f"))
		var tail_length := 38.0 if str(shot["kind"]) == "mustard" and not reflected else 26.0
		draw_line(p - direction * tail_length, p + direction * 8.0, Color(main_color.r, main_color.g, main_color.b, 0.34), 13.0 if reflected else 9.0, true)
		draw_line(p - direction * tail_length, p + direction * 7.0, main_color, 5.0 if reflected else 4.0, true)
		draw_circle(p, float(shot["radius"]) * (1.18 if reflected else 1.0), Color("#eaffbd") if str(shot["kind"]) == "picklepunk" and not reflected else main_color)
		draw_arc(p, float(shot["radius"]) + 5.0 + sin(clock * 20.0 + float(shot["age"]) * 5.0) * 2.0, 0.0, TAU, 18, Color(main_color.r, main_color.g, main_color.b, 0.84), 2.0, true)
		if str(shot["kind"]) == "mustard" and not reflected:
			draw_line(p + side * 4.0, p - direction * 23.0 + side * 4.0, Color("#fff0b0", 0.85), 2.0, true)
	for shell in model.shells:
		var shell_pos: Vector2 = shell["pos"] - camera
		var shell_tint := clampf(float(shell["life"]) / 0.3, 0.0, 1.0)
		draw_line(shell_pos + Vector2(-4.0, 0.0), shell_pos + Vector2(5.0, 0.0), Color("#302b28", shell_tint), 8.0, true)
		draw_line(shell_pos + Vector2(-3.0, -1.0), shell_pos + Vector2(4.0, -1.0), Color("#f0c968", shell_tint), 4.0, true)
	for shot in model.projectiles:
		var p: Vector2 = shot["pos"] - camera
		var direction: Vector2 = shot["direction"]
		var side := Vector2(-direction.y, direction.x)
		var wiggle := sin(float(shot["age"]) * 18.0 + float(shot["wobble"])) * 4.0
		var tail := p - direction * 24.0 + side * wiggle
		var tint := Color(str(shot["color"]))
		if shot["explosive"]:
			draw_line(tail, p + direction * 9.0, Color("#314c50"), 11.0, true)
			draw_line(tail, p + direction * 8.0, Color("#91ead3"), 5.0, true)
			draw_circle(p + direction * 12.0, 9.0, Color("#fff1ae", 0.9))
			draw_arc(p, 17.0, clock * 7.0, clock * 7.0 + PI * 1.4, 18, tint, 3.0, true)
		elif str(shot["weapon"]) == "shotgun":
			draw_line(tail, p, Color("#df8d52", 0.6), 8.0, true)
			draw_circle(p, 8.0, Color("#ffe59b"))
			draw_circle(p - direction * 2.0, 4.0, Color("#fff9d6"))
		else:
			draw_line(tail, p + direction * 9.0, Color("#31444a"), 9.0, true)
			draw_line(tail + side * 2.0, p + direction * 7.0, Color("#d8ddd0"), 5.0, true)
			draw_line(p + direction * 7.0, p + direction * 15.0, tint, 3.0, true)
			draw_circle(p - direction * 6.0 + side * wiggle, 4.0, tint)

func _draw_effects(camera: Vector2) -> void:
	for effect in model.effects:
		var p: Vector2 = effect["pos"] - camera
		var ratio: float = clampf(float(effect["life"]) / maxf(0.01, float(effect["total"])), 0.0, 1.0)
		var progress := 1.0 - ratio
		var size: float = float(effect["size"])
		var effect_kind := str(effect["kind"])
		if effect_kind.begins_with("death_"):
			var food_kind := effect_kind.trim_prefix("death_")
			var body_color := Color("#a4df69")
			var accent_color := Color("#f8edbd")
			if food_kind == "pizzabiter":
				body_color = Color("#ed715d")
				accent_color = Color("#ffe393")
			elif food_kind == "sodaimp":
				body_color = Color("#68d9db")
				accent_color = Color("#fff2ac")
			elif food_kind == "mushroom":
				body_color = Color("#d77b91")
				accent_color = Color("#f8efdd")
			elif food_kind == "mustard":
				body_color = Color("#eebf49")
				accent_color = Color("#fff2a1")
			elif food_kind == "roastboss":
				body_color = Color("#f07b4e")
				accent_color = Color("#fff2a1")
			elif food_kind == "picklepunk":
				body_color = Color("#72d17f")
				accent_color = Color("#e9ffad")
			var death_radius := size * (0.25 + progress * 0.72)
			draw_circle(p, death_radius * 0.46, Color(body_color.r, body_color.g, body_color.b, ratio * 0.38))
			draw_arc(p, death_radius, 0.0, TAU, 32, Color(accent_color.r, accent_color.g, accent_color.b, ratio), 4.0 * ratio + 1.0, true)
			for chip in range(8):
				var angle := TAU * float(chip) / 8.0 + float(effect.get("seed", 0.0))
				var direction := Vector2.from_angle(angle)
				var inner := death_radius * (0.18 + progress * 0.12)
				var outer := death_radius * (0.60 + progress * 0.45)
				var chip_color := body_color if chip % 2 == 0 else accent_color
				draw_line(p + direction * inner, p + direction * outer, Color(chip_color.r, chip_color.g, chip_color.b, ratio), 4.0 * ratio + 1.0, true)
				draw_circle(p + direction * outer, 3.0 + ratio * 2.0, Color(chip_color.r, chip_color.g, chip_color.b, ratio))
			if food_kind == "roastboss":
				draw_arc(p, death_radius * 1.25, progress, progress + PI * 1.5, 28, Color("#fff0a8", ratio), 8.0 * ratio + 1.0, true)
			continue
		match effect_kind:
			"parry":
				var radius := size * (0.28 + progress * 0.88)
				draw_circle(p, radius * 0.72, Color("#6de9d2", ratio * 0.14))
				draw_arc(p, radius, clock * 7.0, clock * 7.0 + PI * 1.65, 36, Color("#83f3db", ratio), 7.0 * ratio + 1.0, true)
				draw_arc(p, radius * 0.77, -clock * 8.0, -clock * 8.0 + PI * 1.12, 28, Color("#fff4b8", ratio * 0.94), 3.5 * ratio + 1.0, true)
				for spark in range(8):
					var spark_dir := Vector2.from_angle(clock * 2.0 + TAU * float(spark) / 8.0)
					draw_line(p + spark_dir * radius * 0.72, p + spark_dir * (radius + 12.0), Color("#e8ffe0", ratio), 3.0 * ratio + 1.0, true)
			"parry_hit":
				draw_circle(p, size * (0.24 + progress * 0.28), Color("#67e8d2", ratio * 0.30))
				draw_arc(p, size * (0.35 + progress * 0.66), clock, clock + TAU * 0.82, 28, Color("#8affea", ratio), 5.0 * ratio + 1.0, true)
				for spark in range(8):
					var spark_dir := Vector2.from_angle(TAU * float(spark) / 8.0 + 0.18)
					draw_line(p + spark_dir * size * 0.22, p + spark_dir * size * (0.52 + progress * 0.40), Color("#fff4bd", ratio), 4.0 * ratio + 1.0, true)
			"dash_start":
				draw_arc(p, size * (0.32 + progress * 0.84), 0.0, TAU, 30, Color("#8debd9", ratio), 4.0 * ratio + 1.0, true)
				draw_circle(p, size * (0.18 + progress * 0.30), Color("#d9fff0", ratio * 0.28))
			"enemy_muzzle":
				draw_circle(p, size * (0.18 + progress * 0.45), Color("#fff0b0", ratio * 0.85))
				draw_arc(p, size * (0.42 + progress * 0.54), 0.0, TAU, 24, Color("#ffb85b", ratio), 4.0 * ratio + 1.0, true)
			"enemy_hit":
				draw_circle(p, size * (0.25 + progress * 0.45), Color("#ff725f", ratio * 0.42))
				draw_arc(p, size * (0.35 + progress * 0.65), 0.0, TAU, 24, Color("#ffbf7b", ratio), 4.0 * ratio + 1.0, true)
			"enemy_blast":
				draw_circle(p, size * (0.28 + progress * 0.46), Color("#eab84d", ratio * 0.32))
				draw_arc(p, size * (0.4 + progress * 0.75), 0.0, TAU, 32, Color("#ffd978", ratio), 6.0 * ratio + 1.0, true)
				draw_arc(p, size * (0.18 + progress * 0.55), clock, clock + PI * 1.4, 28, Color("#fff2bd", ratio), 3.0 * ratio + 1.0, true)
			"footstep_dust":
				draw_circle(p, size * (0.25 + progress * 0.45), Color("#e2d7ad", ratio * 0.13))
				draw_arc(p, size * (0.2 + progress * 0.6), 0.0, TAU, 18, Color("#c7c1a2", ratio * 0.5), 2.0 * ratio + 1.0, true)
			"bat_impact":
				draw_circle(p, size * (0.20 + progress * 0.25), Color("#ffb33f", ratio * 0.42))
				draw_arc(p, size * (0.35 + progress * 0.65), 0.0, TAU, 32, Color("#ff873f", ratio), 6.0 * ratio + 1.0, true)
				draw_arc(p, size * (0.22 + progress * 0.42), 0.0, TAU, 28, Color("#fff0a2", ratio), 3.0 * ratio + 1.0, true)
				for ray in range(8):
					var ray_dir := Vector2.from_angle(TAU * float(ray) / 8.0 + 0.18)
					draw_line(p + ray_dir * size * 0.20, p + ray_dir * size * (0.55 + progress * 0.25), Color("#fff8cb", ratio), 4.0 * ratio + 1.0, true)
			"nail_impact":
				for spark in range(6):
					var spark_dir := Vector2.from_angle(TAU * float(spark) / 6.0 + 0.2)
					draw_line(p + spark_dir * size * 0.12, p + spark_dir * size * (0.40 + progress * 0.40), Color("#d9fff3", ratio), 3.0 * ratio + 1.0, true)
				draw_circle(p, size * 0.17, Color("#fff5c7", ratio * 0.82))
			"shotgun_impact":
				draw_circle(p, size * (0.22 + progress * 0.30), Color("#ffb15e", ratio * 0.45))
				for pellet in range(9):
					var pellet_dir := Vector2.from_angle(TAU * float(pellet) / 9.0 + 0.3)
					var pellet_from := p + pellet_dir * size * 0.18
					var pellet_to := p + pellet_dir * size * (0.36 + progress * 0.43)
					draw_line(pellet_from, pellet_to, Color("#ffe09a", ratio), 3.0 * ratio + 1.0, true)
					draw_circle(pellet_to, 2.5 * ratio + 1.0, Color("#fff8da", ratio))
			"rocket_impact", "rocket_burst":
				draw_circle(p, size * (0.34 + progress * 0.40), Color("#ff8653", ratio * 0.20))
				draw_arc(p, size * (0.30 + progress * 0.82), 0.0, TAU, 40, Color("#ffb04e", ratio), 6.0 * ratio + 1.0, true)
				draw_arc(p, size * (0.16 + progress * 0.52), clock, clock + TAU * 0.83, 32, Color("#91f3d9", ratio), 3.0 * ratio + 1.0, true)
				for fizz in range(7):
					var fizz_dir := Vector2.from_angle(TAU * float(fizz) / 7.0 + clock)
					draw_circle(p + fizz_dir * size * (0.40 + progress * 0.35), 3.0 + ratio * 3.0, Color("#fff2b0", ratio))
			"mine_impact", "mine_burst":
				draw_circle(p, size * (0.35 + progress * 0.38), Color("#e3ae4b", ratio * 0.18))
				draw_arc(p, size * (0.40 + progress * 0.80), 0.0, TAU, 36, Color("#edbb57", ratio), 7.0 * ratio + 1.0, true)
				draw_arc(p, size * (0.18 + progress * 0.55), 0.0, TAU, 32, Color("#fff0a7", ratio), 3.0 * ratio + 1.0, true)
				for scrap in range(7):
					var scrap_dir := Vector2.from_angle(TAU * float(scrap) / 7.0 + 0.15)
					var scrap_pos := p + scrap_dir * size * (0.30 + progress * 0.55)
					draw_rect(Rect2(scrap_pos - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Color("#59676a", ratio))
			"screen_corner":
				draw_circle(p, size * (0.30 + progress * 0.24), Color("#71e8dc", ratio * 0.42))
				draw_arc(p, size * (0.4 + progress * 0.56), 0.0, TAU, 24, Color("#fff4b6", ratio), 5.0 * ratio + 1.0, true)
				for ray in range(4):
					var ray_dir := Vector2.from_angle(TAU * float(ray) / 4.0 + PI * 0.25)
					draw_line(p - ray_dir * size * 0.25, p + ray_dir * size * 0.62, Color("#8af5e7", ratio), 4.0 * ratio + 1.0, true)
			"firetrail":
				draw_circle(p, size * (0.25 + progress * 0.26), Color(1.0, 0.36, 0.12, ratio * 0.34))
				draw_arc(p, size * (0.25 + progress * 0.38), 0.0, TAU, 20, Color(1.0, 0.75, 0.28, ratio * 0.78), 3.0, true)
			"warning":
				draw_arc(p, size * (0.55 + progress * 0.55), 0.0, TAU, 32, Color(1.0, 0.62, 0.34, ratio), 3.0, true)
			"telegraph":
				draw_circle(p, size * 0.55, Color(0.96, 0.25, 0.22, 0.12 * ratio))
				draw_arc(p, size * (0.35 + progress * 0.5), 0.0, TAU, 40, Color(1.0, 0.36, 0.28, ratio), 3.5, true)
			"muzzle":
				for ray in range(7):
					var angle := clock * 2.0 + TAU * float(ray) / 7.0
					var direction := Vector2.from_angle(angle)
					draw_line(p + direction * 8.0, p + direction * (size * (0.32 + progress * 0.55)), Color("#fff0a6", ratio), 4.0 * ratio + 1.0, true)
			"blast":
				draw_arc(p, size * (0.25 + progress * 0.75), -0.75, 0.75, 18, Color("#fff2ac", ratio), 7.0 * ratio + 1.0, true)
			"impact", "hit":
				draw_arc(p, size * (0.25 + progress * 0.55), 0.0, TAU, 28, Color(1.0, 0.95, 0.77, ratio), 4.0, true)
			"explosion":
				draw_circle(p, size * progress, Color(1.0, 0.58, 0.24, ratio * 0.14))
				draw_arc(p, size * (0.3 + progress * 0.78), 0.0, TAU, 42, Color(1.0, 0.78, 0.38, ratio), 7.0 * ratio + 1.0, true)
				draw_arc(p, size * (0.15 + progress * 0.48), clock, clock + TAU * 0.86, 28, Color(1.0, 0.35, 0.24, ratio), 4.0, true)
			"poof", "pop", "dust":
				draw_circle(p, size * progress, Color(0.85, 0.91, 0.73, ratio * 0.18))
				draw_arc(p, size * (0.2 + progress * 0.7), 0.0, TAU, 24, Color(0.96, 0.83, 0.57, ratio), 3.0, true)
			"pickup", "star":
				for ray in range(6):
					var direction := Vector2.from_angle(TAU * float(ray) / 6.0 + clock * 1.4)
					draw_line(p + direction * size * 0.18, p + direction * size * (0.5 + progress * 0.42), Color("#fff0a8", ratio), 3.0, true)
			"crate", "waveclear":
				draw_circle(p, size * progress, Color(0.49, 0.96, 0.78, ratio * 0.14))
				draw_arc(p, size * (0.4 + progress * 0.56), 0.0, TAU, 36, Color(0.8, 1.0, 0.78, ratio), 4.0, true)
func _draw_player(camera: Vector2, view: Vector2) -> void:
	var center: Vector2 = model.player_position - camera
	var speed_ratio: float = clampf(model.player_velocity.length() / 360.0, 0.0, 1.0)
	var walk_cycle := clock * (7.5 + speed_ratio * 10.0)
	var step_bob := absf(sin(walk_cycle)) * 4.5 * speed_ratio
	center.y -= step_bob
	var idle_breathe := sin(clock * 2.6) * 0.018
	var squash := 1.0 + idle_breathe + sin(walk_cycle * 2.0) * 0.035 * speed_ratio
	if model.player_flash > 0.0:
		squash *= 1.0 - clampf(model.player_flash / 0.26, 0.0, 1.0) * 0.12
	var tilt := clampf(model.player_velocity.x / 900.0, -0.14, 0.14)
	draw_circle(center + Vector2(0, 35.0), 34.0, Color("#17212a", 0.32))
	if speed_ratio > 0.2:
		var foot_phase := sin(walk_cycle)
		var dust_alpha := clampf((foot_phase + 0.35) * speed_ratio, 0.0, 0.24)
		var trail_dir: Vector2 = -model.player_velocity.normalized()
		draw_circle(center + trail_dir * 25.0 + Vector2(0, 29.0), 7.0 + speed_ratio * 3.0, Color("#ddcf9f", dust_alpha))
		draw_circle(center + trail_dir * 36.0 + Vector2(0, 30.0), 4.0 + speed_ratio * 2.0, Color("#c7bc99", dust_alpha * 0.8))
	if model.dash_time > 0.0:
		var dash_alpha: float = clampf(model.dash_time / 0.19, 0.0, 1.0)
		var dash_side := Vector2(-model.dash_direction.y, model.dash_direction.x)
		draw_line(center - model.dash_direction * 22.0 + dash_side * 13.0, center - model.dash_direction * 105.0 - dash_side * 13.0, Color("#7debd5", 0.28 * dash_alpha), 27.0, true)
		draw_line(center - model.dash_direction * 30.0, center - model.dash_direction * 92.0, Color("#e8ffe2", 0.46 * dash_alpha), 8.0, true)
		for ghost in range(1, 4):
			var ghost_position: Vector2 = center - model.dash_direction * float(ghost * 22)
			var ghost_alpha: float = dash_alpha * (0.30 - float(ghost) * 0.065)
			_draw_icon(HERO, ghost_position, Vector2(94.0, 94.0), tilt, Color(0.55, 1.0, 0.91, ghost_alpha), squash)
	if model.player_invulnerable > 0.0 and int(clock * 18.0) % 2 == 0:
		_draw_icon(HERO, center, Vector2(96.0, 96.0), tilt, Color(1.0, 0.72, 0.72, 0.76), squash)
	else:
		_draw_icon(HERO, center, Vector2(96.0, 96.0), tilt, Color.WHITE, squash)
	var facing: Vector2 = visual_aim_direction
	var weapon: Dictionary = model.primary_weapon()
	if not weapon.is_empty():
		var weapon_center: Vector2 = center + facing * 32.0 + Vector2(0, 12.0)
		var weapon_size := Vector2(68.0, 68.0)
		var weapon_rotation := facing.angle()
		if str(weapon["kind"]) == "bat":
			weapon_size = Vector2(92.0, 92.0)
			var active := float(weapon["swing_time"]) > 0.0
			var swing_side := float(weapon["swing_sign"])
			var half_angle := deg_to_rad(65.0 + float(weapon["sweep_bonus"]))
			var base_angle := facing.angle()
			if active:
				var progress := clampf(1.0 - float(weapon["swing_time"]) / 0.36, 0.0, 1.0)
				var start_angle := base_angle - half_angle if swing_side > 0.0 else base_angle + half_angle
				weapon_rotation = start_angle + progress * half_angle * 2.0 * swing_side
				var sweep_radius := float(weapon["range"]) * 0.70
				weapon_center = center + Vector2.from_angle(weapon_rotation) * sweep_radius
				var trail_alpha := 1.0 - progress
				var segments := maxi(1, int(ceil(progress * 16.0)))
				var previous_point := center + Vector2.from_angle(start_angle) * sweep_radius
				for segment in range(1, segments + 1):
					var t := float(segment) / float(segments)
					var angle := start_angle + progress * half_angle * 2.0 * swing_side * t
					var point := center + Vector2.from_angle(angle) * sweep_radius
					var width := lerpf(19.0, 7.0, t)
					draw_line(previous_point, point, Color("#ed8d39", trail_alpha * 0.86), width + 5.0, true)
					draw_line(previous_point, point, Color("#ffe883", trail_alpha), width, true)
					draw_line(previous_point, point, Color("#fff9d8", trail_alpha * 0.82), maxf(2.0, width * 0.27), true)
					previous_point = point
				draw_circle(weapon_center, 18.0 * trail_alpha, Color("#fff5bb", trail_alpha * 0.65))
				draw_circle(weapon_center, 7.0 * trail_alpha, Color("#ffffff", trail_alpha))
			else:
				weapon_center = center + facing * 45.0 + Vector2(-facing.y, facing.x) * -19.0
			_draw_icon(_weapon_texture(str(weapon["id"])), weapon_center, weapon_size, weapon_rotation)
		else:
			var recoil := float(weapon.get("shot_pulse", 0.0)) * (14.0 if str(weapon["kind"]) == "shotgun" else 8.0)
			weapon_center -= facing * recoil
			weapon_rotation += float(weapon.get("shot_pulse", 0.0)) * 0.08
			_draw_icon(_weapon_texture(str(weapon["id"])), weapon_center, weapon_size, weapon_rotation)
			if str(weapon["kind"]) == "nail" and int(weapon.get("nailgun_copies", 0)) > 0:
				var side := Vector2(-facing.y, facing.x)
				var extra_count := mini(2, int(weapon["nailgun_copies"]))
				for copy_index in range(extra_count):
					var side_sign := -1.0 if copy_index % 2 == 0 else 1.0
					var copy_facing := facing.rotated(side_sign * 0.20)
					var copy_center := center + facing * 11.0 + side * side_sign * 30.0
					_draw_icon(_weapon_texture(str(weapon["id"])), copy_center, Vector2(47.0, 47.0), copy_facing.angle(), Color("#dff9ee"))
			if str(weapon["kind"]) == "shotgun":
				var reload_phase := 1.0 - clampf(float(weapon["cooldown_left"]) / maxf(0.1, float(weapon["cooldown"])), 0.0, 1.0)
				var pump_offset := sin(reload_phase * PI) * 8.0
				draw_line(weapon_center - facing * 12.0 + Vector2(0.0, 8.0), weapon_center - facing * (24.0 + pump_offset) + Vector2(0.0, 8.0), Color("#f1c979", 0.9), 4.0, true)
	if mode == "play":
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var joystick_center := Vector2(104.0, view.y - 112.0)
		if touch_move_index >= 0:
			joystick_center = touch_move_origin
			joystick_active = true
		else:
			joystick_active = false
		draw_circle(joystick_center, 49.0, Color(0.04, 0.08, 0.1, 0.25))
		draw_arc(joystick_center, 49.0, 0.0, TAU, 36, Color(0.88, 0.93, 0.83, 0.31), 3.0, true)
		var knob := joystick_center + touch_move_axis * 25.0
		draw_circle(knob, 21.0, Color(0.95, 0.76, 0.35, 0.34))
		draw_arc(knob, 21.0, 0.0, TAU, 28, Color("#ffe9a4", 0.55), 2.0, true)
		draw_circle(Vector2(view.x - 102.0, view.y - 112.0), 39.0, Color(0.04, 0.08, 0.1, 0.18))
		draw_arc(Vector2(view.x - 102.0, view.y - 112.0), 39.0, 0.0, TAU, 32, Color("#dff0d6", 0.28), 2.0, true)
func _draw_damage_numbers(camera: Vector2) -> void:
	for popup in model.damage_numbers:
		if not bool(popup["active"]):
			continue
		var p: Vector2 = popup["pos"] - camera + Vector2(float(popup["seed"]), 0.0)
		var alpha := clampf(float(popup["life"]) / 0.25, 0.0, 1.0)
		var color := Color(1.0, 0.88, 0.34, alpha) if bool(popup["critical"]) else Color(1.0, 0.97, 0.82, alpha)
		var size := 21 if bool(popup["critical"]) else 16
		var amount_text := str(int(round(float(popup["amount"]))))
		if bool(popup["critical"]):
			amount_text = "!" + amount_text
		_label(amount_text, p, size, color, HORIZONTAL_ALIGNMENT_CENTER, 72.0)

func _draw_hud(view: Vector2) -> void:
	var left := Rect2(22.0, 18.0, 290.0, 96.0)
	_draw_panel(left, Color("#26353a", 0.94), Color("#a6c2b0"))
	_label("HEALTH", Vector2(42.0, 48.0), 14, Color("#e1e9d8"))
	_label("%d / %d" % [int(round(hud_health_smooth)), int(model.player_max_health)], Vector2(287.0, 48.0), 14, Color("#fff0d0"), HORIZONTAL_ALIGNMENT_RIGHT, 230.0)
	_draw_bar(Rect2(40.0, 63.0, 254.0, 18.0), hud_health_smooth / maxf(1.0, float(model.player_max_health)), Color("#e96759"))
	_label("LV %02d" % model.level, Vector2(42.0, 101.0), 14, Color("#a9e3ca"))
	_draw_icon(SCRAP_SPRITE, Vector2(206.0, 98.0), Vector2(20.0, 20.0), sin(clock * 3.0) * 0.05)
	_label("SCRAP", Vector2(222.0, 101.0), 11, Color("#d9c789"))
	_label("%02d" % int(round(hud_scrap_smooth)), Vector2(288.0, 101.0), 14, Color("#f4cd6a"), HORIZONTAL_ALIGNMENT_RIGHT, 58.0)
	var center := Rect2(view.x * 0.5 - 136.0, 18.0, 272.0, 82.0)
	_draw_panel(center, Color("#26353a", 0.94), Color("#f1bf59"))
	_label("WAVE  %02d" % model.wave, Vector2(view.x * 0.5, 52.0), 24, Color("#fff0c8"), HORIZONTAL_ALIGNMENT_CENTER, 260.0)
	var seconds := int(ceil(model.wave_time))
	_label("%02d:%02d" % [int(float(seconds) / 60.0), seconds % 60], Vector2(view.x * 0.5, 82.0), 18, Color("#f8c763"), HORIZONTAL_ALIGNMENT_CENTER, 260.0)
	_draw_badge(Rect2(view.x * 0.5 - 136.0, 104.0, 272.0, 27.0), model.wave_directive, Color("#394640", 0.94), Color("#a8e1c9"), 11)
	var right := Rect2(view.x - 270.0, 18.0, 248.0, 96.0)
	_draw_panel(right, Color("#26353a", 0.94), Color("#df886d"))
	_label("FOOD MUTANTS LEFT", Vector2(right.position.x + 18.0, 49.0), 14, Color("#ebeee1"), HORIZONTAL_ALIGNMENT_LEFT, 220.0)
	_label(str(int(round(hud_remaining_smooth))), Vector2(right.position.x + right.size.x - 18.0, 87.0), 31, Color("#ffbf7b"), HORIZONTAL_ALIGNMENT_RIGHT, 210.0)
	var xp_rect := Rect2(view.x * 0.5 - minf(360.0, view.x * 0.3), view.y - 52.0, minf(720.0, view.x * 0.6), 22.0)
	_draw_bar(xp_rect, hud_xp_smooth / maxf(1.0, float(model.xp_goal)), Color("#7ed7a2"))
	_label("XP  %d / %d" % [int(round(hud_xp_smooth)), int(model.xp_goal)], Vector2(view.x * 0.5, xp_rect.position.y - 8.0), 13, Color("#f4f1de"), HORIZONTAL_ALIGNMENT_CENTER, xp_rect.size.x)
	_label("ARENA %d m" % int(Rules.ARENA_HALF.x * 2.0), Vector2(view.x * 0.5, view.y - 14.0), 10, Color("#8d9f9a"), HORIZONTAL_ALIGNMENT_CENTER, 130.0)
	if model.event_flash > 0.0:
		_draw_badge(Rect2(view.x * 0.5 - 190.0, 118.0, 380.0, 38.0), model.last_event_message, Color("#367c68"), Color("#f1ffe2"), 14)
	if model.wave % 5 == 0 and model.wave_time > model.wave_duration - 5.0:
		_draw_badge(Rect2(view.x * 0.5 - 106.0, 119.0, 212.0, 36.0), "BOSS ON THE LOOSE!", Color("#aa514c"), Color("#fff0cc"), 13)
	_draw_minimap(view)
	_draw_supply_arrow(view)
	if model.supply_buff_time > 0.0:
		_draw_badge(Rect2(view.x * 0.5 - 190.0, 145.0, 380.0, 34.0), model.last_supply_bonus + "  •  %ds" % int(ceil(model.supply_buff_time)), Color("#394640", 0.96), Color("#ffe28b"), 13)
	elif model.event_flash > 0.0 and model.supply_buff_kind == "scrap_rain":
		_draw_badge(Rect2(view.x * 0.5 - 190.0, 145.0, 380.0, 34.0), model.last_supply_bonus, Color("#46634f", 0.96), Color("#fff0a8"), 13)
	if wave_clear_flash > 0.0:
		var clear_alpha := clampf(wave_clear_flash / 0.45, 0.0, 1.0)
		_draw_badge(Rect2(view.x * 0.5 - 240.0, 186.0, 480.0, 38.0), "WAVE %02d CLEAR  •  +%d SCRAP  •  +%d GEM" % [wave_clear_number, wave_clear_scrap, wave_clear_gems], Color("#356d5c", clear_alpha * 0.96), Color("#f4e3a8", clear_alpha), 14)
	var dash_rect := _dash_button_rect(view)
	var dash_ready: bool = float(model.dash_cooldown) <= 0.0
	_draw_button(dash_rect, "SPACE  DASH" if dash_ready else "DASH  %.1f" % model.dash_cooldown, Color("#c17842") if dash_ready else Color("#45423b"), Color("#fff0cf"), 12)
	var pause_rect := _pause_button_rect(view)
	draw_rect(pause_rect, Color("#29373b"))
	draw_rect(pause_rect, Color("#d2dfc9"), false, 2.0)
	_label("Ⅱ", Vector2(pause_rect.position.x + pause_rect.size.x * 0.5, pause_rect.position.y + 35.0), 20, Color("#fff0c8"), HORIZONTAL_ALIGNMENT_CENTER, pause_rect.size.x)
	_label("AUTO-FIRE  •  HOLD RIGHT MOUSE TO AIM", Vector2(view.x - 26.0, view.y - 22.0), 11, Color("#a9b5aa"), HORIZONTAL_ALIGNMENT_RIGHT, 370.0)
func _draw_upgrade(view: Vector2) -> void:
	_draw_dim(view)
	var panel := Rect2(20.0, 40.0, view.x - 40.0, view.y - 80.0)
	_draw_panel(panel, Color("#2e3b3f"), Color("#f0bd52"), 4.0)
	_label("SCRAP SHOP", Vector2(view.x * 0.5, 87.0), 32, Color("#fff1cb"), HORIZONTAL_ALIGNMENT_CENTER, view.x)
	_label("SPEND SCRAP ON A BUILD THAT FITS YOUR RUN.", Vector2(view.x * 0.5, 117.0), 13, Color("#a8e1c9"), HORIZONTAL_ALIGNMENT_CENTER, view.x)
	_draw_player_upgrade_tab(view)
	for i in range(model.weapons.size()):
		_draw_upgrade_tab(view, i)
	_draw_weapon_showcase(view)
	for i in range(mini(3, model.offer_cards.size())):
		_draw_upgrade_card(view, i)
	var reroll := _reroll_rect(view)
	_draw_button(reroll, "", Color("#4b7572"), Color("#f2f4dc"), 14)
	_draw_icon(SCRAP_SPRITE, Vector2(reroll.position.x + 37.0, reroll.position.y + 30.0), Vector2(19.0, 19.0), sin(clock * 3.4) * 0.06)
	_label("REROLL", Vector2(reroll.position.x + 108.0, reroll.position.y + 37.0), 14, Color("#f2f4dc"), HORIZONTAL_ALIGNMENT_CENTER, 100.0)
	_label("2", Vector2(reroll.end.x - 29.0, reroll.position.y + 37.0), 14, Color("#f2f4dc"), HORIZONTAL_ALIGNMENT_RIGHT, 25.0)
	_draw_button(_skip_rect(view), "DONE  •  CONTINUE", Color("#e4a948"), Color("#342b1d"), 16)
	var bought_count := 0
	for card in model.offer_cards:
		if bool(card.get("bought", false)):
			bought_count += 1
	_draw_icon(SCRAP_SPRITE, Vector2(view.x * 0.5 - 205.0, 137.0), Vector2(18.0, 18.0), sin(clock * 3.0) * 0.05)
	_label("%02d SCRAP   •   %d / %d BOUGHT   •   LEVEL %02d" % [int(round(hud_scrap_smooth)), bought_count, model.offer_cards.size(), model.level], Vector2(view.x * 0.5 - 2.0, 142.0), 12, Color("#9db2a9"), HORIZONTAL_ALIGNMENT_CENTER, view.x)
func _draw_upgrade_tab(view: Vector2, index: int) -> void:
	var rect := _upgrade_tab_rect(view, index + 1)
	var weapon: Dictionary = model.weapons[index]
	var selected: bool = not model.upgrade_is_player and index == model.upgrade_weapon_index
	var edge := Color("#f0bd52") if selected else Color("#5b7772")
	_draw_panel(rect, Color("#43504d") if selected else Color("#263337"), edge, 3.0 if selected else 1.5)
	_label(str(weapon["name"]), Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 19.0), 11, Color("#fff1ca") if selected else Color("#b5c3b9"), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 12.0)
	_label("LEVEL %d" % int(weapon["level"]), Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 39.0), 10, Color("#f0c967") if selected else Color("#839890"), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 12.0)

func _draw_weapon_showcase(view: Vector2) -> void:
	if model.upgrade_is_player:
		var player_hovered: Dictionary = {}
		for i in range(model.offer_cards.size()):
			if _upgrade_card_rect(view, i).has_point(mouse_position):
				player_hovered = model.offer_cards[i]
				break
		_draw_player_upgrade_showcase(view, player_hovered)
		return
	if model.weapons.is_empty():
		return
	var weapon: Dictionary = model.weapons[model.upgrade_weapon_index]
	var hovered_card: Dictionary = {}
	for i in range(model.offer_cards.size()):
		if _upgrade_card_rect(view, i).has_point(mouse_position):
			hovered_card = model.offer_cards[i]
			break
	var hover_stat := str(hovered_card.get("stat", ""))
	var center := Vector2(193.0, 310.0)
	draw_circle(center + Vector2(0.0, 36.0), 91.0, Color("#172327", 0.34))
	draw_circle(center, 83.0, Color("#40504a"))
	draw_arc(center, 84.0, 0.0, TAU, 56, Color("#f2c65f", 0.65), 4.0, true)
	_draw_icon(_weapon_texture(str(weapon["id"])), center, Vector2(170.0, 170.0), sin(clock * 2.4) * 0.07, Color.WHITE, 1.0 + sin(clock * 4.0) * 0.035)
	_label(str(weapon["name"]), Vector2(center.x, 415.0), 17, Color("#fff0ca"), HORIZONTAL_ALIGNMENT_CENTER, 300.0)
	_draw_badge(Rect2(center.x - 62.0, 430.0, 124.0, 27.0), "TOOL LV %d" % int(weapon["level"]), Color("#d8ad4c"), Color("#252c2d"), 12)
	_label("CURRENT STATS", Vector2(68.0, 482.0), 12, Color("#8ed9c1"))
	var damage := float(weapon["damage"])
	var damage_after := damage
	if hover_stat == "damage":
		damage_after += float(hovered_card["amount"])
	elif hover_stat == "damage_mult":
		damage_after *= 1.0 + float(hovered_card["amount"])
	elif hover_stat == "grand_slam":
		damage_after += 18.0
	elif hover_stat == "mine_feast":
		damage_after += 35.0
	var reload_time := float(weapon["cooldown"]) * (1.0 - float(weapon["fire_rate_bonus"]))
	var reload_after := reload_time
	if hover_stat == "fire_rate":
		reload_after = float(weapon["cooldown"]) * (1.0 - minf(0.72, float(weapon["fire_rate_bonus"]) + float(hovered_card["amount"])))
	var reach := float(weapon["range"])
	var reach_after := reach
	if hover_stat == "range":
		reach_after *= 1.0 + float(hovered_card["amount"])
	elif hover_stat == "grand_slam" or hover_stat == "mine_feast":
		reach_after *= 1.3
	var crit: float = float(model.crit_chance)
	var crit_after: float = minf(0.75, crit + float(hovered_card.get("amount", 0.0))) if hover_stat == "crit" else crit
	var damage_text := "DAMAGE   %.0f" % damage if is_equal_approx(damage, damage_after) else "DAMAGE   %.0f → %.0f" % [damage, damage_after]
	var reload_text := "RELOAD   %.2f s" % reload_time if is_equal_approx(reload_time, reload_after) else "RELOAD   %.2f → %.2f s" % [reload_time, reload_after]
	var reach_text := "REACH   %.0f" % reach if is_equal_approx(reach, reach_after) else "REACH   %.0f → %.0f" % [reach, reach_after]
	var crit_text := "CRIT   %d%%" % int(round(crit * 100.0)) if is_equal_approx(crit, crit_after) else "CRIT   %d%% → %d%%" % [int(round(crit * 100.0)), int(round(crit_after * 100.0))]
	var preview_color := Color("#9ce2c4") if not hovered_card.is_empty() else Color("#fff0c8")
	_label(damage_text, Vector2(74.0, 507.0), 13, preview_color if hover_stat in ["damage", "damage_mult", "grand_slam", "mine_feast"] else Color("#fff0c8"))
	_label(reload_text, Vector2(74.0, 529.0), 13, preview_color if hover_stat == "fire_rate" else Color("#fff0c8"))
	_label(reach_text, Vector2(74.0, 551.0), 13, preview_color if hover_stat in ["range", "grand_slam", "mine_feast"] else Color("#fff0c8"))
	_label(crit_text, Vector2(74.0, 573.0), 13, preview_color if hover_stat == "crit" else Color("#fff0c8"))
	var burst := int(weapon["pellets"])
	var burst_after := burst + int(hovered_card.get("amount", 0.0)) if hover_stat == "pellets" else burst
	var ricochet := int(weapon["ricochet"])
	var ricochet_after := ricochet + int(hovered_card.get("amount", 0.0)) if hover_stat == "ricochet" else ricochet
	if hover_stat == "nailgun_copies":
		_label("NAIL GUNS   %d → %d" % [1 + int(weapon["nailgun_copies"]), 1 + int(weapon["nailgun_copies"]) + int(hovered_card["amount"])], Vector2(214.0, 507.0), 12, preview_color)
	elif str(weapon["kind"]) in ["nail", "shotgun", "rocket"]:
		_label("BURST   %d → %d" % [burst, burst_after] if burst_after != burst else "BURST   %d" % burst, Vector2(214.0, 507.0), 13, preview_color if hover_stat == "pellets" else Color("#fff0c8"))
		if hover_stat == "screen_bounce":
			_label("SCREEN EDGE BOUNCES  %d → %d" % [int(weapon["screen_bounces"]), int(weapon["screen_bounces"]) + int(hovered_card["amount"])], Vector2(214.0, 529.0), 11, preview_color)
		else:
			_label("RICOCHET   %d → %d" % [ricochet, ricochet_after] if ricochet_after != ricochet else "RICOCHET   %d" % ricochet, Vector2(214.0, 529.0), 13, preview_color if hover_stat == "ricochet" else Color("#fff0c8"))
	elif str(weapon["kind"]) == "bat":
		_label("ARC   %d°" % int(130.0 + float(weapon["sweep_bonus"]) + (float(hovered_card["amount"]) if hover_stat == "sweep" else 0.0)), Vector2(214.0, 507.0), 13, preview_color if hover_stat == "sweep" else Color("#fff0c8"))
	var preview_line := "HOVER AN UPGRADE TO PREVIEW IT"
	if not hovered_card.is_empty():
		preview_line = _upgrade_preview_text(hovered_card, weapon)
	_draw_badge(Rect2(54.0, 596.0, 278.0, 29.0), preview_line, Color("#26343a"), Color("#9ce2c4") if not hovered_card.is_empty() else Color("#9eafa5"), 10)

func _draw_upgrade_card(view: Vector2, index: int) -> void:
	var base_rect := _upgrade_card_rect(view, index)
	var card: Dictionary = model.offer_cards[index]
	var weapon: Dictionary = model.weapons[model.upgrade_weapon_index]
	var is_player_card := str(card.get("category", "weapon")) == "player"
	var rarity := str(card["rarity"])
	var edge := _rarity_color(rarity)
	var hovered := base_rect.has_point(mouse_position)
	var hover_amount: float = card_hover_mix[index] if index < card_hover_mix.size() else (1.0 if hovered else 0.0)
	var entrance := clampf((clock - upgrade_enter_clock - float(index) * 0.075) / 0.42, 0.0, 1.0)
	var rect := base_rect
	var scale_up := 1.0 + hover_amount * 0.035
	rect.size *= scale_up
	rect.position -= Vector2(0.0, hover_amount * 4.0 + (1.0 - entrance) * 32.0)
	rect.position -= (rect.size - base_rect.size) * 0.5
	var bought := bool(card.get("bought", false))
	var can_buy: bool = not bought and model.scrap >= int(card["cost"])
	var pulse := 0.5 + 0.5 * sin(clock * 4.2 + float(index))
	var rarity_glow := 0.0
	if rarity == "rare":
		rarity_glow = 0.30 + pulse * 0.24
	elif rarity == "epic":
		rarity_glow = 0.48 + pulse * 0.30
	elif rarity == "legendary":
		rarity_glow = 0.68 + pulse * 0.30
	if rarity_glow > 0.0:
		draw_rect(rect.grow(4.0 + rarity_glow * 3.0), Color(edge.r, edge.g, edge.b, rarity_glow * 0.20), false, 4.0 + rarity_glow * 3.0, true)
	var flash := card_buy_flash[index] if index < card_buy_flash.size() else 0.0
	if flash > 0.0:
		draw_arc(rect.get_center(), 56.0 + (1.0 - flash) * 26.0, 0.0, TAU, 44, Color("#fff2ae", flash * 0.82), 5.0 * flash + 1.0, true)
	_draw_panel(rect, Color("#40524d") if hovered else (Color("#394548") if can_buy else (Color("#35403e") if bought else Color("#30393c"))), edge, 3.0 + hover_amount * 2.0)
	_draw_badge(Rect2(rect.position.x + 14.0, rect.position.y + 14.0, 108.0, 23.0), rarity.to_upper(), edge, Color("#182127"), 11)
	var icon: Texture2D = HERO if is_player_card else _weapon_texture(str(card["weapon_id"]))
	var icon_bob := sin(clock * 2.5 + float(index)) * (3.0 + hover_amount * 5.0)
	_draw_icon(icon, Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 82.0 + icon_bob - (1.0 - entrance) * 15.0), Vector2(70.0, 70.0), sin(clock * 2.0 + float(index)) * 0.05, Color.WHITE, 1.0 + sin(clock * 4.0 + float(index)) * 0.035)
	_label(str(card["name"]), Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 139.0), 16, Color("#fff1ce"), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 24.0)
	_label(str(card["description"]), Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 170.0), 12, Color("#c0cec1"), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 28.0)
	_draw_badge(Rect2(rect.position.x + 18.0, rect.position.y + 194.0, rect.size.x - 36.0, 45.0), _player_upgrade_preview_text(card) if is_player_card else _upgrade_preview_text(card, weapon), Color("#26343a"), Color("#9ce2c4") if hovered else Color("#cfddc7"), 12)
	var cost_rect := Rect2(rect.position.x + 18.0, rect.end.y - 51.0, rect.size.x - 36.0, 38.0)
	if bought:
		_draw_button(cost_rect, "PURCHASED  ✓", Color("#568d72"), Color("#efffe4"), 12)
	else:
		_draw_button(cost_rect, "", Color("#d8ad4c") if can_buy else Color("#59635f"), Color("#252c2d"), 12)
		_draw_icon(GEM_SPRITE, Vector2(cost_rect.position.x + 50.0, cost_rect.position.y + 19.0), Vector2(21.0, 21.0), sin(clock * 3.0 + float(index)) * 0.06)
		_label("%d" % int(card["cost"]), Vector2(cost_rect.position.x + 68.0, cost_rect.position.y + 25.0), 13, Color("#fff1ce") if can_buy else Color("#cad1c8"))
		_label("BUY UPGRADE", Vector2(cost_rect.position.x + cost_rect.size.x * 0.70, cost_rect.position.y + 25.0), 12, Color("#252c2d"), HORIZONTAL_ALIGNMENT_CENTER, cost_rect.size.x * 0.50)
func _draw_player_upgrade_showcase(_view: Vector2, hovered_card: Dictionary) -> void:
	var center := Vector2(193.0, 310.0)
	draw_circle(center + Vector2(0.0, 36.0), 91.0, Color("#172327", 0.34))
	draw_circle(center, 83.0, Color("#40504a"))
	draw_arc(center, 84.0, 0.0, TAU, 56, Color("#f2c65f", 0.65), 4.0, true)
	_draw_icon(HERO, center, Vector2(160.0, 160.0), sin(clock * 2.4) * 0.05, Color.WHITE, 1.0 + sin(clock * 4.0) * 0.035)
	_label("SCRAPPER", Vector2(center.x, 415.0), 17, Color("#fff0ca"), HORIZONTAL_ALIGNMENT_CENTER, 300.0)
	_draw_badge(Rect2(center.x - 75.0, 430.0, 150.0, 27.0), "PLAYER LV %d" % model.player_upgrade_level, Color("#d8ad4c"), Color("#252c2d"), 12)
	_label("CURRENT STATS", Vector2(68.0, 482.0), 12, Color("#8ed9c1"))
	var stat := str(hovered_card.get("stat", ""))
	var amount := float(hovered_card.get("amount", 0.0))
	var hp_after: float = model.player_max_health
	if stat in ["max_health", "tank"]:
		hp_after += amount
	var speed_before: float = 310.0 * (1.0 + model.player_move_speed_bonus)
	var speed_after: float = speed_before
	if stat == "move_speed":
		speed_after = 310.0 * (1.0 + minf(0.50, model.player_move_speed_bonus + amount))
	var pickup_after: float = model.player_pickup_range
	if stat == "pickup_range":
		pickup_after *= 1.0 + amount
	var armor_after: float = model.player_damage_reduction
	if stat == "armor":
		armor_after = minf(0.55, armor_after + amount)
	elif stat == "tank":
		armor_after = minf(0.55, armor_after + 0.12)
	var damage_after: float = model.player_damage_bonus
	if stat == "damage_mult":
		damage_after = minf(0.60, damage_after + amount)
	var base := Color("#fff0c8")
	var preview := Color("#9ce2c4") if not hovered_card.is_empty() else base
	_label("HEALTH   %.0f → %.0f" % [model.player_max_health, hp_after] if hp_after != model.player_max_health else "HEALTH   %.0f" % model.player_max_health, Vector2(74.0, 507.0), 13, preview if stat in ["max_health", "tank"] else base)
	_label("MOVE   %.0f → %.0f" % [speed_before, speed_after] if speed_after != speed_before else "MOVE   %.0f" % speed_before, Vector2(74.0, 529.0), 13, preview if stat == "move_speed" else base)
	_label("PICKUP REACH   %.0f → %.0f" % [model.player_pickup_range, pickup_after] if pickup_after != model.player_pickup_range else "PICKUP REACH   %.0f" % model.player_pickup_range, Vector2(74.0, 551.0), 12, preview if stat == "pickup_range" else base)
	_label("ARMOR   %d%%" % int(round(model.player_damage_reduction * 100.0)) if is_equal_approx(armor_after, model.player_damage_reduction) else "ARMOR   %d%% → %d%%" % [int(round(model.player_damage_reduction * 100.0)), int(round(armor_after * 100.0))], Vector2(214.0, 507.0), 12, preview if stat in ["armor", "tank"] else base)
	_label("TOOL DMG   %d%%" % int(round(model.player_damage_bonus * 100.0)) if is_equal_approx(damage_after, model.player_damage_bonus) else "TOOL DMG   %d%% → %d%%" % [int(round(model.player_damage_bonus * 100.0)), int(round(damage_after * 100.0))], Vector2(214.0, 529.0), 12, preview if stat == "damage_mult" else base)
	var preview_line := "HOVER AN UPGRADE TO PREVIEW IT"
	if not hovered_card.is_empty():
		preview_line = _player_upgrade_preview_text(hovered_card)
	_draw_badge(Rect2(54.0, 596.0, 278.0, 29.0), preview_line, Color("#26343a"), Color("#9ce2c4") if not hovered_card.is_empty() else Color("#9eafa5"), 10)

func _player_upgrade_preview_text(card: Dictionary) -> String:
	var amount := float(card["amount"])
	match str(card["stat"]):
		"max_health":
			return "MAX HP  %.0f  →  %.0f" % [model.player_max_health, model.player_max_health + amount]
		"move_speed":
			var current_speed: float = 310.0 * (1.0 + model.player_move_speed_bonus)
			var next_speed: float = 310.0 * (1.0 + minf(0.50, model.player_move_speed_bonus + amount))
			return "MOVE SPEED  %.0f  →  %.0f" % [current_speed, next_speed]
		"pickup_range":
			return "PICKUP REACH  %.0f  →  %.0f" % [model.player_pickup_range, model.player_pickup_range * (1.0 + amount)]
		"armor":
			return "DAMAGE TAKEN  %d%%  →  %d%%" % [100 - int(round(model.player_damage_reduction * 100.0)), 100 - int(round(minf(0.55, model.player_damage_reduction + amount) * 100.0))]
		"damage_mult":
			return "ALL TOOL DAMAGE  %d%%  →  %d%%" % [100 + int(round(model.player_damage_bonus * 100.0)), 100 + int(round(minf(0.60, model.player_damage_bonus + amount) * 100.0))]
		"tank":
			return "MAX HP +60  •  ARMOR +12%"
	return "PLAYER UPGRADE  •  READY TO GO"

func _upgrade_preview_text(card: Dictionary, weapon: Dictionary) -> String:
	var stat := str(card["stat"])
	var amount := float(card["amount"])
	match stat:
		"damage", "damage_mult":
			var after_damage := float(weapon["damage"]) + amount if stat == "damage" else float(weapon["damage"]) * (1.0 + amount)
			return "DAMAGE  %.0f  →  %.0f" % [float(weapon["damage"]), after_damage]
		"range":
			return "RANGE  %.0f  →  %.0f" % [float(weapon["range"]), float(weapon["range"]) * (1.0 + amount)]
		"fire_rate":
			var current_reload := float(weapon["cooldown"]) * (1.0 - float(weapon["fire_rate_bonus"]))
			var next_reload := float(weapon["cooldown"]) * (1.0 - minf(0.72, float(weapon["fire_rate_bonus"]) + amount))
			return "RELOAD  %.2f s  →  %.2f s" % [current_reload, next_reload]
		"crit":
			return "CRIT  %d%%  →  %d%%" % [int(model.crit_chance * 100.0), int(minf(0.75, model.crit_chance + amount) * 100.0)]
		"pellets":
			return "BURST  %d  →  %d" % [int(weapon["pellets"]), mini(10, int(weapon["pellets"]) + int(amount))]
		"ricochet":
			return "RICOCHET  %d  →  %d" % [int(weapon["ricochet"]), mini(4, int(weapon["ricochet"]) + int(amount))]
		"screen_bounce":
			return "SCREEN EDGE BOUNCES  %d  →  %d" % [int(weapon["screen_bounces"]), mini(4, int(weapon["screen_bounces"]) + int(amount))]
		"nailgun_copies":
			return "NAIL GUNS  %d  →  %d" % [1 + int(weapon["nailgun_copies"]), 1 + int(weapon["nailgun_copies"]) + int(amount)]
		"fire_trail":
			return "FIRE TRAIL  OFF  →  ON"
		"splash":
			return "SPLASH RADIUS  %d  →  %d" % [int(weapon["splash"]), int(float(weapon["splash"]) + amount)]
		"speed":
			return "PROJECTILE SPEED  +%d%%" % int(amount * 100.0)
		"sweep":
			return "SWING ARC  %d°  →  %d°" % [int(130.0 + float(weapon["sweep_bonus"])), int(130.0 + float(weapon["sweep_bonus"]) + amount)]
		"grand_slam":
			return "DAMAGE +18  •  REACH +30%"
		"mine_feast":
			return "BLAST DAMAGE +35  •  RADIUS +30%"
	return "UPGRADE  •  READY TO BONK"
func _draw_shop(view: Vector2) -> void:
	_draw_dim(view)
	var panel := Rect2(view.x * 0.5 - 532.0, 48.0, 1064.0, view.y - 96.0)
	_draw_panel(panel, Color("#303b3d"), Color("#78d9c2"))
	_label("THE WASTELAND TOOL MARKET", Vector2(view.x * 0.5, 106.0), 34, Color("#fff1c8"), HORIZONTAL_ALIGNMENT_CENTER, view.x)
	_label("SPEND SCRAP TO ADD ANOTHER TOOL TO THIS RUN", Vector2(view.x * 0.5, 139.0), 14, Color("#a9e1d0"), HORIZONTAL_ALIGNMENT_CENTER, view.x)
	if model.shop_options.is_empty():
		_label("YOU'VE BOUGHT EVERYTHING. THAT'S A LOT OF CUTLERY.", Vector2(view.x * 0.5, view.y * 0.52), 18, Color("#f3d17c"), HORIZONTAL_ALIGNMENT_CENTER, view.x * 0.8)
	for i in range(mini(3, model.shop_options.size())):
		_draw_shop_card(view, i)
	_draw_button(_shop_continue_rect(view), "BACK TO THE SCRAP", Color("#e4b54e"), Color("#33291a"), 18)
	_label("WAVE PAUSED • LEVEL %d • %d SCRAP IN POCKET" % [model.level, model.scrap], Vector2(view.x * 0.5, view.y - 22.0), 12, Color("#adbbb1"), HORIZONTAL_ALIGNMENT_CENTER, view.x)

func _draw_shop_card(view: Vector2, index: int) -> void:
	var rect := _shop_card_rect(view, index)
	var weapon_id: String = model.shop_options[index]
	var weapon: Dictionary = Rules.WEAPONS[weapon_id]
	var price := int(weapon["price"])
	var can_buy: bool = model.scrap >= price
	_draw_panel(rect, Color("#354342") if can_buy else Color("#303739"), Color("#7bd9c3") if can_buy else Color("#62716d"), 3)
	_draw_icon(_weapon_texture(weapon_id), Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 83.0), Vector2(112.0, 112.0), sin(clock * 2.0 + float(index)) * 0.04)
	_label(str(weapon["name"]), Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 157.0), 17, Color("#fff0c8"), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 20.0)
	_label(str(weapon["tagline"]), Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + 182.0), 13, Color("#b7c8bb"), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 20.0)
	var cost_rect := Rect2(rect.position.x + rect.size.x * 0.5 - 84.0, rect.end.y - 45.0, 168.0, 32.0)
	_draw_button(cost_rect, "", Color("#e7ba54") if can_buy else Color("#56635f"), Color("#282d28"), 13)
	_draw_icon(SCRAP_SPRITE, Vector2(cost_rect.position.x + 38.0, cost_rect.position.y + 16.0), Vector2(20.0, 20.0), sin(clock * 3.0 + float(index)) * 0.05)
	_label("%d  BUY TOOL" % price, Vector2(cost_rect.position.x + 56.0, cost_rect.position.y + 22.0), 12, Color("#282d28"), HORIZONTAL_ALIGNMENT_CENTER, 104.0)
func _map_world_to_minimap(world_position: Vector2, map_rect: Rect2) -> Vector2:
	var normalized := (world_position + Rules.ARENA_HALF) / (Rules.ARENA_HALF * 2.0)
	return map_rect.position + normalized * map_rect.size

func _draw_minimap(view: Vector2) -> void:
	var frame := Rect2(view.x - 202.0, 190.0, 180.0, 122.0)
	_draw_panel(frame, Color("#243136", 0.96), Color("#d6b360"), 2.0)
	var map_rect := Rect2(frame.position + Vector2(7.0, 19.0), frame.size - Vector2(14.0, 26.0))
	draw_rect(map_rect, Color("#68796d"))
	draw_line(Vector2(map_rect.position.x, map_rect.position.y + map_rect.size.y * 0.5), Vector2(map_rect.end.x, map_rect.position.y + map_rect.size.y * 0.5), Color("#d2c28e", 0.20), 1.0)
	draw_line(Vector2(map_rect.position.x + map_rect.size.x * 0.5, map_rect.position.y), Vector2(map_rect.position.x + map_rect.size.x * 0.5, map_rect.end.y), Color("#d2c28e", 0.20), 1.0)
	var camera_origin: Vector2 = model.player_position - view * 0.5
	var view_min := _map_world_to_minimap(camera_origin, map_rect)
	var view_max := _map_world_to_minimap(camera_origin + view, map_rect)
	draw_rect(Rect2(view_min, view_max - view_min), Color("#d6dfbb", 0.13), false, 1.0)
	for enemy in model.enemies:
		var point: Vector2 = _map_world_to_minimap(enemy["pos"], map_rect)
		if enemy["state"] == "warning":
			draw_circle(point, 2.0, Color("#ffc76a"))
		elif enemy["kind"] == "roastboss":
			draw_circle(point, 4.0, Color("#ff775f"))
		else:
			draw_circle(point, 2.6, Color("#ed7668"))
	if model.event_active:
		var supply_point: Vector2 = _map_world_to_minimap(model.event_position, map_rect)
		draw_circle(supply_point, 4.0 + sin(clock * 10.0) * 1.0, Color("#ffe78a"))
	var player_point := _map_world_to_minimap(model.player_position, map_rect)
	draw_circle(player_point, 5.2, Color("#253439"))
	draw_circle(player_point, 3.6, Color("#8df0cc"))
	_label("YOU", player_point + Vector2(0.0, -6.0), 8, Color("#f6f5dc"), HORIZONTAL_ALIGNMENT_CENTER, 28.0)
	_label("FIELD SCAN", Vector2(frame.position.x + frame.size.x * 0.5, frame.position.y + 14.0), 9, Color("#cbd9bb"), HORIZONTAL_ALIGNMENT_CENTER, frame.size.x)

func _draw_supply_arrow(view: Vector2) -> void:
	if not model.event_active:
		return
	var camera_origin: Vector2 = model.player_position - view * 0.5
	var target: Vector2 = model.event_position - camera_origin
	if target.x > 72.0 and target.x < view.x - 72.0 and target.y > 140.0 and target.y < view.y - 96.0:
		return
	var center := view * 0.5
	var delta := target - center
	if delta.length_squared() < 0.001:
		return
	var limit_x := 1.0e9
	var limit_y := 1.0e9
	if delta.x > 0.0:
		limit_x = (view.x - 78.0 - center.x) / delta.x
	elif delta.x < 0.0:
		limit_x = (78.0 - center.x) / delta.x
	if delta.y > 0.0:
		limit_y = (view.y - 104.0 - center.y) / delta.y
	elif delta.y < 0.0:
		limit_y = (142.0 - center.y) / delta.y
	var edge_scale := maxf(0.0, minf(limit_x, limit_y))
	var point := center + delta * edge_scale
	var direction := delta.normalized()
	var side := Vector2(-direction.y, direction.x)
	var pulse := 1.0 + sin(clock * 9.0) * 0.10
	draw_circle(point, 22.0 * pulse, Color("#ffc552", 0.18))
	draw_line(point - direction * 18.0 + side * 12.0, point + direction * 4.0, Color("#33291d"), 9.0, true)
	draw_line(point - direction * 18.0 - side * 12.0, point + direction * 4.0, Color("#33291d"), 9.0, true)
	draw_line(point - direction * 18.0 + side * 12.0, point + direction * 4.0, Color("#ffe285"), 4.0, true)
	draw_line(point - direction * 18.0 - side * 12.0, point + direction * 4.0, Color("#ffe285"), 4.0, true)
	_label("%dm" % int(round(model.player_position.distance_to(model.event_position))), point + side * 24.0, 11, Color("#fff0bd"), HORIZONTAL_ALIGNMENT_CENTER, 85.0)


func _draw_pause(view: Vector2) -> void:
	_draw_dim(view)
	_label("TAKE A BREATHER", Vector2(view.x * 0.5, view.y * 0.40), 35, Color("#fff0c5"), HORIZONTAL_ALIGNMENT_CENTER, view.x)
	_draw_button(_pause_resume_rect(view), "BACK TO THE BONK ZONE", Color("#e6b951"), Color("#30291d"), 18)
	_draw_button(_pause_settings_rect(view), "JUICE SETTINGS", Color("#4b7572"), Color("#f1ead1"), 15)
	_draw_button(_pause_title_rect(view), "RETURN TO LOADOUT", Color("#465956"), Color("#f1ead1"), 15)

func _draw_settings(view: Vector2) -> void:
	_draw_dim(view)
	var panel := _settings_panel_rect(view)
	_draw_panel(panel, Color("#2d3b3e"), Color("#f0bd52"), 4.0)
	_label("JUICE SETTINGS", Vector2(view.x * 0.5, panel.position.y + 56.0), 32, Color("#fff1c8"), HORIZONTAL_ALIGNMENT_CENTER, panel.size.x)
	_label("Tune the little pauses and big bonks to your taste.", Vector2(view.x * 0.5, panel.position.y + 88.0), 14, Color("#acc8bb"), HORIZONTAL_ALIGNMENT_CENTER, panel.size.x)
	var row_y := panel.position.y + 139.0
	_label("KILL HITSTOP", Vector2(panel.position.x + 42.0, row_y + 16.0), 16, Color("#fff0c9"))
	_label("Freeze on a knockout", Vector2(panel.position.x + 42.0, row_y + 37.0), 12, Color("#9eafa5"))
	_draw_badge(Rect2(view.x * 0.5 + 65.0, row_y, 104.0, 40.0), "%d ms" % int(round(kill_freeze_seconds * 1000.0)), Color("#3d5350"), Color("#f8dda0"), 14)
	_draw_button(_settings_minus_rect(view, 0), "−", Color("#40524e"), Color("#fff0c8"), 20)
	_draw_button(_settings_plus_rect(view, 0), "+", Color("#b17d37"), Color("#fff0c8"), 20)
	row_y += 75.0
	_label("MULTI-HIT JUICE", Vector2(panel.position.x + 42.0, row_y + 16.0), 16, Color("#fff0c9"))
	_label("Unique enemies hit in one sweep", Vector2(panel.position.x + 42.0, row_y + 37.0), 12, Color("#9eafa5"))
	_draw_badge(Rect2(view.x * 0.5 + 65.0, row_y, 104.0, 40.0), "%d enemies" % combo_hit_threshold, Color("#3d5350"), Color("#f8dda0"), 13)
	_draw_button(_settings_minus_rect(view, 1), "−", Color("#40524e"), Color("#fff0c8"), 20)
	_draw_button(_settings_plus_rect(view, 1), "+", Color("#b17d37"), Color("#fff0c8"), 20)
	row_y += 75.0
	_label("MULTI-KILL JUICE", Vector2(panel.position.x + 42.0, row_y + 16.0), 16, Color("#fff0c9"))
	_label("Knockouts inside the combo window", Vector2(panel.position.x + 42.0, row_y + 37.0), 12, Color("#9eafa5"))
	_draw_badge(Rect2(view.x * 0.5 + 65.0, row_y, 104.0, 40.0), "%d kills" % combo_kill_threshold, Color("#3d5350"), Color("#f8dda0"), 13)
	_draw_button(_settings_minus_rect(view, 2), "−", Color("#40524e"), Color("#fff0c8"), 20)
	_draw_button(_settings_plus_rect(view, 2), "+", Color("#b17d37"), Color("#fff0c8"), 20)
	var shake_text := "SCREEN SHAKE  •  ON" if screen_shake_enabled else "SCREEN SHAKE  •  OFF"
	_draw_button(_settings_shake_rect(view), shake_text, Color("#4b7572"), Color("#f1ead1"), 14)
	_draw_button(_settings_close_rect(view), "DONE", Color("#e6b951"), Color("#30291d"), 17)

func _draw_game_over(view: Vector2) -> void:
	_draw_dim(view)
	var panel := Rect2(view.x * 0.5 - 320.0, view.y * 0.5 - 225.0, 640.0, 450.0)
	_draw_panel(panel, Color("#3d3437"), Color("#f07d68"))
	_draw_icon(ENEMY_SLUG, Vector2(view.x * 0.5, panel.position.y + 102.0), Vector2(120.0, 120.0), sin(clock * 3.0) * 0.08)
	_label("LUNCH BREAK OVER", Vector2(view.x * 0.5, panel.position.y + 190.0), 34, Color("#fff0cf"), HORIZONTAL_ALIGNMENT_CENTER, 610.0)
	_label("WAVE %d  •  %d MUTANTS BONKED  •  %d SCRAP COLLECTED  •  %d GEMS BANKED" % [model.wave, model.total_kills, model.total_scrap_earned, model.total_gems_earned], Vector2(view.x * 0.5, panel.position.y + 231.0), 14, Color("#c4cbc0"), HORIZONTAL_ALIGNMENT_CENTER, 610.0)
	_draw_button(_retry_rect(view), "ONE MORE RUN", Color("#e2af4c"), Color("#30291b"), 18)
	_draw_button(_title_rect(view), "BACK TO LOADOUT", Color("#465653"), Color("#efe9d2"), 15)

func _draw_victory(view: Vector2) -> void:
	_draw_dim(view)
	_label("THE WASTELAND IS WELL FED.", Vector2(view.x * 0.5, view.y * 0.37), 36, Color("#fff1ca"), HORIZONTAL_ALIGNMENT_CENTER, view.x)
	_draw_icon(HERO, Vector2(view.x * 0.5, view.y * 0.54), Vector2(180.0, 180.0), sin(clock * 2.4) * 0.06)
	_label("20 WAVES SURVIVED  •  %d MUTANTS BONKED" % model.total_kills, Vector2(view.x * 0.5, view.y * 0.7), 18, Color("#afe5ca"), HORIZONTAL_ALIGNMENT_CENTER, view.x)
	_draw_button(_title_rect(view), "BACK TO LOADOUT", Color("#e7b44d"), Color("#302a1c"), 16)

func _draw_message(view: Vector2) -> void:
	var alpha := clampf(message_time / 0.35, 0.0, 1.0)
	_draw_badge(Rect2(view.x * 0.5 - 240.0, view.y - 105.0, 480.0, 42.0), screen_message, Color(0.13, 0.18, 0.19, 0.94 * alpha), Color(1.0, 0.9, 0.7, alpha), 14)

func _draw_dim(view: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, view), Color(0.025, 0.04, 0.05, 0.80))

func _draw_panel(rect: Rect2, fill: Color, accent: Color, border_width: float = 2.0) -> void:
	draw_rect(Rect2(rect.position + Vector2(0.0, 6.0), rect.size), Color(0.05, 0.08, 0.09, 0.58))
	draw_rect(rect, fill)
	draw_rect(rect, Color("#18232a"), false, border_width + 3.0)
	draw_rect(rect, accent, false, border_width)
	draw_rect(Rect2(rect.position + Vector2(10.0, 8.0), Vector2(rect.size.x - 20.0, 4.0)), Color(accent.r, accent.g, accent.b, 0.45))
	draw_circle(rect.position + Vector2(11.0, 11.0), 3.0, Color("#fff0c4", 0.74))
	draw_circle(Vector2(rect.end.x - 11.0, rect.end.y - 11.0), 3.0, Color("#fff0c4", 0.45))

func _draw_bar(rect: Rect2, ratio: float, color: Color) -> void:
	draw_rect(Rect2(rect.position + Vector2(0, 3.0), rect.size), Color("#10191f"))
	draw_rect(rect, Color("#10191f"), false, 2.0)
	var inner := Rect2(rect.position + Vector2(3.0, 3.0), Vector2(maxf(0.0, rect.size.x - 6.0), maxf(0.0, rect.size.y - 6.0)))
	draw_rect(inner, Color("#4a5350"))
	var width: float = inner.size.x * clampf(ratio, 0.0, 1.0)
	if width > 1.0:
		draw_rect(Rect2(inner.position, Vector2(width, inner.size.y)), color)
		draw_rect(Rect2(inner.position, Vector2(width, maxf(2.0, inner.size.y * 0.26))), Color(1.0, 1.0, 1.0, 0.25))

func _draw_button(rect: Rect2, text: String, fill: Color, text_color: Color, size: int) -> void:
	_draw_panel(rect, fill, Color("#fff0bd", 0.75), 2.0)
	_label(text, Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + rect.size.y * 0.64), size, text_color, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 14.0)

func _draw_badge(rect: Rect2, text: String, fill: Color, text_color: Color, size: int) -> void:
	draw_rect(rect, Color("#172129", 0.66))
	draw_rect(rect, fill)
	_label(text, Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y + rect.size.y * 0.68), size, text_color, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 8.0)

func _label(text: String, anchor: Vector2, font_size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	var font: Font = ThemeDB.fallback_font
	var draw_position: Vector2 = anchor
	if width > 0.0:
		if align == HORIZONTAL_ALIGNMENT_CENTER:
			draw_position.x -= width * 0.5
		elif align == HORIZONTAL_ALIGNMENT_RIGHT:
			draw_position.x -= width
	draw_string(font, draw_position + Vector2(1.0, 1.5), text, align, width, font_size, Color(0.035, 0.06, 0.07, color.a * 0.42))
	draw_string(font, draw_position, text, align, width, font_size, color)

func _draw_icon(tex: Texture2D, center: Vector2, target_size: Vector2, angle: float = 0.0, tint: Color = Color.WHITE, squash: float = 1.0) -> void:
	if tex == null:
		return
	var source_size := Vector2(float(tex.get_width()), float(tex.get_height()))
	var draw_center := center
	if world_transform_active:
		draw_center = world_center * (1.0 - world_zoom) + center * world_zoom
		target_size *= world_zoom
	var sprite_scale: Vector2 = target_size / source_size
	sprite_scale.y *= squash
	draw_set_transform(draw_center, angle, sprite_scale)
	draw_texture(tex, -source_size * 0.5, tint)
	if world_transform_active:
		draw_set_transform(world_center * (1.0 - world_zoom), 0.0, Vector2(world_zoom, world_zoom))
	else:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _weapon_texture(weapon_id: String) -> Texture2D:
	match weapon_id:
		"shotgun":
			return ICON_SHOTGUN
		"bat":
			return ICON_BAT
		"tinmine":
			return ICON_MINE
		"canlauncher":
			return ICON_ROCKET
		_:
			return ICON_NAILGUN

func _enemy_texture(enemy_id: String) -> Texture2D:
	match enemy_id:
		"pizzabiter":
			return ENEMY_PIZZA
		"sodaimp":
			return ENEMY_SODA
		"picklepunk":
			return ENEMY_PICKLE
		"mushroom":
			return ENEMY_MUSHROOM
		"mustard":
			return ENEMY_MUSTARD
		"roastboss":
			return ENEMY_BOSS
		_:
			return ENEMY_SLUG

func _combat_direction() -> Vector2:
	var manual := _aim_input()
	if manual.length_squared() > 0.04:
		return manual.normalized()
	var best_direction: Vector2 = model.movement_facing
	var best_distance := INF
	for enemy in model.enemies:
		if enemy["state"] == "warning":
			continue
		var offset: Vector2 = enemy["pos"] - model.player_position
		var distance := offset.length_squared()
		if distance < best_distance:
			best_distance = distance
			best_direction = offset.normalized()
	return best_direction

func _rarity_color(rarity: String) -> Color:
	match rarity:
		"uncommon":
			return Color("#61cba0")
		"rare":
			return Color("#6fb9ed")
		"epic":
			return Color("#c18be3")
		"legendary":
			return Color("#ff8b67")
		_:
			return Color("#e2bd5e")
