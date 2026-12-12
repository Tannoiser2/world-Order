extends SceneTree
## Prova dei gesti con le dita sulla mappa: un dito sposta, il pizzico ingrandisce,
## staccando un dito dopo il pizzico la mappa non salta.
## godot --headless --path game -s res://scripts/tests/prova_tocco.gd

var errori := 0
var passate := 0
var n

func controlla(ok: bool, cosa: String) -> void:
	print(("OK    " if ok else "ERRORE ") + cosa)
	if ok:
		passate += 1
	else:
		errori += 1

func tocca(i: int, p: Vector2, giu: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = giu
	n._unhandled_input(e)

func trascina(i: int, da: Vector2, a: Vector2) -> void:
	var passi := 10
	for k in passi:
		var e := InputEventScreenDrag.new()
		e.index = i
		var p0 := da.lerp(a, float(k) / passi)
		var p1 := da.lerp(a, float(k + 1) / passi)
		e.position = p1
		e.relative = p1 - p0
		n._unhandled_input(e)

func _initialize() -> void:
	root.size = Vector2i(1600, 1000)
	n = load("res://scenes/board.tscn").instantiate()
	root.add_child(n)
	for k in 5:
		await process_frame
	var mc: Control = n.map_content
	var mv: Control = n.map_viewport
	# mappa ingrandita, al centro della sua finestra
	n._zoom_at(3.0, mv.position + mv.size / 2.0)
	var c: Vector2 = mv.position + mv.size / 2.0
	# un dito sposta
	var p0: Vector2 = mc.position
	tocca(0, c, true)
	trascina(0, c, c + Vector2(60, -40))
	tocca(0, c + Vector2(60, -40), false)
	controlla(mc.position.distance_to(p0 + Vector2(60, -40)) < 1.0, "2D: un dito trascina la mappa")
	# pizzico: lo zoom cresce
	var z0: float = mc.scale.x
	tocca(0, c + Vector2(-100, 0), true)
	tocca(1, c + Vector2(100, 0), true)
	trascina(0, c + Vector2(-100, 0), c + Vector2(-160, 0))
	controlla(mc.scale.x > z0 * 1.2, "2D: il pizzico ingrandisce (%.2f -> %.2f)" % [z0, mc.scale.x])
	# stacco un dito e trascino l'altro: la mappa non salta
	tocca(0, c + Vector2(-160, 0), false)
	var prima := [mc.position, mc.scale.x]
	trascina(1, c + Vector2(100, 0), c + Vector2(160, 40))
	controlla(mc.position.distance_to(prima[0]) < 0.01 and is_equal_approx(mc.scale.x, prima[1]), "2D: staccando un dito la mappa non salta")
	tocca(1, c + Vector2(160, 40), false)
	print("PROVA TOCCO: ", ("tutto a posto (%d verifiche)" % passate) if errori == 0 else ("%d errori, %d verifiche passate" % [errori, passate]))
	quit(1 if errori > 0 else 0)
