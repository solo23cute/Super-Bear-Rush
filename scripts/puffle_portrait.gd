extends Control
## A little drawn portrait of a puffle for the Beardex, in the
## puffle's own SpriteHollow colours: round body, pale belly,
## hair tuft, two eyes — the same silhouette as the 3D puffles.
## An unseen entry draws as a dark silhouette with no face.

var body_color := Color(0.56, 0.79, 0.95)
var tuft_color := Color(1.0, 0.83, 0.43)
var known := true

func set_portrait(body: Color, tuft: Color, is_known: bool) -> void:
	body_color = body
	tuft_color = tuft
	known = is_known
	queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.36
	var body := body_color if known else Color(0.16, 0.15, 0.20)
	var tuft := tuft_color if known else Color(0.16, 0.15, 0.20)
	# body + belly
	draw_circle(c + Vector2(0, r * 0.12), r, body)
	if known:
		draw_circle(c + Vector2(0, r * 0.38), r * 0.55, Color(0.99, 0.97, 0.92))
	# hair tuft: three spikes
	for off in [Vector2(0, -r * 0.98), Vector2(-r * 0.3, -r * 0.86), Vector2(r * 0.3, -r * 0.86)]:
		draw_circle(c + off, r * 0.16, tuft)
	if known:
		# eyes
		for ex in [-r * 0.34, r * 0.34]:
			draw_circle(c + Vector2(ex, -r * 0.05), r * 0.17, Color(0.99, 0.99, 0.99))
			draw_circle(c + Vector2(ex, -r * 0.05) + Vector2(0, r * 0.02), r * 0.085, Color(0.10, 0.09, 0.10))
