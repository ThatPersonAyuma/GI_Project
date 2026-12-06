class_name Steering
extends RefCounted
## Kumpulan fungsi steering behaviour (Reynolds) untuk mob dan boss.
## Semua fungsi statis: panggil langsung, misal Steering.seek(...), tanpa instance.

## Seek: velocity untuk bergerak lurus menuju target.
static func seek(pos: Vector2, target: Vector2, speed: float) -> Vector2:
	return pos.direction_to(target) * speed


## Flee: velocity untuk menjauh dari ancaman.
static func flee(pos: Vector2, threat: Vector2, speed: float) -> Vector2:
	return threat.direction_to(pos) * speed


## Wander: arah jalan acak yang berubah halus dari arah sebelumnya.
## jitter = sudut belokan maksimum (radian). Panggil berkala (misal tiap 0.5-1 detik),
## bukan tiap frame, supaya gerakan tidak bergetar.
static func wander(current_vel: Vector2, speed: float, jitter := 0.6) -> Vector2:
	var dir := current_vel.normalized() if current_vel.length() > 1.0 else Vector2.RIGHT.rotated(randf() * TAU)
	return dir.rotated(randf_range(-jitter, jitter)) * speed


## Separation: dorongan menjauh dari anggota group lain yang terlalu dekat.
## Panjang hasil 0..1 per tetangga (makin dekat makin kuat); kalikan dengan speed * bobot.
static func separation(self_node: Node2D, group: StringName, radius := 40.0) -> Vector2:
	var push := Vector2.ZERO
	for other in self_node.get_tree().get_nodes_in_group(group):
		var o := other as Node2D
		if o == null or o == self_node or not o.visible:
			continue
		var offset := self_node.global_position - o.global_position
		var d := offset.length()
		if d < radius:
			# Posisi persis sama: pilih arah acak agar tetap bisa memisah
			var away := offset / d if d > 0.001 else Vector2.RIGHT.rotated(randf() * TAU)
			push += away * (1.0 - d / radius)
	return push
