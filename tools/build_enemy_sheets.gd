extends SceneTree

## Generates crisp, 100% tear-free 8-frame horizontal pixel-art sprite sheets (4 walk + 4 attack) for all 16 enemy types:
## - Packs the freshly generated 4x2 Nano Banana sheets for `zumbi` and `cavaleiro` with chroma-key & despill.
## - Uses continuous smooth vector-field deformation (zero hard slice seams!) to synthesize natural stepping legs,
##   galloping quadrupeds, flapping bat wings, slithering tails, and 4-frame attack/cast poses with delicate
##   pixel-art motion streaks & spell-charge sparkles for the remaining 14 mobs.

const ORIG_DIR := "C:/Users/Lucas/.gemini/antigravity/brain/64fbef6e-1e53-4772-a653-ad78aa509015/scratch/orig_enemies/"
const BRAIN_DIR := "C:/Users/Lucas/.gemini/antigravity/brain/64fbef6e-1e53-4772-a653-ad78aa509015/"
const OUT_DIR := "res://assets/enemies/"

const ZUMBI_GEN := BRAIN_DIR + "zumbi_spritesheet_4x2_1797712198796.jpg"
const CAVALEIRO_GEN := BRAIN_DIR + "iron_knight_spritesheet_1797712197278.jpg"
const INQUISIDOR_GEN := BRAIN_DIR + "inquisidor_spritesheet_1797867810068.jpg"

func _initialize() -> void:
	# 1) Pack Nano Banana 8-frame sheets for Zumbi, Cavaleiro, and Inquisidor (also used by Grao-Inquisidor)
	_pack_chroma_grid("zumbi", ZUMBI_GEN, [0, 1, 2, 1, 4, 5, 6, 0], 148)
	_pack_chroma_grid("cavaleiro", CAVALEIRO_GEN, [0, 1, 2, 3, 4, 5, 6, 7], 168)
	_pack_chroma_grid("inquisidor", INQUISIDOR_GEN, [0, 1, 2, 1, 4, 5, 6, 0], 185)

	# 2) Build 100% tear-free continuous-warp 8-frame walk + attack sheets for the remaining 13 mobs
	_build_cao()
	_build_cao_osso()
	_build_gargula()
	_build_cacador()
	_build_bruxa()
	_build_esgrimista()
	_build_executor()
	_build_serpente()
	_build_centauro()
	_build_conde()
	_build_cranio()
	_build_tita()
	_build_noite()

	print("Built all 16 tear-free 8-frame enemy animation sprite sheets!")
	quit()

# ------------------------------------------------------------------ Helpers: loading, chroma-key & packing

func _load_orig_frames(name: String, count: int) -> Array[Image]:
	var img := Image.load_from_file(ORIG_DIR + name + ".png")
	img.convert(Image.FORMAT_RGBA8)
	var fw := img.get_width() / count
	var h := img.get_height()
	var out: Array[Image] = []
	for i in count:
		var sub := img.get_region(Rect2i(i * fw, 0, fw, h))
		_keep_large_parts(sub, 36)
		var u := sub.get_used_rect()
		if u.size.x > 0 and u.size.y > 0:
			sub = sub.get_region(u)
		out.append(sub)
	return out

func _pack_chroma_grid(out_name: String, jpg_path: String, order: Array, target_h: int) -> void:
	var src := Image.load_from_file(jpg_path)
	src.convert(Image.FORMAT_RGBA8)
	var cw := src.get_width() / 4
	var ch := src.get_height() / 2
	var raw_cells: Array[Image] = []
	for idx in 8:
		var col := idx % 4
		var row := idx / 4
		var cell := src.get_region(Rect2i(col * cw, row * ch, cw, ch))
		_remove_chroma_green(cell)
		_keep_large_parts(cell, 24)
		var u := cell.get_used_rect()
		if u.size.x > 0 and u.size.y > 0:
			cell = cell.get_region(u)
		raw_cells.append(cell)

	var scale_f := float(target_h) / float(maxi(1, raw_cells[0].get_height()))
	var frames: Array[Image] = []
	for pick: int in order:
		var im := raw_cells[pick].duplicate() as Image
		var nw := maxi(8, int(round(float(im.get_width()) * scale_f)))
		var nh := maxi(8, int(round(float(im.get_height()) * scale_f)))
		im.resize(nw, nh, Image.INTERPOLATE_BILINEAR)
		for y in nh:
			for x in nw:
				var c := im.get_pixel(x, y)
				if c.a < 0.45:
					im.set_pixel(x, y, Color(0, 0, 0, 0))
				else:
					c.a = 1.0
					var mx := maxf(c.r, c.b)
					if c.g > mx * 1.10:
						c.g = mx
					im.set_pixel(x, y, c)
		frames.append(im)
	_save_strip(out_name, frames)

func _remove_chroma_green(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			var rb_max := maxf(c.r, c.b)
			var g_excess := c.g - rb_max
			if c.g > 0.36 and g_excess > 0.16:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			elif g_excess > 0.04:
				c.g = rb_max
				if c.r < 0.25 and c.b < 0.25:
					c = Color(0.06, 0.05, 0.06, 1.0)
				img.set_pixel(x, y, c)
	var to_clear: Array[Vector2i] = []
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			var touches_bg := (
				img.get_pixel(x - 1, y).a < 0.5 or img.get_pixel(x + 1, y).a < 0.5 or
				img.get_pixel(x, y - 1).a < 0.5 or img.get_pixel(x, y + 1).a < 0.5
			)
			if touches_bg and c.g > maxf(c.r, c.b) + 0.02:
				to_clear.append(Vector2i(x, y))
	for p in to_clear:
		img.set_pixelv(p, Color(0, 0, 0, 0))

func _keep_large_parts(img: Image, min_px: int) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	for y in h:
		for x in w:
			if seen[y * w + x] != 0 or img.get_pixel(x, y).a < 0.1:
				continue
			var pts: Array[Vector2i] = []
			var stack: Array[Vector2i] = [Vector2i(x, y)]
			seen[y * w + x] = 1
			while not stack.is_empty():
				var p: Vector2i = stack.pop_back()
				pts.append(p)
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var q := p + d
					if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or seen[q.y * w + q.x] != 0:
						continue
					if img.get_pixelv(q).a >= 0.1:
						seen[q.y * w + q.x] = 1
						stack.append(q)
			if pts.size() < min_px:
				for p in pts:
					img.set_pixelv(p, Color(0, 0, 0, 0))

func _feet_center_x(img: Image) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var lo := w
	var hi := 0
	for y in range(int(h * 0.78), h):
		for x in w:
			if img.get_pixel(x, y).a > 0.5:
				lo = mini(lo, x)
				hi = maxi(hi, x)
	if lo > hi:
		return float(w) * 0.5
	return float(lo + hi) * 0.5

func _save_strip(name: String, frames: Array[Image]) -> void:
	var cropped: Array[Image] = []
	var anchors: Array[float] = []
	var half_w := 0.0
	var max_h := 0
	for im in frames:
		var u := im.get_used_rect()
		var c := im.get_region(u) if (u.size.x > 0 and u.size.y > 0) else im
		var ax := _feet_center_x(c)
		cropped.append(c)
		anchors.append(ax)
		half_w = maxf(half_w, maxf(ax, float(c.get_width()) - ax))
		max_h = maxi(max_h, c.get_height())

	var cw := int(ceil(half_w)) * 2 + 8
	var ch := max_h + 8
	var out := Image.create(cw * cropped.size(), ch, false, Image.FORMAT_RGBA8)
	for i in cropped.size():
		var im := cropped[i]
		var dst_x := i * cw + cw / 2 - int(round(anchors[i]))
		var dst_y := ch - 3 - im.get_height()
		out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(dst_x, dst_y))
	out.save_png(ProjectSettings.globalize_path(OUT_DIR + name + ".png"))
	print("PACKED %s: %d frames (%dx%d, cell=%dx%d)" % [name, cropped.size(), out.get_width(), ch, cw, ch])

# ------------------------------------------------------------------ 100% Continuous Tear-Free Pixel Deformers

func _sample(img: Image, x: float, y: float) -> Color:
	var ix := int(round(x))
	var iy := int(round(y))
	if ix < 0 or iy < 0 or ix >= img.get_width() or iy >= img.get_height():
		return Color(0, 0, 0, 0)
	return img.get_pixel(ix, iy)

func _ss(e0: float, e1: float, x: float) -> float:
	var t := clampf((x - e0) / maxf(0.0001, e1 - e0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

## Continuous tear-free biped stride: boots lift & alternate smoothly while torso sways & bobs.
func _walk_biped(src: Image, phase: float, leg_start: float = 0.66, stride_x: float = 8.0, lift_y: float = 5.0, sway_deg: float = 3.5) -> Image:
	var pad := 18
	var sw := float(src.get_width())
	var sh := float(src.get_height())
	var w := src.get_width() + pad * 2
	var h := src.get_height() + pad * 2
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx := _feet_center_x(src)
	var hip_y := sh * leg_start
	var bob := -absf(sin(phase)) * (lift_y * 0.6)
	var sway_rad := deg_to_rad(sin(phase) * sway_deg)

	for py in h:
		var ly := float(py - pad)
		var v := clampf(ly / sh, 0.0, 1.0)
		var leg_w := _ss(leg_start, 0.94, v)
		var top_w := 1.0 - leg_w
		var ang := sway_rad * top_w
		var ca := cos(-ang)
		var sa := sin(-ang)
		var dy_top := bob * (0.4 + 0.6 * top_w)
		for px in w:
			var lx := float(px - pad)
			var lr := _ss(cx - 12.0, cx + 12.0, lx) * 2.0 - 1.0
			# Alternating left/right foot step & lift (100% continuous!)
			var dx_leg := (lr * cos(phase) * (stride_x * 0.55) + sin(phase) * (stride_x * 0.55)) * leg_w
			var dy_leg := -(lr * sin(phase) * lift_y) * leg_w
			var rx := lx - dx_leg - cx
			var ry := ly - dy_leg - dy_top - hip_y
			var sx := cx + rx * ca - ry * sa
			var sy := hip_y + rx * sa + ry * ca
			var c := _sample(src, sx, sy)
			if c.a > 0.5:
				out.set_pixel(px, py, c)
	return out

## Continuous tear-free quadruped bounding gallop!
func _walk_quad(src: Image, phase: float, belly_start: float = 0.54, stride_x: float = 10.0, lift_y: float = 6.0) -> Image:
	var pad := 22
	var sw := float(src.get_width())
	var sh := float(src.get_height())
	var w := src.get_width() + pad * 2
	var h := src.get_height() + pad * 2
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx := sw * 0.5
	var cy := sh * belly_start
	var bob := -absf(sin(phase)) * 4.5
	var pitch := deg_to_rad(sin(phase) * 7.0)
	var cb := cos(-pitch)
	var sb := sin(-pitch)

	for py in h:
		var ly := float(py - pad) - bob
		var v := clampf(ly / sh, 0.0, 1.0)
		var leg_w := _ss(belly_start, 0.92, v)
		for px in w:
			var lx := float(px - pad)
			var fb := _ss(cx - 14.0, cx + 14.0, lx) * 2.0 - 1.0
			var dx := fb * sin(phase) * stride_x * leg_w
			var dy := -(fb * cos(phase)) * lift_y * leg_w
			var rx := lx - dx - cx
			var ry := ly - dy - cy
			var sx := cx + rx * cb - ry * sb
			var sy := cy + rx * sb + ry * cb
			var c := _sample(src, sx, sy)
			if c.a > 0.5:
				out.set_pixel(px, py, c)
	return out

## Continuous tear-free flapping demon wings!
func _walk_flyer(src: Image, phase: float, wing_amp_y: float = 20.0, wing_tuck_x: float = 8.0) -> Image:
	var pad := 26
	var sw := float(src.get_width())
	var sh := float(src.get_height())
	var w := src.get_width() + pad * 2
	var h := src.get_height() + pad * 2
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx := sw * 0.5
	var bob := -sin(phase) * 6.5
	var flap := cos(phase)

	for py in h:
		var ly := float(py - pad)
		var v := clampf(ly / sh, 0.0, 1.0)
		var vert_w := 1.0 - _ss(0.58, 0.84, v)
		for px in w:
			var lx := float(px - pad)
			var dist_x := absf(lx - cx)
			var wing_w := _ss(sw * 0.14, sw * 0.34, dist_x) * vert_w
			var span := clampf((dist_x - sw * 0.12) / (sw * 0.36), 0.0, 1.35)
			var dy := bob + flap * wing_amp_y * wing_w * span
			var dx := -signf(lx - cx) * absf(flap) * wing_tuck_x * wing_w
			var c := _sample(src, lx - dx, ly - dy)
			if c.a > 0.5:
				out.set_pixel(px, py, c)
	return out

## Continuous sinusoidal serpentine / slug undulation!
func _walk_slither(src: Image, phase: float, start_ratio: float = 0.42, amp_x: float = 11.0, bob_y: float = 3.5) -> Image:
	var pad := 20
	var sh := float(src.get_height())
	var w := src.get_width() + pad * 2
	var h := src.get_height() + pad * 2
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for py in h:
		var ly := float(py - pad)
		var v := clampf(ly / sh, 0.0, 1.0)
		var wave_w := _ss(start_ratio, 0.90, v)
		var dx := sin(v * 8.5 - phase) * amp_x * wave_w + sin(phase) * 2.5 * (1.0 - wave_w)
		var dy := sin(phase) * bob_y * (1.0 - wave_w * 0.6)
		for px in w:
			var c := _sample(src, float(px - pad) - dx, ly - dy)
			if c.a > 0.5:
				out.set_pixel(px, py, c)
	return out

## Continuous tear-free upper-body attack bend (feet stay planted while spine/arms/weapon bend smoothly!)
func _bend_attack(src: Image, upper_deg: float, shift_top: Vector2, scale_xy: Vector2 = Vector2.ONE, bend_start: float = 0.56, bend_end: float = 0.92) -> Image:
	var pad := 38
	var sw := float(src.get_width())
	var sh := float(src.get_height())
	var w := src.get_width() + pad * 2
	var h := src.get_height() + pad * 2
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx := _feet_center_x(src)
	var pivot_y := sh * ((bend_start + bend_end) * 0.5)
	var max_rad := deg_to_rad(upper_deg)

	for py in h:
		var ly := float(py - pad)
		var v := clampf(ly / sh, 0.0, 1.0)
		var top_w := 1.0 - _ss(bend_start, bend_end, v)
		var ang := max_rad * top_w
		var ca := cos(-ang)
		var sa := sin(-ang)
		var ox := shift_top.x * top_w
		var oy := shift_top.y * top_w
		for px in w:
			var lx := float(px - pad)
			var rx := (lx - ox - cx) / scale_xy.x
			var ry := (ly - oy - pivot_y) / scale_xy.y
			var sx := cx + rx * ca - ry * sa
			var sy := pivot_y + rx * sa + ry * ca
			var c := _sample(src, sx, sy)
			if c.a > 0.5:
				out.set_pixel(px, py, c)
	return out

# ------------------------------------------------------------------ Delicate Hand-Inked Pixel Motion Streaks & Spell Sparkles

## Paints crisp thin sketchy pixel motion arcs (matching hero_attack.png / cavaleiro.png — never solid banana blocks!)
func _paint_sketch_arc(img: Image, center: Vector2, rad: float, a_start: float, a_end: float, core: Color, edge: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	# 3 thin concentric wispy speed arcs
	for layer in 3:
		var r_l := rad - float(layer) * 6.5
		var thick := 2.4 if layer == 0 else (1.8 if layer == 1 else 1.2)
		var col := core if layer == 0 else (core.lerp(edge, 0.55) if layer == 1 else edge)
		var steps := int(absf(a_end - a_start) * r_l * 0.85) + 12
		var trim := float(layer) * 0.14
		for i in steps:
			var t := float(i) / float(maxi(1, steps - 1))
			if t < trim or t > 1.0 - trim * 0.6:
				continue
			var ang := lerpf(a_start, a_end, t)
			var pt := center + Vector2(cos(ang), sin(ang)) * r_l
			var taper := sin(((t - trim) / maxf(0.1, 1.0 - trim * 1.6)) * PI)
			var rr := maxi(1, int(round(thick * taper)))
			for dy in range(-rr, rr + 1):
				for dx in range(-rr, rr + 1):
					if dx * dx + dy * dy <= rr * rr:
						var px := int(round(pt.x)) + dx
						var py := int(round(pt.y)) + dy
						if px >= 0 and py >= 0 and px < w and py < h:
							var prev := img.get_pixel(px, py)
							# Keep character silhouette intact; paint over empty space or subtle blend on weapon tip!
							if prev.a < 0.35:
								img.set_pixel(px, py, col)

func _paint_spark_star(img: Image, center: Vector2, arm_len: int, core: Color, edge: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for d in range(-arm_len, arm_len + 1):
		var t := 1.0 - absf(float(d)) / float(maxi(1, arm_len))
		var col := edge.lerp(core, t)
		for p: Vector2i in [Vector2i(int(center.x) + d, int(center.y)), Vector2i(int(center.x), int(center.y) + d)]:
			if p.x >= 0 and p.y >= 0 and p.x < w and p.y < h:
				img.set_pixelv(p, col)
	# Bright 3x3 pixel heart
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var px := int(center.x) + dx
			var py := int(center.y) + dy
			if px >= 0 and py >= 0 and px < w and py < h:
				img.set_pixel(px, py, core)

func _paint_wind_streaks(img: Image, p0: Vector2, p1: Vector2, core: Color, edge: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var steps := int(p0.distance_to(p1)) + 4
	for i in steps:
		var t := float(i) / float(maxi(1, steps - 1))
		var pt := p0.lerp(p1, t)
		var col := edge.lerp(core, sin(t * PI))
		for dy in range(-1, 2):
			var px := int(round(pt.x))
			var py := int(round(pt.y)) + dy
			if px >= 0 and py >= 0 and px < w and py < h and img.get_pixel(px, py).a < 0.35:
				if dy == 0 or sin(t * PI) > 0.55:
					img.set_pixel(px, py, col)

# ------------------------------------------------------------------ 14 Per-Mob Tear-Free 8-Frame Builders

func _build_cao() -> void:
	var o := _load_orig_frames("cao", 3)
	var f: Array[Image] = [
		_walk_quad(o[0], 0.0, 0.54, 9.0, 5.0),
		_walk_quad(o[1], PI * 0.5, 0.54, 10.0, 6.0),
		_walk_quad(o[0], PI, 0.54, 9.0, 5.0),
		_walk_quad(o[1], PI * 1.5, 0.54, 10.0, 6.0),
		_bend_attack(o[2], -12.0, Vector2(-6, 5), Vector2(1.08, 0.88), 0.50, 0.90),
		_bend_attack(o[2], 14.0, Vector2(12, -5), Vector2(1.12, 0.96), 0.50, 0.90),
		_bend_attack(o[1], 16.0, Vector2(14, 0), Vector2(1.14, 0.92), 0.50, 0.90),
		_walk_quad(o[0], 0.3, 0.54, 5.0, 3.0),
	]
	_paint_spark_star(f[4], Vector2(f[4].get_width() * 0.72, f[4].get_height() * 0.36), 5, Color(1.0, 0.92, 0.86), Color(0.95, 0.16, 0.16))
	_paint_sketch_arc(f[5], Vector2(f[5].get_width() * 0.72, f[5].get_height() * 0.44), 38.0, -1.0, 0.8, Color(1.0, 0.92, 0.86), Color(0.88, 0.16, 0.16))
	_save_strip("cao", f)

func _build_cao_osso() -> void:
	var b := _load_orig_frames("cao_osso", 1)[0]
	var f: Array[Image] = [
		_walk_quad(b, 0.0, 0.58, 5.5, 4.5),
		_walk_quad(b, PI * 0.5, 0.58, 5.5, 4.5),
		_walk_quad(b, PI, 0.58, 5.5, 4.5),
		_walk_quad(b, PI * 1.5, 0.58, 5.5, 4.5),
		_bend_attack(b, -14.0, Vector2(-6, 6), Vector2(1.10, 0.86), 0.50, 0.90),
		_bend_attack(b, 16.0, Vector2(12, -5), Vector2(1.14, 0.94), 0.50, 0.90),
		_bend_attack(b, 20.0, Vector2(14, 2), Vector2(1.10, 0.90), 0.50, 0.90),
		_walk_quad(b, 0.35, 0.54, 5.0, 3.0),
	]
	_paint_spark_star(f[4], Vector2(f[4].get_width() * 0.72, f[4].get_height() * 0.34), 5, Color(0.96, 0.99, 1.0), Color(0.46, 0.76, 0.96))
	_paint_sketch_arc(f[5], Vector2(f[5].get_width() * 0.72, f[5].get_height() * 0.48), 36.0, -1.05, 0.85, Color(0.94, 0.98, 1.0), Color(0.46, 0.70, 0.92))
	_save_strip("cao_osso", f)

func _build_gargula() -> void:
	var o := _load_orig_frames("gargula", 2)
	var f: Array[Image] = [
		_walk_flyer(o[0], 0.0, 20.0, 8.0),
		_walk_flyer(o[0], PI * 0.5, 20.0, 8.0),
		_walk_flyer(o[1], PI, 20.0, 8.0),
		_walk_flyer(o[0], PI * 1.5, 20.0, 8.0),
		_walk_flyer(o[1], 0.0, 26.0, 10.0),
		_bend_attack(o[1], 16.0, Vector2(10, 4), Vector2(1.06, 0.96), 0.60, 0.92),
		_bend_attack(o[0], 20.0, Vector2(12, 8), Vector2(1.04, 0.94), 0.60, 0.92),
		_walk_flyer(o[0], PI * 0.75, 16.0, 6.0),
	]
	_paint_spark_star(f[4], Vector2(f[4].get_width() * 0.56, f[4].get_height() * 0.36), 6, Color(1.0, 0.78, 0.70), Color(0.92, 0.16, 0.24))
	_paint_sketch_arc(f[5], Vector2(f[5].get_width() * 0.60, f[5].get_height() * 0.56), 60.0, -0.85, 0.90, Color(1.0, 0.78, 0.72), Color(0.68, 0.14, 0.24))
	_paint_sketch_arc(f[6], Vector2(f[6].get_width() * 0.64, f[6].get_height() * 0.60), 54.0, -0.55, 1.0, Color(0.95, 0.56, 0.52), Color(0.50, 0.10, 0.20))
	_save_strip("gargula", f)

func _build_cacador() -> void:
	var o := _load_orig_frames("cacador", 3)
	var f: Array[Image] = [
		_walk_biped(o[0], 0.0, 0.64, 8.0, 5.0, 3.0),
		_walk_biped(o[0], PI * 0.5, 0.64, 8.0, 5.0, 3.0),
		_walk_biped(o[0], PI, 0.64, 8.0, 5.0, 3.0),
		_walk_biped(o[0], PI * 1.5, 0.64, 8.0, 5.0, 3.0),
		_bend_attack(o[1], -3.0, Vector2(-3, 4), Vector2(1.04, 0.94), 0.60, 0.92),
		_bend_attack(o[2], 4.0, Vector2(6, 2), Vector2(1.05, 0.96), 0.60, 0.92),
		_bend_attack(o[1], -11.0, Vector2(-9, 2), Vector2(1.03, 0.95), 0.60, 0.92),
		_bend_attack(o[0], -3.0, Vector2(-2, 1), Vector2.ONE, 0.60, 0.92),
	]
	_paint_spark_star(f[4], Vector2(f[4].get_width() * 0.76, f[4].get_height() * 0.42), 6, Color(1.0, 0.96, 0.80), Color(0.96, 0.68, 0.24))
	_paint_wind_streaks(f[5], Vector2(f[5].get_width() * 0.74, f[5].get_height() * 0.40), Vector2(f[5].get_width() * 0.95, f[5].get_height() * 0.40), Color(1.0, 0.98, 0.82), Color(0.95, 0.64, 0.22))
	_save_strip("cacador", f)

func _build_bruxa() -> void:
	var o := _load_orig_frames("bruxa", 3)
	var f: Array[Image] = [
		_walk_biped(o[0], 0.0, 0.72, 7.0, 4.0, 3.5),
		_walk_biped(o[0], PI * 0.5, 0.72, 7.0, 4.0, 3.5),
		_walk_biped(o[0], PI, 0.72, 7.0, 4.0, 3.5),
		_walk_biped(o[0], PI * 1.5, 0.72, 7.0, 4.0, 3.5),
		_bend_attack(o[1], -7.0, Vector2(-4, -3), Vector2(0.98, 1.03), 0.64, 0.92),
		_bend_attack(o[1], -3.0, Vector2(0, -8), Vector2(1.02, 1.05), 0.64, 0.92),
		_bend_attack(o[2], 9.0, Vector2(10, -4), Vector2(1.05, 0.98), 0.64, 0.92),
		_bend_attack(o[2], 4.0, Vector2(5, 0), Vector2.ONE, 0.64, 0.92),
	]
	_paint_spark_star(f[4], Vector2(f[4].get_width() * 0.28, f[4].get_height() * 0.52), 7, Color(0.98, 0.86, 1.0), Color(0.66, 0.24, 0.98))
	_paint_spark_star(f[5], Vector2(f[5].get_width() * 0.26, f[5].get_height() * 0.48), 9, Color(0.98, 0.86, 1.0), Color(0.68, 0.24, 0.98))
	_paint_spark_star(f[5], Vector2(f[5].get_width() * 0.76, f[5].get_height() * 0.48), 10, Color(1.0, 0.82, 0.90), Color(0.90, 0.20, 0.48))
	_paint_sketch_arc(f[6], Vector2(f[6].get_width() * 0.68, f[6].get_height() * 0.46), 38.0, -1.1, 1.1, Color(0.98, 0.86, 1.0), Color(0.72, 0.22, 0.96))
	_save_strip("bruxa", f)

func _build_inquisidor() -> void:
	var o := _load_orig_frames("inquisidor", 2)
	var f: Array[Image] = [
		_walk_biped(o[0], 0.0, 0.72, 7.0, 4.5, 3.0),
		_walk_biped(o[0], PI * 0.5, 0.72, 7.0, 4.5, 3.0),
		_walk_biped(o[0], PI, 0.72, 7.0, 4.5, 3.0),
		_walk_biped(o[0], PI * 1.5, 0.72, 7.0, 4.5, 3.0),
		_bend_attack(o[1], -16.0, Vector2(-8, -4), Vector2(1.02, 1.04), 0.62, 0.92),
		_bend_attack(o[1], 14.0, Vector2(10, 0), Vector2(1.06, 0.96), 0.62, 0.92),
		_bend_attack(o[1], 22.0, Vector2(14, 6), Vector2(1.10, 0.92), 0.62, 0.92),
		_bend_attack(o[0], 5.0, Vector2(3, 1), Vector2.ONE, 0.62, 0.92),
	]
	_paint_sketch_arc(f[4], Vector2(f[4].get_width() * 0.50, f[4].get_height() * 0.34), 68.0, -2.5, -0.5, Color(1.0, 0.90, 0.62), Color(0.88, 0.28, 0.14))
	_paint_sketch_arc(f[5], Vector2(f[5].get_width() * 0.56, f[5].get_height() * 0.48), 78.0, -1.25, 0.95, Color(1.0, 0.88, 0.56), Color(0.90, 0.24, 0.12))
	_paint_sketch_arc(f[6], Vector2(f[6].get_width() * 0.62, f[6].get_height() * 0.58), 68.0, -0.45, 1.15, Color(1.0, 0.76, 0.40), Color(0.82, 0.20, 0.10))
	_save_strip("inquisidor", f)

func _build_esgrimista() -> void:
	var o := _load_orig_frames("esgrimista", 2)
	var f: Array[Image] = [
		_walk_biped(o[0], 0.0, 0.64, 9.0, 5.5, 4.0),
		_walk_biped(o[0], PI * 0.5, 0.64, 9.0, 5.5, 4.0),
		_walk_biped(o[0], PI, 0.64, 9.0, 5.5, 4.0),
		_walk_biped(o[0], PI * 1.5, 0.64, 9.0, 5.5, 4.0),
		_bend_attack(o[0], -14.0, Vector2(-9, 7), Vector2(1.06, 0.92), 0.58, 0.92),
		_bend_attack(o[1], 7.0, Vector2(14, 0), Vector2(1.10, 0.95), 0.64, 0.92),
		_bend_attack(o[1], 11.0, Vector2(18, 2), Vector2(1.12, 0.93), 0.64, 0.92),
		_bend_attack(o[0], 5.0, Vector2(3, 1), Vector2.ONE, 0.58, 0.92),
	]
	_paint_spark_star(f[4], Vector2(f[4].get_width() * 0.34, f[4].get_height() * 0.68), 7, Color(0.95, 1.0, 1.0), Color(0.36, 0.86, 0.98))
	_paint_wind_streaks(f[5], Vector2(f[5].get_width() * 0.62, f[5].get_height() * 0.44), Vector2(f[5].get_width() * 0.96, f[5].get_height() * 0.44), Color(0.96, 1.0, 1.0), Color(0.38, 0.84, 0.96))
	_paint_wind_streaks(f[6], Vector2(f[6].get_width() * 0.58, f[6].get_height() * 0.38), Vector2(f[6].get_width() * 0.96, f[6].get_height() * 0.36), Color(0.96, 1.0, 1.0), Color(0.38, 0.84, 0.96))
	_paint_wind_streaks(f[6], Vector2(f[6].get_width() * 0.58, f[6].get_height() * 0.51), Vector2(f[6].get_width() * 0.96, f[6].get_height() * 0.53), Color(0.96, 1.0, 1.0), Color(0.38, 0.84, 0.96))
	_save_strip("esgrimista", f)

func _build_executor() -> void:
	var o := _load_orig_frames("executor", 2)
	var f: Array[Image] = [
		_walk_biped(o[0], 0.0, 0.72, 10.0, 6.0, 3.5),
		_walk_biped(o[0], PI * 0.5, 0.72, 10.0, 6.0, 3.5),
		_walk_biped(o[0], PI, 0.72, 10.0, 6.0, 3.5),
		_walk_biped(o[0], PI * 1.5, 0.72, 10.0, 6.0, 3.5),
		_bend_attack(o[1], -20.0, Vector2(-12, -8), Vector2(1.05, 1.06), 0.64, 0.94),
		_bend_attack(o[1], 16.0, Vector2(14, 4), Vector2(1.10, 0.94), 0.64, 0.94),
		_bend_attack(o[0], 22.0, Vector2(18, 10), Vector2(1.12, 0.90), 0.64, 0.94),
		_bend_attack(o[0], 5.0, Vector2(5, 2), Vector2.ONE, 0.64, 0.94),
	]
	_paint_spark_star(f[4], Vector2(f[4].get_width() * 0.72, f[4].get_height() * 0.34), 10, Color(1.0, 0.86, 0.78), Color(0.88, 0.14, 0.14))
	_paint_sketch_arc(f[5], Vector2(f[5].get_width() * 0.56, f[5].get_height() * 0.52), 118.0, -1.25, 0.85, Color(1.0, 0.80, 0.70), Color(0.78, 0.10, 0.12))
	_paint_sketch_arc(f[6], Vector2(f[6].get_width() * 0.62, f[6].get_height() * 0.62), 104.0, -0.45, 1.05, Color(0.95, 0.54, 0.46), Color(0.64, 0.08, 0.10))
	_save_strip("executor", f)

func _build_serpente() -> void:
	var o := _load_orig_frames("serpente", 3)
	var f: Array[Image] = [
		_walk_slither(o[0], 0.0, 0.42, 11.0, 3.5),
		_walk_slither(o[0], PI * 0.5, 0.42, 11.0, 3.5),
		_walk_slither(o[0], PI, 0.42, 11.0, 3.5),
		_walk_slither(o[0], PI * 1.5, 0.42, 11.0, 3.5),
		_bend_attack(o[0], -18.0, Vector2(-10, -6), Vector2(0.96, 1.05), 0.52, 0.88),
		_bend_attack(o[1], 14.0, Vector2(12, 4), Vector2(1.08, 0.95), 0.52, 0.88),
		_bend_attack(o[1], -8.0, Vector2(6, -6), Vector2(1.03, 1.04), 0.52, 0.88),
		_walk_slither(o[2], PI * 0.5, 0.35, 10.0, 2.0),
	]
	_paint_spark_star(f[4], Vector2(f[4].get_width() * 0.78, f[4].get_height() * 0.24), 10, Color(0.90, 1.0, 0.62), Color(0.28, 0.74, 0.18))
	_paint_sketch_arc(f[5], Vector2(f[5].get_width() * 0.60, f[5].get_height() * 0.46), 112.0, -1.2, 0.9, Color(0.86, 1.0, 0.54), Color(0.26, 0.70, 0.16))
	_paint_spark_star(f[6], Vector2(f[6].get_width() * 0.58, f[6].get_height() * 0.28), 11, Color(0.88, 1.0, 0.50), Color(0.26, 0.76, 0.18))
	_paint_wind_streaks(f[7], Vector2(f[7].get_width() * 0.16, f[7].get_height() * 0.54), Vector2(f[7].get_width() * 0.86, f[7].get_height() * 0.46), Color(0.86, 1.0, 0.52), Color(0.28, 0.70, 0.18))
	_save_strip("serpente", f)

func _build_centauro() -> void:
	var o := _load_orig_frames("centauro", 2)
	var f: Array[Image] = [
		_walk_quad(o[0], 0.0, 0.56, 10.0, 6.0),
		_walk_quad(o[1], PI * 0.5, 0.56, 12.0, 7.0),
		_walk_quad(o[0], PI, 0.56, 10.0, 6.0),
		_walk_quad(o[1], PI * 1.5, 0.56, 12.0, 7.0),
		_bend_attack(o[0], -20.0, Vector2(-10, -12), Vector2(0.96, 1.06), 0.62, 0.94),
		_bend_attack(o[1], 11.0, Vector2(14, -4), Vector2(1.10, 0.95), 0.62, 0.94),
		_bend_attack(o[1], 16.0, Vector2(18, 2), Vector2(1.12, 0.93), 0.62, 0.94),
		_walk_quad(o[0], 0.3, 0.56, 6.0, 3.0),
	]
	_paint_spark_star(f[4], Vector2(f[4].get_width() * 0.80, f[4].get_height() * 0.60), 9, Color(1.0, 0.88, 0.72), Color(0.92, 0.18, 0.14))
	_paint_wind_streaks(f[5], Vector2(f[5].get_width() * 0.56, f[5].get_height() * 0.58), Vector2(f[5].get_width() * 0.96, f[5].get_height() * 0.66), Color(1.0, 0.84, 0.66), Color(0.88, 0.16, 0.14))
	_paint_sketch_arc(f[6], Vector2(f[6].get_width() * 0.70, f[6].get_height() * 0.62), 68.0, -0.7, 0.85, Color(1.0, 0.80, 0.60), Color(0.82, 0.14, 0.12))
	_save_strip("centauro", f)

func _build_conde() -> void:
	var o := _load_orig_frames("conde", 2)
	var f: Array[Image] = [
		_walk_slither(o[0], 0.0, 0.52, 10.0, 4.0),
		_walk_slither(o[0], PI * 0.5, 0.52, 10.0, 4.0),
		_walk_slither(o[0], PI, 0.52, 10.0, 4.0),
		_walk_slither(o[0], PI * 1.5, 0.52, 10.0, 4.0),
		_bend_attack(o[0], -12.0, Vector2(-8, -4), Vector2(1.14, 0.92), 0.62, 0.94),
		_bend_attack(o[1], 10.0, Vector2(10, 4), Vector2(1.12, 0.94), 0.62, 0.94),
		_bend_attack(o[1], 16.0, Vector2(14, 6), Vector2(1.16, 0.88), 0.62, 0.94),
		_bend_attack(o[0], 5.0, Vector2(3, 1), Vector2.ONE, 0.62, 0.94),
	]
	_paint_spark_star(f[4], Vector2(f[4].get_width() * 0.64, f[4].get_height() * 0.34), 10, Color(0.90, 1.0, 0.48), Color(0.42, 0.68, 0.14))
	_paint_spark_star(f[5], Vector2(f[5].get_width() * 0.74, f[5].get_height() * 0.62), 12, Color(0.92, 1.0, 0.52), Color(0.48, 0.74, 0.16))
	_paint_sketch_arc(f[6], Vector2(f[6].get_width() * 0.72, f[6].get_height() * 0.60), 66.0, -0.85, 1.05, Color(0.88, 0.98, 0.44), Color(0.42, 0.66, 0.14))
	_save_strip("conde", f)

func _build_cranio() -> void:
	var o := _load_orig_frames("cranio", 3)
	var f: Array[Image] = [
		_walk_biped(o[0], 0.0, 0.64, 8.0, 5.0, 3.0),
		_walk_biped(o[1], PI * 0.5, 0.64, 9.0, 5.5, 3.5),
		_walk_biped(o[0], PI, 0.64, 8.0, 5.0, 3.0),
		_walk_biped(o[1], PI * 1.5, 0.64, 9.0, 5.5, 3.5),
		_bend_attack(o[0], -14.0, Vector2(-8, -4), Vector2(0.98, 1.04), 0.58, 0.92),
		_bend_attack(o[2], 9.0, Vector2(10, 0), Vector2(1.06, 0.96), 0.58, 0.92),
		_bend_attack(o[2], 15.0, Vector2(15, 3), Vector2(1.08, 0.95), 0.58, 0.92),
		_bend_attack(o[0], 4.0, Vector2(3, 1), Vector2.ONE, 0.58, 0.92),
	]
	_paint_spark_star(f[4], Vector2(f[4].get_width() * 0.34, f[4].get_height() * 0.56), 11, Color(0.98, 0.95, 1.0), Color(0.60, 0.34, 0.98))
	_paint_sketch_arc(f[5], Vector2(f[5].get_width() * 0.64, f[5].get_height() * 0.48), 98.0, -1.4, 1.1, Color(0.98, 0.96, 1.0), Color(0.58, 0.32, 0.96))
	_paint_sketch_arc(f[6], Vector2(f[6].get_width() * 0.70, f[6].get_height() * 0.52), 90.0, -0.85, 1.2, Color(0.95, 0.90, 1.0), Color(0.50, 0.26, 0.88))
	_save_strip("cranio", f)

func _build_tita() -> void:
	var o := _load_orig_frames("tita", 2)
	var f: Array[Image] = [
		_walk_biped(o[0], 0.0, 0.68, 12.0, 7.0, 3.5),
		_walk_biped(o[0], PI * 0.5, 0.68, 12.0, 7.0, 3.5),
		_walk_biped(o[0], PI, 0.68, 12.0, 7.0, 3.5),
		_walk_biped(o[0], PI * 1.5, 0.68, 12.0, 7.0, 3.5),
		_bend_attack(o[1], -16.0, Vector2(-10, -10), Vector2(1.08, 1.06), 0.62, 0.94),
		_bend_attack(o[1], 16.0, Vector2(14, 4), Vector2(1.12, 0.94), 0.62, 0.94),
		_bend_attack(o[1], 22.0, Vector2(18, 10), Vector2(1.14, 0.90), 0.62, 0.94),
		_bend_attack(o[0], 5.0, Vector2(5, 2), Vector2.ONE, 0.62, 0.94),
	]
	_paint_spark_star(f[4], Vector2(f[4].get_width() * 0.52, f[4].get_height() * 0.50), 16, Color(1.0, 0.90, 0.48), Color(0.94, 0.22, 0.08))
	_paint_sketch_arc(f[5], Vector2(f[5].get_width() * 0.56, f[5].get_height() * 0.54), 126.0, -1.3, 0.9, Color(1.0, 0.84, 0.42), Color(0.90, 0.18, 0.08))
	_paint_sketch_arc(f[6], Vector2(f[6].get_width() * 0.60, f[6].get_height() * 0.64), 116.0, -0.45, 1.1, Color(1.0, 0.64, 0.28), Color(0.78, 0.14, 0.06))
	_save_strip("tita", f)

func _build_noite() -> void:
	var o := _load_orig_frames("noite", 2)
	var f: Array[Image] = [
		_walk_flyer(o[0], 0.0, 22.0, 10.0),
		_walk_flyer(o[0], PI * 0.5, 22.0, 10.0),
		_walk_flyer(o[0], PI, 22.0, 10.0),
		_walk_flyer(o[0], PI * 1.5, 22.0, 10.0),
		_bend_attack(o[1], -16.0, Vector2(-8, -10), Vector2(1.06, 1.06), 0.62, 0.94),
		_bend_attack(o[1], 14.0, Vector2(16, -2), Vector2(1.10, 0.96), 0.62, 0.94),
		_bend_attack(o[1], 20.0, Vector2(20, 4), Vector2(1.12, 0.92), 0.62, 0.94),
		_walk_flyer(o[0], PI * 0.75, 16.0, 6.0),
	]
	_paint_spark_star(f[4], Vector2(f[4].get_width() * 0.34, f[4].get_height() * 0.56), 12, Color(1.0, 0.48, 0.52), Color(0.46, 0.04, 0.16))
	_paint_spark_star(f[4], Vector2(f[4].get_width() * 0.72, f[4].get_height() * 0.54), 12, Color(1.0, 0.48, 0.52), Color(0.46, 0.04, 0.16))
	_paint_sketch_arc(f[5], Vector2(f[5].get_width() * 0.60, f[5].get_height() * 0.50), 118.0, -1.25, 0.95, Color(1.0, 0.44, 0.48), Color(0.38, 0.02, 0.14))
	_paint_sketch_arc(f[6], Vector2(f[6].get_width() * 0.64, f[6].get_height() * 0.56), 108.0, -0.85, 1.15, Color(1.0, 0.34, 0.40), Color(0.30, 0.02, 0.12))
	_save_strip("noite", f)
