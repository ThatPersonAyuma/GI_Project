# Alur kode Boss 2 dan Q-learning

Mulai dari `stages/Stage2/stage_2.tscn`. Scene itu memasang arena Gua Emas, MC, Boss 2, kamera, dan HUD. Di dalam Boss 2, **FSM menentukan tahap pertarungan yang berjalan**. Q-table dipakai di **`Wander` untuk memilih serangan** dan di **`Evaluate` untuk memperbarui nilai serangan**.

```text
Stage 2
  └─ Boss 2 / FSM
	   Enter → Wander → [Dash jika diperlukan] → State serangan
				  ↑                                ↓
				  └──── Evaluate ← Recovery ←─────┘
							└─ Exit jika salah satu HP habis
```

## File inti Boss 2

| File | Bagian yang dibaca | Tugas |
|---|---|---|
| [stage_2.tscn](../../stages/Stage2/stage_2.tscn) | Node `Boss2` dan properti `target`, baris 18–20 | Memasang scene boss dan menghubungkan `target` ke MC. |
| [boss_2.tscn](boss_2.tscn) | Node `FiniteStateMachine`, sekitar baris 107 | Mendaftarkan state, memasang script setiap state, dan menunjuk `Enter` sebagai state awal. Scene ini juga memuat sprite, collision, dan penanda serangan Mitro. |
| [finite_state_machine.gd](../../addons/finite_state_machine/finite_state_machine.gd) | `transition()` baris 95 dan `_physics_process()` baris 110 | Berpindah state dan memanggil `physics_update()` pada state yang aktif. Saat berpindah, FSM menjalankan `exit()` state lama lalu `enter()` state baru. |
| [mitro_cycle_2.gd](mitro_cycle_2.gd) | `begin_round()` baris 123, `begin_attack()` baris 141, dan `evaluate_round()` baris 190 | Controller boss. Membaca perilaku pemain, memilih aksi, memasang posisi serangan, menghitung damage, dan meneruskan hasil ronde ke Q-table. |
| [cycle_2_policy.gd](cycle_2_policy.gd) | `table`, `_values()` baris 13, `choose()` baris 20, dan `learn()` baris 33 | Menyimpan dan memperbarui delapan nilai aksi per situasi. Baris baru diisi nol. Nilai ada di memori selama pertarungan. |

## Kode yang aktif pada tiap state

| State | Script dan fungsi | Yang terjadi |
|---|---|---|
| `Enter` | [enter.gd](States/enter.gd), `physics_update()` | Pada tick fisika pertama, masuk ke `Wander`. |
| `Wander` | [wander.gd](States/wander.gd), `enter()` dan `physics_update()` | `enter()` memanggil `boss.begin_round()`, lalu controller memanggil **`policy.choose()`**. `physics_update()` menjalankan gerak menyamping atau mendekat. Saat waktunya habis, masuk ke `Dash` jika syarat jarak dan cooldown terpenuhi, atau langsung masuk ke serangan terpilih. |
| `Dash` | [dash.gd](States/dash.gd), `enter()`, `physics_update()`, `exit()` | Mengunci arah ke pemain, menampilkan aba-aba, bergerak cepat, lalu masuk ke serangan yang dipilih sebelumnya. Sprite dash disembunyikan saat keluar. |
| `GoldenImpact` (Golden Impact), `CavernQuake` (Cavern Quake), `GoldBarrage` (Gold Barrage), `CrossRift` (Cross Rift) | [attack.gd](States/attack.gd), `enter()` dan `physics_update()` | Keempat node memakai script yang sama. `begin_attack()` memanggil `_prepare_primary_impacts()` untuk mengatur posisi dan waktu benturan. `advance_attack()` menangani benturan, susulan, dan Cave-In jika aksi memuatnya. |
| `Recovery` | [recovery.gd](States/recovery.gd), `enter()` dan `physics_update()` | Menghentikan gerak Mitro dan menyembunyikan penanda. Pemain punya 1,1 detik untuk menyerang sebelum `Evaluate`. Damage balasan selama jeda masuk ke hasil ronde. |
| `Evaluate` | [evaluate.gd](States/evaluate.gd), `enter()` | `boss.evaluate_round()` menghitung reward, memperbarui syarat A1, lalu memanggil **`policy.learn()`** sekali. Jika pertarungan masih berjalan, FSM kembali ke `Wander`. Jika HP salah satu habis, FSM masuk `Exit`. |
| `Exit` | [exit.gd](States/exit.gd), `enter()` | Menyembunyikan penanda serangan yang tersisa. Tampilan hasil diatur oleh script Stage 2. |

Kalau MC tumbang selama kombo, `attack.gd` mengarahkan FSM langsung ke `Evaluate`. Kalau Mitro tumbang, `take_damage()` di controller juga mengarahkan FSM ke `Evaluate`. Ronde terakhir tetap memperbarui Q-table.

## Contoh satu keputusan Q-table

1. Di akhir ronde, `evaluate_round()` membentuk situasi berikutnya lewat `_observe_state()`. Contoh kuncinya `dash/jauh/Cave-In ready`. Kunci itu menggabungkan kebiasaan gerak, jarak, dan ketersediaan Cave-In.
2. Saat `Wander` berikutnya mulai, `begin_round()` memanggil `policy.choose(state, next_action_count, first_action)`. Q-table biasanya memilih nilai tertinggi di antara aksi yang tersedia dan punya peluang 20% untuk mencoba aksi acak. Indeks 0–3 adalah empat pola dasar. Indeks 4–7 memakai pola yang sama dengan Cave-In.
3. Misalnya Q-table memilih indeks **6**, yaitu **Gold Barrage + Cave-In**. `attack_state_name()` menghitung `6 % 4 = 2`, sehingga FSM masuk ke `GoldBarrage`. Controller juga memicu Cave-In sebagai bahaya tambahan di arena.
4. Di `Evaluate`, reward naik jika Mitro memberi damage dan turun jika Mitro terkena damage. Aksi dengan Cave-In mendapat penalti reward 0,1. `learn()` memperbarui kolom **6** pada baris situasi awal, dengan mempertimbangkan pilihan terbaik di situasi berikutnya. HUD **Update** naik satu.

**Aturan Cave-In.** Bahaya ini tersedia jika dua dari empat ronde terakhir bersih dan cooldown habis. Ronde bersih berarti MC memberi minimal 9 damage tanpa terkena damage. Cave-In pertama muncul begitu syarat terpenuhi. Setelah itu Q-table boleh melewatkannya sekali ketika tersedia. Setelah Cave-In dipicu, cooldown berjalan selama dua ronde biasa.

## File pendukung pertarungan

| File | Bagian yang terlibat |
|---|---|
| [stage_2.gd](../../stages/Stage2/stage_2.gd) | `_physics_process()` baris 32 memperbarui HP, energi, dan status pertarungan pada HUD. |
| [mc.tscn](../mc/mc.tscn) dan [mc.gd](../mc/mc.gd) | Scene dan kontrol MC yang dipakai Phase 1 dan Phase 2. `_physics_process()` menangani input dan energi. `_check_melee_hit()` baris 158 memeriksa hitbox saat ayunan, dan `_on_sprite_frame_changed()` melepas panah pada frame tembakan. |
| [arrow.tscn](../mc/projectiles/arrow.tscn) dan [arrow.gd](../mc/projectiles/arrow.gd) | Scene proyektil dan pengecekan lintasan panah. Panah meneruskan hit ke `deal_attack_damage()` pada MC. Serangan yang mengurangi HP musuh mengembalikan sebagian energi. |
| [HUD.tscn](../../stages/HUD/HUD.tscn) | Scene bar HP pemain milik tim. Bar Mitro, indikator celah, dan penghitung `Update` dipasang di scene Stage 2. |
| [gua_batu_map.tscn](../../stages/Stage2/gua_batu_map.tscn) dan [gua_batu_tileset.tres](../../assets/stages/stage_2/tileset/gua_batu_tileset.tres) | Arena, batas gerak, dan layer lantai, dinding, properti gua, serta endapan emas. Tile-nya berasal dari atlas PNG. |
| [Sprite Mitro](../../assets/boss/stage2/phase2_128.png), [efek serangan emas](../../assets/stages/stage_2/effects/efek_mitro_emas.png), [pecahan emas](../../assets/stages/stage_2/effects/pecahan_emas.png), dan [efek dash](../../assets/stages/stage_2/effects/efek_dash_mitro.png) | Aset yang dirujuk langsung oleh `boss_2.tscn`. Script mengatur frame, posisi, dan kapan efek tampil. |

## Pre-boss dan fuzzy logic

[stage2.dtl](../../cutscenes/prestages/stage2.dtl) berisi pilihan cerita yang mengubah nilai emas dan adaptasi. [prestage_evaluator.gd](../../stages/prestage_evaluator.gd) menangani sinyal Dialogic, menghitung efek narasi, dan mengirim `boss_stage_configured` dengan modifier Stage 2. Scene pertarungan Stage 2 saat ini belum membaca modifier itu. Q-table belajar dari perilaku dan damage selama pertarungan.
