extends Node

signal boss_stage_configured(stage_id: int, modifiers: Dictionary)

func _ready() -> void:
	Dialogic.signal_event.connect(_on_dialogic_signal)

func _on_dialogic_signal(argument: String) -> void:
	match argument:
		"eval_fuzzy_stage_1":
			_eval_stage_1()
		"eval_fuzzy_stage_2":
			_eval_stage_2()
		"eval_fuzzy_stage_3":
			_eval_stage_3()
		"start_boss_stage_1":
			emit_signal("boss_stage_configured", 1, _get_stage_1_modifiers())
		"start_boss_stage_2":
			emit_signal("boss_stage_configured", 2, _get_stage_2_modifiers())
		"start_boss_stage_3":
			emit_signal("boss_stage_configured", 3, _get_stage_3_modifiers())

# Fungsi keanggotaan segitiga sederhana (0.0 .. 1.0)
func _tri(x: float, a: float, b: float, c: float) -> float:
	if x <= a or x >= c:
		return 0.0
	if x == b:
		return 1.0
	if x < b:
		return (x - a) / max(b - a, 0.0001)
	return (c - x) / max(c - b, 0.0001)

func _clamp_var(path: String) -> float:
	var val := clampf(float(Dialogic.VAR.get_variable(path)), 0.0, 1.0)
	Dialogic.VAR.set_variable(path, val)
	return val

func _eval_stage_1() -> void:
	var bahaya := _clamp_var("MitroNyawit.bahaya_area")
	var kesiapan := _clamp_var("MitroNyawit.kesiapan_mc")

	var bahaya_tinggi := _tri(bahaya, 0.5, 0.85, 1.0)
	var bahaya_rendah := _tri(bahaya, 0.0, 0.15, 0.5)
	var kesiapan_lemah := _tri(kesiapan, 0.0, 0.15, 0.5)
	var kesiapan_tinggi := _tri(kesiapan, 0.5, 0.85, 1.0)

	# Aturan IF-THEN dominan
	var rule_slip_burn := minf(bahaya_tinggi, kesiapan_lemah)
	var rule_agility := minf(bahaya_rendah, kesiapan_tinggi)

	if rule_slip_burn >= rule_agility and rule_slip_burn > 0.25:
		Dialogic.VAR.set_variable(
			"MitroNyawit.efek_boss",
			"[Efek Fuzzy: Bahaya %.2f | Kesiapan %.2f] Pijakan licin dan panas! Mitro mendapat inisiatif serangan pertama." % [bahaya, kesiapan]
		)
	elif rule_agility > rule_slip_burn and rule_agility > 0.25:
		Dialogic.VAR.set_variable(
			"MitroNyawit.efek_boss",
			"[Efek Fuzzy: Bahaya %.2f | Kesiapan %.2f] Kelincahan meningkat! Kamu lebih mudah menghindari sapuan minyak Mitro." % [bahaya, kesiapan]
		)
	else:
		Dialogic.VAR.set_variable(
			"MitroNyawit.efek_boss",
			"[Efek Fuzzy: Bahaya %.2f | Kesiapan %.2f] Kondisi seimbang. Pertarungan dimulai tanpa efek ekstrem." % [bahaya, kesiapan]
		)

func _get_stage_1_modifiers() -> Dictionary:
	return {
		"bahaya_area": Dialogic.VAR.get_variable("MitroNyawit.bahaya_area"),
		"kesiapan_mc": Dialogic.VAR.get_variable("MitroNyawit.kesiapan_mc"),
		"mitro_first_strike": Dialogic.VAR.get_variable("MitroNyawit.bahaya_area") > 0.75 and Dialogic.VAR.get_variable("MitroNyawit.kesiapan_mc") < 0.35
	}

func _eval_stage_2() -> void:
	var emas := _clamp_var("MitroNyawit.emas")
	var adaptasi := _clamp_var("MitroNyawit.adaptasi_mitro")

	var adaptasi_tinggi := _tri(adaptasi, 0.5, 0.85, 1.0)
	var adaptasi_rendah := _tri(adaptasi, 0.0, 0.15, 0.5)
	var emas_sedikit := _tri(emas, 0.0, 0.15, 0.5)
	var emas_banyak := _tri(emas, 0.5, 0.85, 1.0)

	var rule_counter := minf(adaptasi_tinggi, emas_sedikit)
	var rule_empowered := minf(adaptasi_rendah, emas_banyak)

	if rule_counter >= rule_empowered and rule_counter > 0.25:
		Dialogic.VAR.set_variable(
			"MitroNyawit.efek_boss",
			"[Efek Fuzzy: Emas %.2f | Adaptasi %.2f] Mitro hafal polamu dan menguatkan pertahanan! Serangan berulang mudah ditepis." % [emas, adaptasi]
		)
	elif rule_empowered > rule_counter and rule_empowered > 0.25:
		Dialogic.VAR.set_variable(
			"MitroNyawit.efek_boss",
			"[Efek Fuzzy: Emas %.2f | Adaptasi %.2f] Seranganmu diperkuat dan sulit ditebak! Pertahanan awal Mitro goyah." % [emas, adaptasi]
		)
	else:
		Dialogic.VAR.set_variable(
			"MitroNyawit.efek_boss",
			"[Efek Fuzzy: Emas %.2f | Adaptasi %.2f] Adaptasi Mitro berlangsung bertahap di tengah pertarungan." % [emas, adaptasi]
		)

func _get_stage_2_modifiers() -> Dictionary:
	return {
		"emas": Dialogic.VAR.get_variable("MitroNyawit.emas"),
		"adaptasi_mitro": Dialogic.VAR.get_variable("MitroNyawit.adaptasi_mitro")
	}

func _eval_stage_3() -> void:
	var ancaman := _clamp_var("MitroNyawit.ancaman_badag")
	var tekanan := _clamp_var("MitroNyawit.tekanan_mitra")

	var ancaman_kritis := _tri(ancaman, 0.55, 0.85, 1.0)
	var tekanan_tinggi := _tri(tekanan, 0.55, 0.85, 1.0)
	var ancaman_rendah := _tri(ancaman, 0.0, 0.15, 0.45)
	var tekanan_rendah := _tri(tekanan, 0.0, 0.15, 0.45)

	var rule_kritis := minf(ancaman_kritis, tekanan_tinggi)
	var rule_ideal := minf(ancaman_rendah, tekanan_rendah)

	if rule_kritis >= rule_ideal and rule_kritis > 0.25:
		Dialogic.VAR.set_variable(
			"MitroNyawit.efek_boss",
			"[Efek Fuzzy: Ancaman Badag %.2f | Tekanan Mitra %.2f] Badag tertekan sejak awal dan sekutu Mitra ramai mengganggu!" % [ancaman, tekanan]
		)
	elif rule_ideal > rule_kritis and rule_ideal > 0.25:
		Dialogic.VAR.set_variable(
			"MitroNyawit.efek_boss",
			"[Efek Fuzzy: Ancaman Badag %.2f | Tekanan Mitra %.2f] Posisi ideal! Badag relatif aman di fase awal pertarungan." % [ancaman, tekanan]
		)
	else:
		Dialogic.VAR.set_variable(
			"MitroNyawit.efek_boss",
			"[Efek Fuzzy: Ancaman Badag %.2f | Tekanan Mitra %.2f] Pertarungan puncak penuh tekanan. Jaga ritme dan posisi Badag!" % [ancaman, tekanan]
		)

func _get_stage_3_modifiers() -> Dictionary:
	return {
		"ancaman_badag": Dialogic.VAR.get_variable("MitroNyawit.ancaman_badag"),
		"tekanan_mitra": Dialogic.VAR.get_variable("MitroNyawit.tekanan_mitra")
	}
