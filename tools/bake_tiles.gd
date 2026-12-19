extends SceneTree

## Bakes the procedural, seamless 128x128 pixel-art biome tiles used by the Midland stages.
## Run:  godot --headless --path <project> -s res://tools/bake_tiles.gd

const SIZE := 128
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
	print("Baked 16 biome tiles into ", OUT_DIR)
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
			var jx := 0.12 + _hash(wx, wy, sd) * 0.76
			var jy := 0.12 + _hash(wx, wy, sd + 99) * 0.76
			var d := Vector2(px, py).distance_to(Vector2((float(cx) + jx) * cs, (float(cy) + jy) * cs))
			if d < b1:
				b2 = b1
				b1 = d
				cid = _hash(wx, wy, sd + 7)
			elif d < b2:
				b2 = d
	return Vector3(b1 / cs, b2 / cs, cid)

func _pal(pal: Array, t: float, x: int, y: int) -> Color:
	var d := (float(BAYER[(y % 4) * 4 + (x % 4)]) / 16.0 - 0.5) / float(pal.size())
	var idx := clampi(int((t + d) * float(pal.size())), 0, pal.size() - 1)
	return pal[idx]

func _new_img() -> Image:
	return Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)

# ---------- tiles ----------
func _bake_piso_masmorra() -> Image:
	var img := _new_img()
	var pal := [Color("17181d"), Color("23252c"), Color("2f323a"), Color("3c4049"), Color("4a4f59"), Color("5a606b"), Color("6c727e")]
	var row_h := 32
	for y in range(SIZE):
		for x in range(SIZE):
			var row := y / row_h
			var off := (row % 2) * 16 + int(_hash(row, 3, 11) * 6.0)
			var sx := posmod(x + off, 32)
			var sy := y % row_h
			var stone := posmod((x + off) / 32, 4)
			var tone := _hash(stone, row, 5) * 0.22 - 0.11
			var n := _fbm(x, y, 8, 3, 21) * 0.35
			var t := 0.42 + tone + n - 0.17
			# bevel: light top/left, shadow bottom/right
			if sx <= 2 or sy <= 2:
				t += 0.10
			if sx >= 29 or sy >= 29:
				t -= 0.14
			if sx == 0 or sy == 0:
				t = 0.02
			var vor := _voronoi(x, y, 6, 77)
			if vor.y - vor.x < 0.035 and _hash(stone, row, 9) > 0.55:
				t -= 0.18
			img.set_pixel(x, y, _pal(pal, clampf(t, 0.0, 0.999), x, y))
	return img

func _bake_tabuas_madeira() -> Image:
	var img := _new_img()
	var pal := [Color("1e130c"), Color("2c1c11"), Color("3b2616"), Color("4c321d"), Color("5e3f25"), Color("70502f"), Color("85633b")]
	var plank_h := 16
	for y in range(SIZE):
		for x in range(SIZE):
			var plank := y / plank_h
			var off := int(_hash(plank, 1, 3) * 64.0)
			var py := y % plank_h
			var seam_x := posmod(x + off, 64)
			var tone := _hash(plank, posmod((x + off) / 64, 2), 13) * 0.2 - 0.1
			var warp := _fbm(x, y, 4, 3, 41)
			var grain := 0.5 + 0.5 * sin(TAU * (float(y) * 8.0 / float(SIZE)) + warp * 7.0)
			var t := 0.30 + grain * 0.32 + tone + _fbm(x, y, 16, 2, 61) * 0.12
			if py == 0:
				t = 0.0
			elif py == 1:
				t -= 0.12
			elif py == plank_h - 1:
				t += 0.06
			if seam_x == 0:
				t = 0.04
			if (seam_x == 3 or seam_x == 60) and (py == 4 or py == 11):
				t = 0.05 # iron nails
			img.set_pixel(x, y, _pal(pal, clampf(t, 0.0, 0.999), x, y))
	return img

func _bake_rocha_caverna() -> Image:
	var img := _new_img()
	var pal := [Color("120f0d"), Color("1d1916"), Color("29231f"), Color("362e28"), Color("443a32"), Color("53473d"), Color("65574b")]
	for y in range(SIZE):
		for x in range(SIZE):
			var vor := _voronoi(x, y, 7, 5)
			var edge := vor.y - vor.x
			var t := 0.30 + vor.z * 0.25 + _fbm(x, y, 8, 3, 9) * 0.3 - vor.x * 0.18
			if edge < 0.06:
				t = 0.02 + edge * 2.0
			elif edge < 0.12:
				t -= 0.10
			img.set_pixel(x, y, _pal(pal, clampf(t, 0.0, 0.999), x, y))
	return img

func _bake_neve() -> Image:
	var img := _new_img()
	var pal := [Color("6f7c8c"), Color("8a98a8"), Color("a6b3c2"), Color("bfcad6"), Color("d4dde6"), Color("e6edf3"), Color("f6f9fc")]
	var rock := [Color("2c3036"), Color("3d434b"), Color("525a64")]
	for y in range(SIZE):
		for x in range(SIZE):
			var t := 0.52 + (_fbm(x, y, 4, 4, 15) - 0.5) * 0.7
			var vor := _voronoi(x, y, 5, 33)
			var c := _pal(pal, clampf(t, 0.0, 0.999), x, y)
			if vor.z < 0.14 and vor.x < 0.16:
				c = _pal(rock, clampf(0.4 + _fbm(x, y, 16, 2, 3) * 0.5, 0.0, 0.999), x, y)
			elif _hash(x, y, 71) > 0.988:
				c = Color("ffffff")
			img.set_pixel(x, y, c)
	return img

func _bake_areia_negra() -> Image:
	var img := _new_img()
	var pal := [Color("1b1a1b"), Color("262426"), Color("312e30"), Color("3d3a3a"), Color("4a4644"), Color("58534f"), Color("68625c")]
	for y in range(SIZE):
		for x in range(SIZE):
			var warp := _fbm(x, y, 4, 3, 7)
			var ripple := 0.5 + 0.5 * sin(TAU * (float(x) * 2.0 + float(y) * 5.0) / float(SIZE) + warp * 6.0)
			var t := 0.28 + ripple * 0.30 + _fbm(x, y, 16, 3, 19) * 0.25
			var c := _pal(pal, clampf(t, 0.0, 0.999), x, y)
			if _hash(x, y, 5) > 0.993:
				c = Color("8a8378")
			img.set_pixel(x, y, c)
	return img

func _bake_cinzas_batalha() -> Image:
	var img := _new_img()
	var pal := [Color("141110"), Color("1f1a17"), Color("2b2420"), Color("372f29"), Color("443a32"), Color("52473d"), Color("625649")]
	for y in range(SIZE):
		for x in range(SIZE):
			var t := 0.40 + (_fbm(x, y, 4, 4, 27) - 0.5) * 0.8
			var scorch := _fbm(x, y, 2, 2, 55)
			if scorch < 0.38:
				t -= 0.18
			var c := _pal(pal, clampf(t, 0.0, 0.999), x, y)
			var h := _hash(x, y, 88)
			if h > 0.995:
				c = Color("e0782a")
			elif h > 0.990:
				c = Color("8f3a17")
			elif h < 0.006:
				c = Color("b5ab9a") # bone / debris specks
			img.set_pixel(x, y, c)
	return img

func _bake_musgo_bosque() -> Image:
	var img := _new_img()
	var pal := [Color("0d1710"), Color("142219"), Color("1b2e21"), Color("233a29"), Color("2d4832"), Color("38573c"), Color("456847")]
	for y in range(SIZE):
		for x in range(SIZE):
			var t := 0.45 + (_fbm(x, y, 8, 4, 63) - 0.5) * 0.9
			var vor := _voronoi(x, y, 4, 12)
			if vor.y - vor.x < 0.03:
				t -= 0.25 # root lines
			var c := _pal(pal, clampf(t, 0.0, 0.999), x, y)
			var h := _hash(x, y, 17)
			if h > 0.985:
				c = Color("6b4a24")
			elif h > 0.978:
				c = Color("8c6a2a")
			img.set_pixel(x, y, c)
	return img

func _bake_lava_viva() -> Image:
	var img := _new_img()
	var crust := [Color("0f0807"), Color("1a0d0a"), Color("26130e"), Color("331a12"), Color("402217")]
	var glow := [Color("5e1508"), Color("9a2a0a"), Color("d2470e"), Color("f2781b"), Color("fbbf3c")]
	for y in range(SIZE):
		for x in range(SIZE):
			var vor := _voronoi(x, y, 6, 101)
			var edge := vor.y - vor.x
			var c: Color
			if edge < 0.10:
				var gt := 1.0 - edge / 0.10 + (_fbm(x, y, 16, 2, 4) - 0.5) * 0.3
				c = _pal(glow, clampf(gt, 0.0, 0.999), x, y)
			else:
				var t := 0.35 + vor.z * 0.3 + _fbm(x, y, 8, 3, 66) * 0.35 - 0.15
				c = _pal(crust, clampf(t, 0.0, 0.999), x, y)
			img.set_pixel(x, y, c)
	return img

func _bake_tijolo_torre() -> Image:
	var img := _new_img()
	var pal := [Color("0f0e13"), Color("1a181f"), Color("26232b"), Color("332e37"), Color("403a44"), Color("4f4752"), Color("605662")]
	for y in range(SIZE):
		for x in range(SIZE):
			var row := y / 16
			var sx := posmod(x + (row % 2) * 16, 32)
			var sy := y % 16
			var brick := posmod((x + (row % 2) * 16) / 32, 4)
			var t := 0.40 + _hash(brick, row, 45) * 0.30 - 0.15 + (_fbm(x, y, 8, 3, 91) - 0.5) * 0.35
			if sy == 1 or sx == 1:
				t += 0.12
			if sy == 15 or sx == 31:
				t -= 0.12
			if sx == 0 or sy == 0:
				t = 0.03
			img.set_pixel(x, y, _pal(pal, clampf(t, 0.0, 0.999), x, y))
	return img

func _bake_marmore_templo() -> Image:
	var img := _new_img()
	var pal := [Color("3a3d38"), Color("52564f"), Color("6a6e65"), Color("82867b"), Color("989c90"), Color("adb0a3"), Color("c2c4b6")]
	var moss := [Color("24331f"), Color("33472a"), Color("455c35"), Color("587042")]
	for y in range(SIZE):
		for x in range(SIZE):
			var sx := x % 64
			var sy := y % 64
			var t := 0.52 + _hash(x / 64, y / 64, 8) * 0.16 - 0.08 + (_fbm(x, y, 4, 4, 37) - 0.5) * 0.4
			var vein := absf(_fbm(x, y, 4, 3, 72) - 0.5)
			if vein < 0.018:
				t -= 0.22
			var joint := sx <= 1 or sy <= 1
			if joint:
				t = 0.04
			var c := _pal(pal, clampf(t, 0.0, 0.999), x, y)
			var edge := mini(mini(sx, 63 - sx), mini(sy, 63 - sy))
			var m := _fbm(x, y, 8, 3, 14) - float(edge) * 0.016
			if m > 0.47:
				c = _pal(moss, clampf((m - 0.47) * 4.0 + 0.1, 0.0, 0.999), x, y)
			img.set_pixel(x, y, c)
	return img

func _bake_tapete_real() -> Image:
	var img := _new_img()
	var pal := [Color("2a070b"), Color("3d0b11"), Color("521018"), Color("68161f"), Color("7d1e27")]
	var gold := [Color("5a3f18"), Color("80602a"), Color("a8843e")]
	for y in range(SIZE):
		for x in range(SIZE):
			var t := 0.5 + (_fbm(x, y, 16, 2, 58) - 0.5) * 0.7 + (0.06 if (x + y) % 2 == 0 else -0.06)
			var c := _pal(pal, clampf(t, 0.0, 0.999), x, y)
			var dx := absi(posmod(x, 32) - 16)
			var dy := absi(posmod(y, 32) - 16)
			var d := dx + dy
			if d == 12 or d == 13 or d <= 2:
				c = _pal(gold, clampf(0.2 + _fbm(x, y, 16, 2, 6) * 0.7, 0.0, 0.999), x, y)
			if _fbm(x, y, 4, 3, 99) < 0.34:
				c = c.darkened(0.45)
			img.set_pixel(x, y, c)
	return img

func _bake_areia_costa() -> Image:
	var img := _new_img()
	var pal := [Color("5c503c"), Color("71634a"), Color("867659"), Color("9a8968"), Color("ad9b78"), Color("bfad89")]
	for y in range(SIZE):
		for x in range(SIZE):
			var warp := _fbm(x, y, 4, 3, 17)
			var ripple := 0.5 + 0.5 * sin(TAU * (float(x) + float(y) * 6.0) / float(SIZE) + warp * 7.0)
			var t := 0.30 + ripple * 0.25 + _fbm(x, y, 16, 3, 29) * 0.28
			var c := _pal(pal, clampf(t, 0.0, 0.999), x, y)
			var h := _hash(x, y, 35)
			if h > 0.994:
				c = Color("d9ceb4")
			elif h < 0.005:
				c = Color("4a4238")
			img.set_pixel(x, y, c)
	return img

func _bake_sangue_seco() -> Image:
	var img := _new_img()
	var soil := [Color("1d1413"), Color("2a1c1a"), Color("382522"), Color("47302b"), Color("563b35")]
	var blood := [Color("2c0608"), Color("43090c"), Color("5c0d12"), Color("761319")]
	for y in range(SIZE):
		for x in range(SIZE):
			var c := _pal(soil, clampf(0.45 + (_fbm(x, y, 8, 4, 83) - 0.5) * 0.9, 0.0, 0.999), x, y)
			var b := _fbm(x, y, 4, 4, 66)
			if b > 0.53:
				c = _pal(blood, clampf((b - 0.53) * 4.5, 0.0, 0.999), x, y)
			if _hash(x, y, 28) > 0.995:
				c = Color("a89d8c")
			img.set_pixel(x, y, c)
	return img

func _bake_carne_apostolo() -> Image:
	var img := _new_img()
	var pal := [Color("1c0a0d"), Color("2e1015"), Color("43181e"), Color("592229"), Color("703036"), Color("874145")]
	for y in range(SIZE):
		for x in range(SIZE):
			var vor := _voronoi(x, y, 5, 64)
			var edge := vor.y - vor.x
			var t := 0.62 - vor.x * 0.55 + (_fbm(x, y, 8, 3, 44) - 0.5) * 0.4
			if edge < 0.07:
				t = 0.04 + edge
			var c := _pal(pal, clampf(t, 0.0, 0.999), x, y)
			if absf(_fbm(x, y, 4, 3, 12) - 0.5) < 0.012:
				c = Color("9c2a2e")
			if vor.x < 0.07 and vor.z > 0.62:
				c = Color("c9b27a") if vor.x < 0.045 else Color("3a0c10")
			img.set_pixel(x, y, c)
	return img

func _bake_gelo() -> Image:
	var img := _new_img()
	var pal := [Color("2d4a60"), Color("3f6179"), Color("547a92"), Color("6d94aa"), Color("8aaec0"), Color("abc9d6")]
	for y in range(SIZE):
		for x in range(SIZE):
			var t := 0.45 + (_fbm(x, y, 4, 4, 52) - 0.5) * 0.8
			var vor := _voronoi(x, y, 4, 23)
			if vor.y - vor.x < 0.022:
				t = 0.97
			elif vor.y - vor.x < 0.05:
				t -= 0.16
			img.set_pixel(x, y, _pal(pal, clampf(t, 0.0, 0.999), x, y))
	return img

func _bake_lodo_pantano() -> Image:
	var img := _new_img()
	var pal := [Color("10140d"), Color("1a2014"), Color("262d1b"), Color("333a23"), Color("42482c"), Color("535837")]
	for y in range(SIZE):
		for x in range(SIZE):
			var t := 0.44 + (_fbm(x, y, 4, 4, 18) - 0.5) * 1.0
			var c := _pal(pal, clampf(t, 0.0, 0.999), x, y)
			if _fbm(x, y, 8, 3, 73) < 0.36:
				c = _pal([Color("16211f"), Color("1f2f2c"), Color("2b403a")], clampf(t, 0.0, 0.999), x, y)
			var h := _hash(x, y, 31)
			if h > 0.988:
				c = Color("6d7a3e")
			img.set_pixel(x, y, c)
	return img
