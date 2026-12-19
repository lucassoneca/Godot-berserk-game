extends SceneTree

## Bakes procedural, seamless 256x256 dark-fantasy HD-2D biome tiles used by Midland stages.
## Harmonized with the painterly hand-inked Godo's Valley tiles (muted values, no 1px bloom confetti).
## Run:  godot --headless --path <project> -s res://tools/bake_tiles.gd

const SIZE := 256
const OUT_DIR := "res://assets/tiles/"
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

func _initialize() -> void:
	_save(_bake_piso_masmorra(), "tile_piso_masmorra.png")
	_save(_bake_tabuas_madeira(), "tile_tabuas_madeira.png")
	_save(_bake_rocha_caverna(), "tile_rocha_caverna.png")
	_save(_bake_neve(), "tile_neve.png")
	_save(_bake_areia_negra(), "tile_areia_negra.png")
	_save(_bake_cinzas_batalha(), "tile_cinzas_batalha.png")
	_save(_bake_musgo_bosque(), "tile_musgo_bosque.png")
	_save(_bake_lava_viva(), "tile_lava_viva.png")
	_save(_bake_tijolo_torre(), "tile_tijolo_torre.png")
	_save(_bake_marmore_templo(), "tile_marmore_templo.png")
	_save(_bake_tapete_real(), "tile_tapete_real.png")
	_save(_bake_areia_costa(), "tile_areia_costa.png")
	_save(_bake_sangue_seco(), "tile_sangue_seco.png")
	_save(_bake_carne_apostolo(), "tile_carne_apostolo.png")
	_save(_bake_gelo(), "tile_gelo.png")
	_save(_bake_lodo_pantano(), "tile_lodo_pantano.png")
	print("Baked 16 painterly 256x256 biome tiles into ", OUT_DIR)
	quit()

func _save(img: Image, fname: String) -> void:
	img.save_png(ProjectSettings.globalize_path(OUT_DIR + fname))

# ---------- tileable noise helpers ----------
func _hash(ix: int, iy: int, sd: int) -> float:
	var h: int = (ix * 374761393 + iy * 668265263 + sd * 982451653) & 0x7FFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF
	h = h ^ (h >> 16)
	return float(h & 0xFFFF) / 65535.0

func _vnoise(x: float, y: float, period: int, sd: int) -> float:
	var x0 := int(floor(x))
	var y0 := int(floor(y))
	var fx := x - float(x0)
	var fy := y - float(y0)
	var u := fx * fx * (3.0 - 2.0 * fx)
	var v := fy * fy * (3.0 - 2.0 * fy)
	var a := _hash(posmod(x0, period), posmod(y0, period), sd)
	var b := _hash(posmod(x0 + 1, period), posmod(y0, period), sd)
	var c := _hash(posmod(x0, period), posmod(y0 + 1, period), sd)
	var d := _hash(posmod(x0 + 1, period), posmod(y0 + 1, period), sd)
	return lerpf(lerpf(a, b, u), lerpf(c, d, u), v)

func _fbm(px: float, py: float, base_period: int, octaves: int, sd: int) -> float:
	var sum := 0.0
	var amp := 1.0
	var norm := 0.0
	var period := base_period
	for o in range(octaves):
		var f := float(period) / float(SIZE)
		sum += _vnoise(px * f, py * f, period, sd + o * 31) * amp
		norm += amp
		amp *= 0.5
		period *= 2
	return sum / norm

func _ridged(px: float, py: float, base_period: int, octaves: int, sd: int) -> float:
	var sum := 0.0
	var amp := 1.0
	var norm := 0.0
	var period := base_period
	for o in range(octaves):
		var f := float(period) / float(SIZE)
		var v := 1.0 - absf(_vnoise(px * f, py * f, period, sd + o * 47) * 2.0 - 1.0)
		sum += v * v * amp
		norm += amp
		amp *= 0.5
		period *= 2
	return sum / norm

## Returns Vector3(F1, F2, cell_id) in cell units (fully tileable).
func _voronoi(px: float, py: float, cells: int, sd: int) -> Vector3:
	var cs := float(SIZE) / float(cells)
	var gx := int(floor(px / cs))
	var gy := int(floor(py / cs))
	var b1 := 1e9
	var b2 := 1e9
	var cid := 0.0
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			var cx := gx + ox
			var cy := gy + oy
			var wx := posmod(cx, cells)
			var wy := posmod(cy, cells)
			var jx := 0.16 + _hash(wx, wy, sd) * 0.68
			var jy := 0.16 + _hash(wx, wy, sd + 99) * 0.68
			var d := Vector2(px, py).distance_to(Vector2((float(cx) + jx) * cs, (float(cy) + jy) * cs))
			if d < b1:
				b2 = b1
				b1 = d
				cid = _hash(wx, wy, sd + 7)
			elif d < b2:
				b2 = d
	return Vector3(b1 / cs, b2 / cs, cid)

func _pal(pal: Array, t: float, x: int, y: int) -> Color:
	var d := (float(BAYER[(y % 4) * 4 + (x % 4)]) / 16.0 - 0.5) / float(pal.size()) * 0.85
	var idx := clampi(int((t + d) * float(pal.size())), 0, pal.size() - 1)
	return pal[idx]

func _blend_pal(pal: Array, t: float, x: int, y: int) -> Color:
	var ct := clampf(t, 0.0, 0.999)
	var d := (float(BAYER[((y >> 1) % 4) * 4 + ((x >> 1) % 4)]) / 16.0 - 0.5) / float(pal.size()) * 0.75
	var idx := clampi(int((ct + d) * float(pal.size())), 0, pal.size() - 1)
	return pal[idx]

func _new_img() -> Image:
	return Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)

# ---------- tiles ----------

func _bake_piso_masmorra() -> Image:
	var img := _new_img()
	var pal := [
		Color("1a1b22"), Color("252731"), Color("313440"), Color("3e4250"),
		Color("4d5261"), Color("5c6273"), Color("6d7485")
	]
	var row_h := 48
	for y in range(SIZE):
		for x in range(SIZE):
			var wx := float(x) + (_fbm(x, y, 8, 2, 11) - 0.5) * 4.0
			var wy := float(y) + (_fbm(x, y, 8, 2, 23) - 0.5) * 3.0
			var row := posmod(int(floor(wy / float(row_h))), 6)
			var off := (row % 2) * 32 + int(_hash(row, 3, 11) * 14.0)
			var stone_w := 64
			var sx := posmod(int(floor(wx)) + off, stone_w)
			var sy := posmod(int(floor(wy)), row_h)
			var stone := posmod((int(floor(wx)) + off) / stone_w, 4)
			var tone := (_hash(stone, row, 5) - 0.5) * 0.24
			var grain := (_fbm(x, y, 12, 4, 21) - 0.5) * 0.34
			var t := 0.48 + tone + grain
			if sx <= 3 or sy <= 3:
				t += 0.09
			if sx >= stone_w - 4 or sy >= row_h - 4:
				t -= 0.12
			if sx <= 1 or sy <= 1:
				t = 0.06
			var vor := _voronoi(x, y, 6, 77)
			if vor.y - vor.x < 0.025 and _hash(stone, row, 9) > 0.48:
				t -= 0.16
			img.set_pixel(x, y, _blend_pal(pal, t, x, y))
	return img

func _bake_tabuas_madeira() -> Image:
	var img := _new_img()
	var pal := [
		Color("1e130c"), Color("2b1c11"), Color("3a2517"), Color("4b321e"),
		Color("5d3e26"), Color("6f4d30"), Color("825e3c")
	]
	var plank_h := 32
	for y in range(SIZE):
		for x in range(SIZE):
			var plank := y / plank_h
			var off := int(_hash(plank, 1, 3) * 128.0)
			var py := y % plank_h
			var seam_x := posmod(x + off, 128)
			var tone := (_hash(plank, posmod((x + off) / 128, 2), 13) - 0.5) * 0.20
			var warp := _fbm(x, y, 4, 3, 41)
			var grain := 0.5 + 0.5 * sin(TAU * (float(y) * 10.0 / float(SIZE)) + warp * 8.0)
			var t := 0.32 + grain * 0.28 + tone + (_fbm(x, y, 16, 3, 61) - 0.5) * 0.16
			if py <= 1:
				t = 0.04
			elif py <= 3:
				t -= 0.12
			elif py >= plank_h - 2:
				t += 0.07
			if seam_x <= 1:
				t = 0.05
			if (seam_x >= 6 and seam_x <= 8 or seam_x >= 119 and seam_x <= 121) and (py >= 7 and py <= 9 or py >= 22 and py <= 24):
				t = 0.06
			img.set_pixel(x, y, _blend_pal(pal, t, x, y))
	return img

func _bake_rocha_caverna() -> Image:
	# Natural layered cavern slate & rough stone floor (not thick black Voronoi scales)
	var img := _new_img()
	var pal := [
		Color("1a1818"), Color("252221"), Color("312d2a"), Color("3e3934"),
		Color("4c463f"), Color("5b544b"), Color("6c6358")
	]
	for y in range(SIZE):
		for x in range(SIZE):
			var wx := float(x) + (_fbm(x, y, 6, 3, 19) - 0.5) * 18.0
			var wy := float(y) + (_fbm(x, y, 6, 3, 43) - 0.5) * 18.0
			var strata := _fbm(wx, wy, 4, 4, 9)
			var fine := _fbm(x, y, 16, 3, 51)
			var vor := _voronoi(wx, wy, 5, 5)
			var edge := vor.y - vor.x
			var t := 0.28 + strata * 0.36 + (fine - 0.5) * 0.22 + (vor.z - 0.5) * 0.14
			# Soft natural fractures instead of harsh thick borders
			if edge < 0.032:
				t -= 0.24 * (1.0 - edge / 0.032)
			elif edge < 0.075:
				t += 0.05
			img.set_pixel(x, y, _blend_pal(pal, t, x, y))
	return img

func _bake_neve() -> Image:
	# Wind-swept alpine snowdrifts with subtle cool shadow troughs (NO repeating polka-dot rocks!)
	var img := _new_img()
	var pal := [
		Color("7c8b9c"), Color("92a1b2"), Color("a9b7c6"), Color("becad6"),
		Color("d0dae3"), Color("e0e8ef"), Color("eef3f7")
	]
	for y in range(SIZE):
		for x in range(SIZE):
			var warp := _fbm(x, y, 4, 3, 15)
			var drift := 0.5 + 0.5 * sin(TAU * (float(x) * 1.0 + float(y) * 3.0) / float(SIZE) + warp * 5.2)
			var mound := _fbm(x, y, 4, 4, 33)
			var grain := (_fbm(x, y, 24, 2, 71) - 0.5) * 0.14
			var t := 0.28 + drift * 0.32 + mound * 0.34 + grain
			img.set_pixel(x, y, _blend_pal(pal, t, x, y))
	return img

func _bake_areia_negra() -> Image:
	# Genuine volcanic obsidian-ash coastal sand with gentle wind-swept curves
	var img := _new_img()
	var pal := [
		Color("171518"), Color("201d21"), Color("29262a"), Color("343034"),
		Color("3f3a3e"), Color("4b4549"), Color("585255")
	]
	for y in range(SIZE):
		for x in range(SIZE):
			var warp := _fbm(x, y, 4, 4, 7)
			var ripple := 0.5 + 0.5 * sin(TAU * (float(x) * 1.0 + float(y) * 2.0) / float(SIZE) + warp * 6.5)
			var patch := _fbm(x, y, 4, 3, 91)
			var grain := (_fbm(x, y, 20, 3, 19) - 0.5) * 0.22
			var t := 0.24 + ripple * 0.22 + patch * 0.36 + grain
			img.set_pixel(x, y, _blend_pal(pal, t, x, y))
	return img

func _bake_cinzas_batalha() -> Image:
	# Grim war-torn ash, scorched mud, charcoal ruts & muted pebbles (ZERO bright orange bloom confetti!)
	var img := _new_img()
	var pal := [
		Color("1b1715"), Color("26211d"), Color("332c26"), Color("403730"),
		Color("4e433a"), Color("5c5045"), Color("6c5f52")
	]
	var ash := [Color("3a3836"), Color("4a4744"), Color("5b5752"), Color("6d6862")]
	for y in range(SIZE):
		for x in range(SIZE):
			var base := _fbm(x, y, 4, 4, 27)
			var detail := _fbm(x, y, 16, 3, 55)
			var scorch := _fbm(x, y, 4, 3, 88)
			var t := 0.20 + base * 0.48 + (detail - 0.5) * 0.26
			if scorch < 0.36:
				t -= 0.18 * (1.0 - scorch / 0.36)
			var c := _blend_pal(pal, t, x, y)
			# Soft ash drifts
			if scorch > 0.64:
				var at := clampf((scorch - 0.64) * 2.6 + (detail - 0.5) * 0.3, 0.0, 0.999)
				c = c.lerp(_blend_pal(ash, at, x, y), clampf((scorch - 0.64) * 3.0, 0.0, 0.72))
			# Occasional tiny dark-warm soot coal cluster (well below bloom threshold!)
			var vor := _voronoi(x, y, 8, 63)
			if vor.z > 0.84 and vor.x < 0.08:
				c = Color("4f2414")
			img.set_pixel(x, y, c)
	return img

func _bake_musgo_bosque() -> Image:
	# Rich ancient forest moss, damp loam & fallen leaf litter (no Voronoi fishnet, no neon dots)
	var img := _new_img()
	var moss := [
		Color("141e16"), Color("1b2a1e"), Color("243726"), Color("2e442f"),
		Color("395238"), Color("456142"), Color("53704e")
	]
	var loam := [Color("1c1813"), Color("27211a"), Color("342c22"), Color("43382b")]
	for y in range(SIZE):
		for x in range(SIZE):
			var clump := _fbm(x, y, 6, 4, 63)
			var tuft := _fbm(x, y, 20, 3, 17)
			var dirt := _fbm(x, y, 4, 3, 12)
			var t := 0.18 + clump * 0.52 + (tuft - 0.5) * 0.28
			var c := _blend_pal(moss, t, x, y)
			if dirt < 0.38:
				var dt := clampf(0.35 + (tuft - 0.5) * 0.45, 0.0, 0.999)
				c = c.lerp(_blend_pal(loam, dt, x, y), clampf((0.38 - dirt) * 3.4, 0.0, 0.85))
			img.set_pixel(x, y, c)
	return img

func _bake_lava_viva() -> Image:
	var img := _new_img()
	var crust := [Color("120a09"), Color("1d110e"), Color("2a1814"), Color("38211b"), Color("462a22")]
	var glow := [Color("661909"), Color("9e2e0d"), Color("cc4d12"), Color("e87b22"), Color("f5b23c")]
	for y in range(SIZE):
		for x in range(SIZE):
			var wx := float(x) + (_fbm(x, y, 6, 2, 14) - 0.5) * 14.0
			var wy := float(y) + (_fbm(x, y, 6, 2, 29) - 0.5) * 14.0
			var vor := _voronoi(wx, wy, 5, 101)
			var edge := vor.y - vor.x
			var c: Color
			if edge < 0.09:
				var gt := 1.0 - edge / 0.09 + (_fbm(x, y, 16, 2, 4) - 0.5) * 0.25
				c = _blend_pal(glow, gt, x, y)
			else:
				var t := 0.30 + vor.z * 0.28 + (_fbm(x, y, 8, 3, 66) - 0.5) * 0.36
				c = _blend_pal(crust, t, x, y)
			img.set_pixel(x, y, c)
	return img

func _bake_tijolo_torre() -> Image:
	var img := _new_img()
	var pal := [
		Color("17161e"), Color("22202b"), Color("2e2b38"), Color("3b3746"),
		Color("494456"), Color("585266"), Color("696277")
	]
	var row_h := 24
	for y in range(SIZE):
		for x in range(SIZE):
			var row := y / row_h
			var sx := posmod(x + (row % 2) * 24, 48)
			var sy := y % row_h
			var brick := posmod((x + (row % 2) * 24) / 48, 6)
			var t := 0.44 + (_hash(brick, row, 45) - 0.5) * 0.28 + (_fbm(x, y, 10, 3, 91) - 0.5) * 0.30
			if sy <= 2 or sx <= 2:
				t += 0.10
			if sy >= row_h - 3 or sx >= 45:
				t -= 0.12
			if sx <= 1 or sy <= 1:
				t = 0.06
			img.set_pixel(x, y, _blend_pal(pal, t, x, y))
	return img

func _bake_marmore_templo() -> Image:
	# Weathered antique limestone/marble flagstones with organic creeping moss (no bathroom grid!)
	var img := _new_img()
	var pal := [
		Color("3d3f39"), Color("4e5149"), Color("60635a"), Color("73766c"),
		Color("86887d"), Color("999b8f"), Color("acab9f")
	]
	var moss := [Color("23301e"), Color("2f4027"), Color("3c5031"), Color("4a603c")]
	var row_h := 64
	for y in range(SIZE):
		for x in range(SIZE):
			var wx := float(x) + (_fbm(x, y, 8, 2, 18) - 0.5) * 3.0
			var wy := float(y) + (_fbm(x, y, 8, 2, 31) - 0.5) * 3.0
			var row := posmod(int(floor(wy / float(row_h))), 4)
			var off := (row % 2) * 32
			var sx := posmod(int(floor(wx)) + off, 64)
			var sy := posmod(int(floor(wy)), row_h)
			var slab := posmod((int(floor(wx)) + off) / 64, 4)
			var t := 0.50 + (_hash(slab, row, 8) - 0.5) * 0.22 + (_fbm(x, y, 6, 4, 37) - 0.5) * 0.34
			var vein := absf(_fbm(x, y, 4, 3, 72) - 0.5)
			if vein < 0.016:
				t -= 0.16
			if sx <= 2 or sy <= 2:
				t += 0.06
			if sx >= 61 or sy >= row_h - 3:
				t -= 0.10
			if sx <= 1 or sy <= 1:
				t = 0.08
			var c := _blend_pal(pal, t, x, y)
			# Organic creeping moss concentrated mostly in irregular patches along joints
			var edge := mini(mini(sx, 63 - sx), mini(sy, row_h - 1 - sy))
			var moss_mask := _fbm(x, y, 4, 3, 14) * 0.65 + _fbm(x, y, 12, 2, 59) * 0.35 - float(edge) * 0.014
			if moss_mask > 0.52:
				var mt := clampf((moss_mask - 0.52) * 3.8 + 0.15, 0.0, 0.999)
				c = c.lerp(_blend_pal(moss, mt, x, y), clampf((moss_mask - 0.52) * 5.0, 0.0, 0.88))
			img.set_pixel(x, y, c)
	return img

func _bake_tapete_real() -> Image:
	var img := _new_img()
	var pal := [Color("26080c"), Color("380c12"), Color("4c1119"), Color("601620"), Color("731d28")]
	var gold := [Color("64491d"), Color("87672c"), Color("aa853d")]
	for y in range(SIZE):
		for x in range(SIZE):
			var weave := 0.04 if (x / 2 + y / 2) % 2 == 0 else -0.04
			var t := 0.48 + (_fbm(x, y, 12, 3, 58) - 0.5) * 0.55 + weave
			var c := _blend_pal(pal, t, x, y)
			var dx := absi(posmod(x, 64) - 32)
			var dy := absi(posmod(y, 64) - 32)
			var d := dx + dy
			if (d >= 23 and d <= 26) or d <= 5:
				c = _blend_pal(gold, 0.3 + _fbm(x, y, 16, 2, 6) * 0.6, x, y)
			if _fbm(x, y, 4, 3, 99) < 0.32:
				c = c.darkened(0.32)
			img.set_pixel(x, y, c)
	return img

func _bake_areia_costa() -> Image:
	# Coastal damp sand with gentle organic ripples & subtle pebble variations (no washboard stripes!)
	var img := _new_img()
	var pal := [
		Color("524838"), Color("625744"), Color("736650"), Color("84755d"),
		Color("95866b"), Color("a69679")
	]
	for y in range(SIZE):
		for x in range(SIZE):
			var warp := _fbm(x, y, 4, 4, 17)
			var ripple := 0.5 + 0.5 * sin(TAU * (float(x) * 1.0 + float(y) * 2.0) / float(SIZE) + warp * 7.0)
			var damp := _fbm(x, y, 4, 3, 44)
			var grain := (_fbm(x, y, 20, 3, 29) - 0.5) * 0.24
			var t := 0.24 + ripple * 0.18 + damp * 0.38 + grain
			img.set_pixel(x, y, _blend_pal(pal, t, x, y))
	return img

func _bake_sangue_seco() -> Image:
	# Grim battle-soaked earth with subtle dried rust-blood stains (so the real Blood Lake pops!)
	var img := _new_img()
	var soil := [
		Color("1f1816"), Color("2b211e"), Color("382b27"), Color("463731"),
		Color("55433b"), Color("645047")
	]
	var stain := [Color("2d1012"), Color("3e1518"), Color("501a1e"), Color("622024")]
	for y in range(SIZE):
		for x in range(SIZE):
			var base := _fbm(x, y, 6, 4, 83)
			var detail := _fbm(x, y, 18, 3, 28)
			var t := 0.22 + base * 0.52 + (detail - 0.5) * 0.24
			var c := _blend_pal(soil, t, x, y)
			var b := _fbm(x, y, 4, 4, 66)
			if b > 0.58:
				var bt := clampf((b - 0.58) * 3.0 + (detail - 0.5) * 0.2, 0.0, 0.999)
				c = c.lerp(_blend_pal(stain, bt, x, y), clampf((b - 0.58) * 3.2, 0.0, 0.72))
			img.set_pixel(x, y, c)
	return img

func _bake_carne_apostolo() -> Image:
	# Dark obsidian-volcanic crust fused with grim corrupted organic strata (readable under combat!)
	var img := _new_img()
	var pal := [
		Color("190e10"), Color("261418"), Color("351b20"), Color("452328"),
		Color("562c32"), Color("67373c")
	]
	var vein_col := [Color("4f181c"), Color("682026"), Color("80282e")]
	for y in range(SIZE):
		for x in range(SIZE):
			var wx := float(x) + (_fbm(x, y, 6, 3, 44) - 0.5) * 16.0
			var wy := float(y) + (_fbm(x, y, 6, 3, 81) - 0.5) * 16.0
			var strata := _fbm(wx, wy, 4, 4, 64)
			var ridge := _ridged(wx, wy, 5, 3, 12)
			var t := 0.22 + strata * 0.48 + (ridge - 0.5) * 0.24
			var c := _blend_pal(pal, t, x, y)
			if ridge > 0.80:
				var vt := clampf((ridge - 0.80) * 4.5, 0.0, 0.999)
				c = c.lerp(_blend_pal(vein_col, vt, x, y), clampf((ridge - 0.80) * 4.0, 0.0, 0.75))
			img.set_pixel(x, y, c)
	return img

func _bake_gelo() -> Image:
	var img := _new_img()
	var pal := [
		Color("3c5a70"), Color("4d6f87"), Color("61859d"), Color("779bb2"),
		Color("8fb2c7"), Color("a9c8da")
	]
	for y in range(SIZE):
		for x in range(SIZE):
			var t := 0.35 + _fbm(x, y, 4, 4, 52) * 0.45 + (_fbm(x, y, 16, 2, 11) - 0.5) * 0.18
			var vor := _voronoi(x, y, 4, 23)
			if vor.y - vor.x < 0.018:
				t = 0.94
			elif vor.y - vor.x < 0.045:
				t -= 0.14
			img.set_pixel(x, y, _blend_pal(pal, t, x, y))
	return img

func _bake_lodo_pantano() -> Image:
	# Dark murky peat-mud & stagnant bog moss (ZERO neon-green glitter!)
	var img := _new_img()
	var mud := [
		Color("151912"), Color("1e2419"), Color("283020"), Color("333d28"),
		Color("3f4a31"), Color("4c583b")
	]
	var bog := [Color("14201c"), Color("1c2d27"), Color("263b33"), Color("314a40")]
	for y in range(SIZE):
		for x in range(SIZE):
			var base := _fbm(x, y, 4, 4, 18)
			var detail := _fbm(x, y, 16, 3, 31)
			var t := 0.20 + base * 0.52 + (detail - 0.5) * 0.24
			var c := _blend_pal(mud, t, x, y)
			var wet := _fbm(x, y, 4, 3, 73)
			if wet < 0.40:
				var wt := clampf(0.32 + (detail - 0.5) * 0.4, 0.0, 0.999)
				c = c.lerp(_blend_pal(bog, wt, x, y), clampf((0.40 - wet) * 3.0, 0.0, 0.80))
			img.set_pixel(x, y, c)
	return img
