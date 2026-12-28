extends Node2D
## Dos grupos de dorsos se intercalan sin tocar las cartas reales de la mano.
const Folio = preload("res://scripts/ui/ritual/folio_motion.gd")
const UVS = [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]
const COLD = Color("9bdcff")
const WARM = Color("ffd282")
var source: Control
var target: Control
var ink: Texture2D
var count: int
var phase := 0.

func play(discard: Control, draw: Control, texture: Texture2D, total: int, duration: float):
	source = discard
	target = draw
	ink = texture
	count = mini(total, 6)
	z_index = 108
	Folio.pulse(source)
	var flight := create_tween()
	flight.tween_method(func(t: float):
		phase = t
		queue_redraw()
	, 0., 1., duration)
	flight.tween_callback(Folio.pulse.bind(target))
	flight.tween_callback(queue_free)

func _center(pile: Control) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * pile.get_global_transform_with_canvas() * (pile.size * .5)

func _draw():
	if not is_instance_valid(source) or not is_instance_valid(target): return
	var start := _center(source)
	var end := _center(target)
	var span := minf(1., start.distance_to(end) / 1400.)
	for i in count:
		var side := (1. if i % 2 == 0 else -1.) if count > 1 else 0.
		var t := clampf((phase - i * .043) / (1. - (count - 1) * .043), 0., 1.)
		if t <= 0. or t >= 1.: continue
		var u := smoothstep(0., 1., t)
		var lift := sin(PI * u)
		var weave := side * sin(TAU * u)
		var center := start.lerp(end, u) + Vector2.UP * span * (210. + 102. * weave) * lift
		var tilt := lift * (.64 * side + .36 * cos(PI * u))
		var roll := lift * (.32 * side + .24 * cos(PI * u))
		var foil := COLD.lerp(WARM, smoothstep(.23, .77, u))
		var points := PackedVector2Array()
		for uv in UVS:
			var p: Vector2 = (uv - Vector2(.5,.5)) * Folio.MINI
			var depth := (p.x * sin(tilt) + p.y * .29 * lift) / 188.
			p.x *= cos(tilt)
			p.y *= 1. - .08 * lift
			points.append(center + p.rotated(roll) * (1. + lift * (.52 + .14 * side)) / (1. + depth))
		var tint := Color.WHITE.lerp(foil, .40)
		draw_polygon(points, PackedColorArray([tint, foil, tint, Color.WHITE]), PackedVector2Array(UVS), ink)
		for j in 3:
			var spark := center + Vector2(46. + j * 24., sin(i * 7. + j * 4. + t * 5.) * 39.) * lift
			draw_circle(spark, (3. - .7 * j) * lift, Color(foil, .86), true, -1., true)
