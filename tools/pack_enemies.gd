extends SceneTree

## Cleans and packs the raw enemy poses into bottom-aligned horizontal strips (assets/enemies/*.png).
## Removes the leftover teal card background / baked floor shadow and stray fragments of each cut-out.
## Run: godot --headless --path <project> -s res://tools/pack_enemies.gd -- <path to Berserk_Survivor_2.5D_Sprites_Pack>

const OUT := "res://assets/enemies/"
const E := "02_Inimigos_e_Bosses/"
const H := "01_Herois/"
const SHEETS := {
	"zumbi": [E + "Zumbi_de_Guerra/zumbi_guerra_01.png", E + "Zumbi_de_Guerra/zumbi_guerra_02.png", E + "Zumbi_de_Guerra/zumbi_guerra_03.png"],
	"cao": [E + "Cao_Sarnento_Demonio/cao_demonio_02.png", E + "Cao_Sarnento_Demonio/cao_demonio_03.png", E + "Cao_Sarnento_Demonio/cao_demonio_04.png"],
	"cao_osso": [E + "Cao_Sarnento_Demonio/cao_demonio_01.png"],
	"gargula": [E + "Apostolo_Menor_Gargula/gargula_01.png", E + "Apostolo_Menor_Gargula/gargula_02.png"],
	"executor": [E + "Apostolo_Executor_Miniboss/apostolo_executor_01.png", E + "Apostolo_Executor_Miniboss/apostolo_executor_02.png"],
	"serpente": [E + "Apostolo_Serpente_Elite/apostolo_serpente_01_idle.png", E + "Apostolo_Serpente_Elite/apostolo_serpente_02_strike.png", E + "Apostolo_Serpente_Elite/apostolo_serpente_03_slither.png"],
	"centauro": [E + "Apostolo_Centauro_Miniboss/apostolo_centauro_01.png", E + "Apostolo_Centauro_Miniboss/apostolo_centauro_02.png"],
	"tita": [E + "Apostolo_Tita_Boss/apostolo_tita_boss_01.png", E + "Apostolo_Tita_Boss/apostolo_tita_boss_02.png"],
	"noite": [E + "Apostolo_da_Noite_Boss_Final/apostolo_da_noite_01.png", E + "Apostolo_da_Noite_Boss_Final/apostolo_da_noite_02.png"],
	"conde": [E + "O_Conde_Apostolo_Lesma_Boss/apostolo_conde_01.png", E + "O_Conde_Apostolo_Lesma_Boss/apostolo_conde_02.png"],
	"bruxa": [H + "Bruxa_das_Trevas/bruxa_trevas_02.png", H + "Bruxa_das_Trevas/bruxa_trevas_03.png", H + "Bruxa_das_Trevas/bruxa_trevas_04.png"],
	"cacador": [H + "Cacador_de_Monstros/cacador_monstros_01.png", H + "Cacador_de_Monstros/cacador_monstros_02.png", H + "Cacador_de_Monstros/cacador_monstros_04.png"],
	"cavaleiro": [H + "Cavaleiro_de_Ferro/cavaleiro_ferro_01.png", H + "Cavaleiro_de_Ferro/cavaleiro_ferro_02.png", H + "Cavaleiro_de_Ferro/cavaleiro_ferro_03.png"],
	"esgrimista": [H + "Esgrimista_do_Vento/01_idle.png", H + "Esgrimista_do_Vento/02_estocada_rapida.png"],
	"inquisidor": [H + "Inquisidor_Fanatico/01_idle.png", H + "Inquisidor_Fanatico/02_golpe.png"],
	"cranio": [H + "Cavaleiro_do_Cranio_Skull_Knight/01_idle.png", H + "Cavaleiro_do_Cranio_Skull_Knight/02_marcha.png", H + "Cavaleiro_do_Cranio_Skull_Knight/03_corte_espacial.png"],
}

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Missing sprite pack path")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for key: String in SHEETS:
		_pack(key, SHEETS[key], args[0])
	quit()

func _pack(key: String, files: Array, root: String) -> void:
	var frames: Array[Image] = []
	var anchors: Array[float] = []
	var half_w := 0.0
	var max_h := 0
	for f: String in files:
		var img := Image.load_from_file(root.path_join(f))
		img.convert(Image.FORMAT_RGBA8)
		_strip_card(img)
		_keep_main_parts(img)
		var used := img.get_used_rect()
		img = img.get_region(used)
		if f.ends_with("apostolo_tita_boss_01.png"):
			# Loose tip of the neighbouring pose's sword
			img.fill_rect(Rect2i(204, 190, img.get_width() - 204, img.get_height() - 190), Color(0, 0, 0, 0))
			img = img.get_region(img.get_used_rect())
		var ax := _feet_center(img)
		frames.append(img)
		anchors.append(ax)
		half_w = maxf(half_w, maxf(ax, float(img.get_width()) - ax))
		max_h = maxi(max_h, img.get_height())
	var cw := int(ceil(half_w)) * 2 + 4
	var ch := max_h + 4
	var out := Image.create(cw * frames.size(), ch, false, Image.FORMAT_RGBA8)
	for i in frames.size():
		var im := frames[i]
		out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(i * cw + cw / 2 - int(anchors[i]), ch - 2 - im.get_height()))
	out.save_png(ProjectSettings.globalize_path(OUT + key + ".png"))
	print("%s: %d frames %dx%d" % [key, frames.size(), cw, ch])

## Card background & baked shadow: dark desaturated teal, reachable from the outside of the cut-out.
func _is_card(c: Color) -> bool:
	if c.a < 0.04:
		return true
	var mx := maxf(c.r, maxf(c.g, c.b))
	return mx < 0.47 and mx > 0.085 and c.b >= c.g - 0.012 and c.g > c.r + 0.028 and c.b > c.r + 0.045

func _strip_card(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack: Array[Vector2i] = []
	for y in h:
		for x in w:
			var border := x == 0 or y == 0 or x == w - 1 or y == h - 1
			if (border or img.get_pixel(x, y).a < 0.04) and _is_card(img.get_pixel(x, y)) and seen[y * w + x] == 0:
				seen[y * w + x] = 1
				stack.append(Vector2i(x, y))
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		img.set_pixelv(p, Color(0, 0, 0, 0))
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var q := p + d
			if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or seen[q.y * w + q.x] == 1:
				continue
			if _is_card(img.get_pixelv(q)):
				seen[q.y * w + q.x] = 1
				stack.append(q)

func _keep_main_parts(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var label := PackedInt32Array()
	label.resize(w * h)
	var comps: Array[Array] = [[]]
	var best := 0
	for y in h:
		for x in w:
			if label[y * w + x] != 0 or img.get_pixel(x, y).a < 0.04:
				continue
			var id := comps.size()
			var px: Array = []
			var stack: Array[Vector2i] = [Vector2i(x, y)]
			label[y * w + x] = id
			while not stack.is_empty():
				var p: Vector2i = stack.pop_back()
				px.append(p)
				for oy in range(-1, 2):
					for ox in range(-1, 2):
						var q := p + Vector2i(ox, oy)
						if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or label[q.y * w + q.x] != 0:
							continue
						if img.get_pixelv(q).a >= 0.04:
							label[q.y * w + q.x] = id
							stack.append(q)
			comps.append(px)
			best = maxi(best, px.size())
	for px: Array in comps:
		if px.size() < best:
			for p: Vector2i in px:
				img.set_pixelv(p, Color(0, 0, 0, 0))

func _feet_center(img: Image) -> float:
	var h := img.get_height()
	var lo := img.get_width()
	var hi := 0
	for y in range(int(h * 0.80), h):
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				lo = mini(lo, x)
				hi = maxi(hi, x)
	return float(lo + hi) * 0.5
