extends Node

signal boss_stage_configured(stage_id: int, modifiers: Dictionary)

var state: Dictionary = {
	"bahaya_area": 0.5,
	"kesiapan_mc": 0.6,
	"emas": 0.2,
	"adaptasi_mitro": 0.2,
	"ancaman_badag": 0.5,
	"tekanan_mitra": 0.5,
	"history": []
}

var boss_debuf = false
var mc_speed_buff = false

var _last_modifiers: Dictionary = {}

func _ready() -> void:
	print("setup")
	_sync_from_dialogic()
	if Dialogic and Dialogic.signal_event:
		print("Print connected")
		Dialogic.signal_event.connect(_on_dialogic_signal)

func reset_state() -> void:
	state = {
		"bahaya_area": 0.5,
		"kesiapan_mc": 0.6,
		"emas": 0.2,
		"adaptasi_mitro": 0.2,
		"ancaman_badag": 0.5,
		"tekanan_mitra": 0.5,
		"history": []
	}
	
	boss_debuf = false
	mc_speed_buff = false
	_last_modifiers.clear()
	_sync_to_dialogic()

func get_state_snapshot() -> Dictionary:
	return state.duplicate(true)

func _on_dialogic_signal(argument: String) -> void:
	print("Argument: ", argument)
	match argument:
		"eval_fuzzy_stage_1":
			_eval_stage_1()
		"eval_fuzzy_stage_2":
			_eval_stage_2()
		"eval_fuzzy_stage_3":
			_eval_stage_3()
		"start_boss_stage_1":
			Global.current_scene = "start_boss_stage_1"
		"start_boss_stage_2":
			Global.current_scene = "start_boss_stage_2"
		"start_boss_stage_3":
			Global.current_scene = "start_boss_stage_3"
		"start_bonus_stage_3":
			Global.current_scene = "start_bonus_stage_3"

# Fungsi keanggotaan segitiga (0.0 .. 1.0)
func _tri(x: float, a: float, b: float, c: float) -> float:
	if x <= a or x >= c:
		return 0.0
	if is_equal_approx(x, b):
		return 1.0
	if x < b:
		return (x - a) / max(b - a, 0.0001)
	return (c - x) / max(c - b, 0.0001)

# Rata-rata terbobot untuk defuzzifikasi kontinu
func _weighted_avg(pairs: Array) -> float:
	var num := 0.0
	var den := 0.0
	for pair in pairs:
		var weight := maxf(float(pair[0]), 0.0)
		var value := float(pair[1])
		num += weight * value
		den += weight
	if den <= 0.0001:
		return float(pairs[pairs.size() - 1][1])
	return num / den

func _read_clamped(key: String, fallback: float) -> float:
	var path := "MitroNyawit.%s" % key
	var raw: Variant = fallback
	if Dialogic and Dialogic.VAR:
		var v: Variant = Dialogic.VAR.get_variable(path)
		if v != null:
			raw = v
	elif state.has(key):
		raw = state[key]
	var clamped := clampf(float(raw), 0.0, 1.0)
	state[key] = clamped
	if Dialogic and Dialogic.VAR:
		Dialogic.VAR.set_variable(path, clamped)
	return clamped

func _write_var(key: String, value: Variant) -> void:
	if key in state:
		state[key] = value
	if Dialogic and Dialogic.VAR:
		Dialogic.VAR.set_variable("MitroNyawit.%s" % key, value)

func _sync_from_dialogic() -> void:
	for key in ["bahaya_area", "kesiapan_mc", "emas", "adaptasi_mitro", "ancaman_badag", "tekanan_mitra"]:
		_read_clamped(key, float(state[key]))

func _sync_to_dialogic() -> void:
	for key in ["bahaya_area", "kesiapan_mc", "emas", "adaptasi_mitro", "ancaman_badag", "tekanan_mitra"]:
		_write_var(key, state[key])

func _record_history(stage_id: int, mods: Dictionary) -> void:
	var arr: Array = state["history"]
	arr.append({
		"stage": stage_id,
		"snapshot": {
			"bahaya_area": state["bahaya_area"],
			"kesiapan_mc": state["kesiapan_mc"],
			"emas": state["emas"],
			"adaptasi_mitro": state["adaptasi_mitro"],
			"ancaman_badag": state["ancaman_badag"],
			"tekanan_mitra": state["tekanan_mitra"]
		},
		"modifiers": mods.duplicate(true)
	})

func emit_stage_modifiers(stage_id: int) -> void:
	var mods: Dictionary = _last_modifiers.get(stage_id, {})
	if mods.is_empty():
		match stage_id:
			1:
				_eval_stage_1()
			2:
				_eval_stage_2()
			3:
				_eval_stage_3()
		mods = _last_modifiers.get(stage_id, {})

	Global.boss_stage_configured.emit(stage_id, mods)

func _evaluate_shared_modifiers(stage_id: int) -> Dictionary:
	var bahaya := _read_clamped("bahaya_area", 0.5)
	var kesiapan := _read_clamped("kesiapan_mc", 0.6)

	var bahaya_tinggi := _tri(bahaya, 0.5, 0.85, 1.0)
	var bahaya_rendah := _tri(bahaya, 0.0, 0.15, 0.5)
	var kesiapan_lemah := _tri(kesiapan, 0.0, 0.15, 0.5)
	var kesiapan_tinggi := _tri(kesiapan, 0.5, 0.85, 1.0)

	var w_slip_burn := minf(bahaya_tinggi, kesiapan_lemah)
	var w_agility := minf(bahaya_rendah, kesiapan_tinggi)
	var w_normal := clampf(1.0 - maxf(w_slip_burn, w_agility), 0.15, 1.0)
	var speed_mult := maxf(_weighted_avg([
		[w_slip_burn, 0.30],
		[w_agility, 1.25],
		[w_normal, 1.00]
	]), 0.5)
	var first_strike := w_slip_burn >= w_agility and w_slip_burn > 0.25
	var mods := {
		"bahaya_area": bahaya,
		"kesiapan_mc": kesiapan,
		"mc_speed_mult": speed_mult,
		"mitro_first_strike": first_strike
	}
	_last_modifiers[stage_id] = mods
	_record_history(stage_id, mods)
	return mods

func _eval_stage_1() -> void:
	var mods := _evaluate_shared_modifiers(1)
	var bahaya: float = mods["bahaya_area"]
	var kesiapan: float = mods["kesiapan_mc"]
	var speed_mult: float = mods["mc_speed_mult"]
	var first_strike: bool = mods["mitro_first_strike"]
	var w_agility := minf(_tri(bahaya, 0.0, 0.15, 0.5), _tri(kesiapan, 0.5, 0.85, 1.0))
	var w_slip_burn := minf(_tri(bahaya, 0.5, 0.85, 1.0), _tri(kesiapan, 0.0, 0.15, 0.5))

	var narasi := ""
	if first_strike:
		narasi = "[Stage 1 | Bahaya %.2f, Kesiapan %.2f, Speed %.2fx] Pijakan licin dan panas! Mitro mendapat inisiatif serangan pertama." % [bahaya, kesiapan, speed_mult]
	elif w_agility > w_slip_burn and w_agility > 0.25:
		narasi = "[Stage 1 | Bahaya %.2f, Kesiapan %.2f, Speed %.2fx] Kelincahan meningkat! Kamu lebih mudah menghindari sapuan minyak Mitro." % [bahaya, kesiapan, speed_mult]
	else:
		narasi = "[Stage 1 | Bahaya %.2f, Kesiapan %.2f, Speed %.2fx] Kondisi seimbang. Pertarungan dimulai tanpa efek ekstrem." % [bahaya, kesiapan, speed_mult]

	_write_var("efek_boss", narasi)

func _eval_stage_2() -> void:
	var mods := _evaluate_shared_modifiers(2)
	_write_var("efek_boss", _build_effect_narrative(2, mods))

func _eval_stage_3() -> void:
	var mods := _evaluate_shared_modifiers(3)
	_write_var("efek_boss", _build_effect_narrative(3, mods))

func _build_effect_narrative(stage_id: int, mods: Dictionary) -> String:
	var bahaya: float = mods["bahaya_area"]
	var kesiapan: float = mods["kesiapan_mc"]
	var speed_mult: float = mods["mc_speed_mult"]
	var first_strike: bool = mods["mitro_first_strike"]
	var prefix := "[Stage %d | Bahaya %.2f, Kesiapan %.2f, Speed %.2fx] " % [stage_id, bahaya, kesiapan, speed_mult]
	if first_strike:
		return prefix + "Pilihanmu memberi Mitro kesempatan menyerang lebih dulu."
	if speed_mult > 1.05:
		return prefix + "Persiapan dan posisi yang baik membuat MC bergerak lebih cepat."
	if speed_mult < 0.95:
		return prefix + "Kondisi arena menghambat gerak MC."
	return prefix + "Kondisi pertarungan relatif seimbang."
