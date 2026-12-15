extends Node3D
## FSB Signal • Raghed. Local audio only. Dialogue recordings and synthesis
## credits are in res://assets/audio/CREDITS.md. The application uses no TTS API.
const CLIP_DIR := "res://assets/audio/"
const TEXT := {
 "hero_wifi": "Salut ! Ça passe, le Wi-Fi, par ici ?",
 "wifi": "Dans la cour, oui. Au fond de l’amphi, ça coupe.",
 "hero_library": "Tu sais où est la bibliothèque ?",
 "library": "Tu vois le grand bâtiment au milieu ? C’est là.",
 "hero_class": "On a cours dans quelle salle ?",
 "class": "Regarde l’emploi du temps. Ils ont changé de salle.",
 "hero_measure": "Je peux tester le réseau ici ?",
 "measure": "Bien sûr ! Essaie aussi près des fenêtres.",
 "hero_thanks": "Merci, à tout à l’heure !",
 "bye": "Avec plaisir. Bon courage !",
 "hero_scan": "Je peux vous aider ?",
 "scan": "On perd la connexion en E zéro douze. Tu peux vérifier le réseau ?",
 "hero_find": "Je vais comparer avec la cour.",
 "hero_done": "Voilà, j’ai les deux relevés !",
 "chat_notes": "Tu m’envoies tes notes après le cours ?",
 "chat_tp": "On se retrouve après le TP ?",
 "chat_biblio": "On révise ensemble à la bibliothèque ?",
 "chat_card": "Ah, j’ai oublié ma carte !",
 "chat_time": "On a encore dix minutes avant le cours.",
 "chat_e012": "En E zéro douze, le Wi-Fi rame encore.",
 "chat_dossier": "C’est bon, j’ai déposé le dossier.",
 "chat_groupe": "Attends, je préviens le groupe.",
 "hall_prof": "Ça y est, le prof est arrivé.",
 "hall_windows": "Garde-moi une place près de la fenêtre !",
 "hall_chair": "Il reste deux places au premier rang.",
 "hall_phone": "Tu peux mettre ton téléphone en silencieux ?",
 "hall_corridor": "Dans le couloir, ça passe mieux.",
 "hall_labo": "Le labo, c’est par là ?",
 "yard_cafe": "Un café à la buvette, ça te dit ?",
 "yard_vent": "Quel vent aujourd’hui, à Bizerte !",
 "yard_brik": "Je prendrais bien une brik à midi.",
 "yard_mer": "On va au vieux port après les cours ?",
 "yard_break": "On fait une pause à l’ombre ?",
 "yard_bus": "Le bus pour Zarzouna était plein, ce matin.",
 "yard_bridge": "Le pont était levé ce matin. Quelle attente !",
 "yard_signal": "Ici, dans la cour, ça charge tout de suite."
}
const COMMON := ["chat_notes","chat_tp","chat_biblio","chat_card","chat_time","chat_e012","chat_dossier","chat_groupe"]
const HALL := ["hall_prof","hall_windows","hall_chair","hall_phone","hall_corridor","hall_labo"]
const YARD := ["yard_cafe","yard_vent","yard_brik","yard_mer","yard_break","yard_bus","yard_bridge","yard_signal"]

var _host
var _loaded: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _beds: Array[AudioStreamPlayer] = []
var _feet: Array[AudioStreamPlayer] = []
var _raghed: AudioStreamPlayer
var _other: AudioStreamPlayer3D
var _wildlife: AudioStreamPlayer3D
var _meter: AudioStreamPlayer
var _previous := Vector3.ZERO
var _active := false
var _inside := false
var _ground := true
var _step := 0.0
var _next_foot := 0
var _last_sole := -1
var _next_bird := 2.6
var _next_chat := 2.0
var _voice_lock := 0.0
var _chat_recent: Array[String] = []
var _air := 0.0
var _fade := 0.0
var _duck := 0.0
var enabled := true
var voice_shift:=1.0

func _clip(key: String) -> AudioStream:
	if not _loaded.has(key):
		var path := CLIP_DIR + key + ".ogg"
		_loaded[key] = load(path) if ResourceLoader.exists(path) else null
	return _loaded[key] as AudioStream

func _plain() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	add_child(p)
	return p

func _spatial(radius: float, near_m: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.unit_size = near_m
	p.max_distance = radius
	p.max_db = 0.0
	p.panning_strength = 0.78
	p.attenuation_filter_cutoff_hz = 6300.0
	add_child(p)
	return p

func build(host) -> void:
	if _raghed != null:
		return
	_host = host
	_rng.randomize()
	for key in ["breeze", "room", "murmur"]:
		var p := _plain()
		p.volume_db = -80.0
		var loop := _clip(key) as AudioStreamOggVorbis
		if loop:
			loop.loop = true
			p.stream = loop
		_beds.append(p)
	for i in 4:
		_feet.append(_plain())
	_raghed = _plain()
	_other = _spatial(25.0, 5.2)
	_wildlife = _spatial(40.0, 9.0)
	_meter = _plain()

func text_for(id: String) -> String:
	return str(TEXT.get(id, ""))

func _voice(id: String, woman: bool) -> AudioStream:
	if not TEXT.has(id):
		return null
	var prefix := "y_" if id.begins_with("hero_") else ("f_" if woman else "m_")
	return _clip(prefix + id)

func duration_for(id: String, woman: bool = true) -> float:
	var take := _voice(id, woman)
	return take.get_length() if take else 0.0

func stop_voice() -> void:
	_voice_lock = 0.0
	if _raghed != null:
		_raghed.stop()
		_other.stop()
	_next_chat = maxf(_next_chat, 3.5)

func set_enabled(on: bool) -> void:
	enabled = on
	if not on and _raghed != null:
		stop_voice()
		for node in get_children():
			if node is AudioStreamPlayer or node is AudioStreamPlayer3D:
				node.stop()
		_fade = 0.0

func say(id: String, pos: Vector3, woman: bool = true) -> float:
	var take := _voice(id, woman)
	if take == null:
		return 0.0
	var seconds := take.get_length() / (1.0 if id.begins_with("hero_") else voice_shift)
	if not enabled or _raghed == null:
		return seconds
	stop_voice()
	_voice_lock = seconds + 0.15
	_next_chat = seconds + _rng.randf_range(5.0, 7.0)
	if id.begins_with("hero_"):
		_raghed.stream = take
		_raghed.volume_db = -3.6
		_raghed.play()
	else:
		_other.global_position = pos + Vector3.UP * 1.47
		_other.stream = take
		_other.max_db = -3.5
		_other.volume_db = -3.5
		_other.pitch_scale = voice_shift
		_other.play()
	return seconds

func chatter(pos: Vector3, woman: bool = true) -> String:
	if not enabled or not _active or _next_chat > 0.0 or _voice_lock > 0.0:
		return ""
	var d := pos.distance_to(_previous)
	if d > (5.8 if _inside else 8.6):
		return ""
	var ids: Array = COMMON + (HALL if _inside else YARD)
	var id := str(ids[_rng.randi_range(0, ids.size()-1)])
	if _chat_recent.has(id):
		return ""
	var seconds := say(id, pos, woman)
	if seconds <= 0.0:
		return ""
	_other.max_db = -8.0
	_other.volume_db = -8.0
	_next_chat = seconds + _rng.randf_range(8.5, 15.5)
	_chat_recent.append(id)
	if _chat_recent.size() > 8:
		_chat_recent.pop_front()
	return id

func cue(success: bool = true) -> void:
	if enabled and _meter:
		_meter.stream = _clip("meter_1" if success else "meter_0")
		_meter.volume_db = -11.0
		if _meter.stream:
			_meter.play()

func _move_sound(landed: bool, fast: bool) -> void:
	var p := _feet[_next_foot]
	_next_foot = (_next_foot + 1) % _feet.size()
	var idx := _rng.randi_range(0,5)
	if idx == _last_sole:
		idx = (idx + 1) % 6
	_last_sole = idx
	var file := ("tile_" if _inside else "pave_") + ("land" if landed else str(idx))
	p.stream = _clip(file)
	p.pitch_scale = _rng.randf_range(0.94,1.05) * (1.08 if fast else 1.0)
	p.volume_db = (-5.8 if landed else (-9.4 if fast else -12.4)) + _rng.randf_range(-1.2,0.7) - 4.5 * _duck
	if p.stream:
		p.play()

func _bird(bodypos: Vector3) -> void:
	var rad := _rng.randf_range(4.5, 12.0)
	var angle := _rng.randf_range(-PI, PI)
	_wildlife.global_position = bodypos + Vector3(cos(angle)*rad, _rng.randf_range(3.0,6.2), sin(angle)*rad)
	_wildlife.stream = _clip("bird_"+str(_rng.randi_range(0,5)))
	_wildlife.volume_db = _rng.randf_range(-16.8,-12.7)
	_wildlife.pitch_scale = _rng.randf_range(.90,1.06)
	if _wildlife.stream:
		_wildlife.play()
	_next_bird = _rng.randf_range(5.0,13.5)

func tick(delta: float, active: bool, indoor: bool, bodypos: Vector3, grounded: bool = true, running: bool = false) -> void:
	if _raghed == null:
		return
	var dt := clampf(delta, 0.0, 0.15)
	var dist := Vector2(bodypos.x-_previous.x,bodypos.z-_previous.z).length()
	var reset := not _active or _inside != indoor or dist > 1.3
	if _active and (reset or not active):
		stop_voice()
		_wildlife.stop()
		_meter.stop()
		for p in _feet:
			p.stop()
		_next_bird = _rng.randf_range(1.9, 4.5)
	if reset or not active:
		_air = 0.0
		_step = 0.28
		_ground = grounded
	_active = active
	_inside = indoor
	_previous = bodypos
	if not enabled:
		return
	if not active and dt <= 0.0:
		# Leaving the exploration view can send just one zero-duration stop tick.
		_fade = 0.0
		for bed in _beds:
			bed.stop()
		return
	_voice_lock = maxf(0.0, _voice_lock - dt)
	_next_chat = maxf(0.0, _next_chat - dt)
	_duck = move_toward(_duck, 1.0 if _voice_lock > 0 else 0.0, dt*(8.0 if _voice_lock > 0 else 2.1))
	_fade = move_toward(_fade, 1.0 if active else 0.0, dt * 2.4)
	var crowd := -20.0 if indoor else -22.5
	var gains := [-39.0 if indoor else -13.8, -19.0 if indoor else -80.0, crowd]
	for i in _beds.size():
		var p := _beds[i]
		if not p.stream:
			continue
		if not active and _fade <= 0.0:
			if p.playing:
				p.stop()
			continue
		if not p.playing:
			p.volume_db = -80.0
			p.play(_rng.randf_range(0.0,p.stream.get_length()*.85))
		var db := float(gains[i]) - _duck * (10.0 if i == 2 else 5.7)
		var amp := lerpf(db_to_linear(p.volume_db), db_to_linear(db)*_fade, 1.0-exp(-dt*4.4))
		p.volume_db = linear_to_db(maxf(.0001,amp))
	if not active:
		return
	if not indoor:
		_next_bird -= dt
		if _next_bird < 0.0 and _voice_lock <= 0.0:
			_bird(bodypos)
	if not grounded:
		_air += dt
		_step = .12
	elif not _ground and _air > 0.105:
		_move_sound(true,false)
		_air = 0.0
		_step = 0.0
	elif not reset and dist > 0.001:
		var speed := dist / maxf(dt, .00001)
		var fast := running or speed > 3.25
		var stride := clampf(.51 + speed * .17, .65, 1.55)
		_step += minf(dist / stride, dt * (3.8 if fast else 2.65))
		if _step >= 1.0:
			_move_sound(false,fast)
			_step = fmod(_step,1.0)
	if grounded:
		_air = 0.0
	_ground = grounded




