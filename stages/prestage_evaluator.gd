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

func _eval_stage_1() -> void:
	var bahaya := _read_clamped("bahaya_area", 0.5)
	var kesiapan := _read_clamped("kesiapan_mc", 0.6)

	var bahaya_tinggi := _tri(bahaya, 0.5, 0.85, 1.0)
	var bahaya_rendah := _tri(bahaya, 0.0, 0.15, 0.5)
	var kesiapan_lemah := _tri(kesiapan, 0.0, 0.15, 0.5)
	var kesiapan_tinggi := _tri(kesiapan, 0.5, 0.85, 1.0)

	var w_slip_burn := minf(bahaya_tinggi, kesiapan_lemah)
	var w_agility := minf(bahaya_rendah, kesiapan_tinggi)
	var w_normal := clampf(1.0 - maxf(w_slip_burn, w_agility), 0.15, 1.0)

	var speed_mult := _weighted_avg([
		[w_slip_burn, 0.80],
		[w_agility, 1.25],
		[w_normal, 1.00]
	])
	var first_strike := w_slip_burn >= w_agility and w_slip_burn > 0.25

	var mods := {
		"bahaya_area": bahaya,
		"kesiapan_mc": kesiapan,
		"mc_speed_mult": speed_mult,
		"mitro_first_strike": first_strike
	}
	_last_modifiers[1] = mods
	_record_history(1, mods)

	var narasi := ""
	if first_strike:
		narasi = "[Stage 1 | Bahaya %.2f, Kesiapan %.2f, Speed %.2fx] Pijakan licin dan panas! Mitro mendapat inisiatif serangan pertama." % [bahaya, kesiapan, speed_mult]
	elif w_agility > w_slip_burn and w_agility > 0.25:
		narasi = "[Stage 1 | Bahaya %.2f, Kesiapan %.2f, Speed %.2fx] Kelincahan meningkat! Kamu lebih mudah menghindari sapuan minyak Mitro." % [bahaya, kesiapan, speed_mult]
	else:
		narasi = "[Stage 1 | Bahaya %.2f, Kesiapan %.2f, Speed %.2fx] Kondisi seimbang. Pertarungan dimulai tanpa efek ekstrem." % [bahaya, kesiapan, speed_mult]

	_write_var("efek_boss", narasi)

func _eval_stage_2() -> void:
	# Keputusan Stage 1 ikut memengaruhi adaptasi awal Mitro dan kestabilan gerak MC
	var bahaya_s1 := _read_clamped("bahaya_area", 0.5)
	var kesiapan_s1 := _read_clamped("kesiapan_mc", 0.6)
	var adaptasi := clampf(
		_read_clamped("adaptasi_mitro", 0.2) + (bahaya_s1 - 0.5) * 0.20 - (kesiapan_s1 - 0.5) * 0.15,
		0.0,
		1.0
	)
	var emas := clampf(
		_read_clamped("emas", 0.2) + (kesiapan_s1 - 0.5) * 0.10,
		0.0,
		1.0
	)
	_write_var("adaptasi_mitro", adaptasi)
	_write_var("emas", emas)

	var adaptasi_tinggi := _tri(adaptasi, 0.5, 0.85, 1.0)
	var adaptasi_rendah := _tri(adaptasi, 0.0, 0.15, 0.5)
	var emas_sedikit := _tri(emas, 0.0, 0.15, 0.5)
	var emas_banyak := _tri(emas, 0.5, 0.85, 1.0)

	var w_counter := minf(adaptasi_tinggi, emas_sedikit)
	var w_empowered := minf(adaptasi_rendah, emas_banyak)
	var w_normal := clampf(1.0 - maxf(w_counter, w_empowered), 0.15, 1.0)

	var dmg_mult := _weighted_avg([
		[w_counter, 0.85],
		[w_empowered, 1.30],
		[w_normal, 1.00]
	])
	var boss_adapt_mult := _weighted_avg([
		[w_counter, 1.30],
		[w_empowered, 0.80],
		[w_normal, 1.00]
	])

	var mods := {
		"emas": emas,
		"adaptasi_mitro": adaptasi,
		"mc_damage_mult": dmg_mult,
		"boss_adaptation_mult": boss_adapt_mult,
		"carried_from_stage_1": {
			"bahaya_area": bahaya_s1,
			"kesiapan_mc": kesiapan_s1
		}
	}
	_last_modifiers[2] = mods
	_record_history(2, mods)

	var narasi := ""
	if w_counter >= w_empowered and w_counter > 0.25:
		narasi = "[Stage 2 | Emas %.2f, Adaptasi %.2f, Dmg %.2fx] Jejak Stage 1 membuat Mitro membaca polamu lebih cepat! Serangan berulang mudah ditepis." % [emas, adaptasi, dmg_mult]
	elif w_empowered > w_counter and w_empowered > 0.25:
		narasi = "[Stage 2 | Emas %.2f, Adaptasi %.2f, Dmg %.2fx] Kesiapan awal dan emas memperkuat seranganmu! Pertahanan awal Mitro goyah." % [emas, adaptasi, dmg_mult]
	else:
		narasi = "[Stage 2 | Emas %.2f, Adaptasi %.2f, Dmg %.2fx] Adaptasi Mitro berlangsung bertahap seiring jejak pertarungan sebelumnya." % [emas, adaptasi, dmg_mult]

	_write_var("efek_boss", narasi)

func _eval_stage_3() -> void:
	# Akumulasi dari Stage 1 & Stage 2 memengaruhi tekanan sekutu Mitra dan keselamatan Badag
	var emas_s2 := _read_clamped("emas", 0.2)
	var adaptasi_s2 := _read_clamped("adaptasi_mitro", 0.2)
	var kesiapan_s1 := _read_clamped("kesiapan_mc", 0.6)

	var ancaman := clampf(
		_read_clamped("ancaman_badag", 0.5) + (adaptasi_s2 - 0.3) * 0.25 - (emas_s2 - 0.3) * 0.15,
		0.0,
		1.0
	)
	var tekanan := clampf(
		_read_clamped("tekanan_mitra", 0.5) + (adaptasi_s2 - 0.3) * 0.20 - (kesiapan_s1 - 0.5) * 0.15,
		0.0,
		1.0
	)
	_write_var("ancaman_badag", ancaman)
	_write_var("tekanan_mitra", tekanan)

	var ancaman_kritis := _tri(ancaman, 0.55, 0.85, 1.0)
	var tekanan_tinggi := _tri(tekanan, 0.55, 0.85, 1.0)
	var ancaman_rendah := _tri(ancaman, 0.0, 0.15, 0.45)
	var tekanan_rendah := _tri(tekanan, 0.0, 0.15, 0.45)

	var w_kritis := minf(ancaman_kritis, tekanan_tinggi)
	var w_ideal := minf(ancaman_rendah, tekanan_rendah)
	var w_normal := clampf(1.0 - maxf(w_kritis, w_ideal), 0.15, 1.0)

	var badag_safety := _weighted_avg([
		[w_kritis, 0.65],
		[w_ideal, 1.30],
		[w_normal, 1.00]
	])

	var mods := {
		"ancaman_badag": ancaman,
		"tekanan_mitra": tekanan,
		"badag_safety_mult": badag_safety,
		"carried_from_prev_stages": {
			"kesiapan_mc": kesiapan_s1,
			"emas": emas_s2,
			"adaptasi_mitro": adaptasi_s2
		}
	}
	_last_modifiers[3] = mods
	_record_history(3, mods)

	var narasi := ""
	if w_kritis >= w_ideal and w_kritis > 0.25:
		narasi = "[Stage 3 | Ancaman %.2f, Tekanan %.2f, Safety %.2fx] Akumulasi adaptasi Mitro membuat Badag tertekan sejak awal dan Mitra ramai mengganggu!" % [ancaman, tekanan, badag_safety]
	elif w_ideal > w_kritis and w_ideal > 0.25:
		narasi = "[Stage 3 | Ancaman %.2f, Tekanan %.2f, Safety %.2fx] Persiapan dari stage sebelumnya memberi posisi ideal! Badag relatif aman di fase awal." % [ancaman, tekanan, badag_safety]
	else:
		narasi = "[Stage 3 | Ancaman %.2f, Tekanan %.2f, Safety %.2fx] Pertarungan puncak penuh tekanan akibat akumulasi langkah di stage sebelumnya." % [ancaman, tekanan, badag_safety]

	_write_var("efek_boss", narasi)
