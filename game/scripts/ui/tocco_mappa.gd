class_name ToccoMappa
extends RefCounted
## Gesti con le dita per le mappe 2D e 3D (iPad e telefoni), uguale in tutti i giochi della ludoteca.
##
## Uso: nel _gui_input (o _unhandled_input) della mappa
##     var g := tocco.evento(e)
##     if not g.is_empty():
##         ... applica g["sposta"], g["zoom"], g["ruota"], g["inclina"]; se g["clic"] è vero, è un tocco semplice ...
##         accept_event()
##
## Cosa restituisce (dizionario vuoto se l'evento non è un tocco):
##   "sposta":  Vector2  di quanto si è spostato il dito (o il punto fra le due dita), in pixel dello schermo
##   "zoom":    float    fattore del pizzico (>1 = dita che si allontanano = avvicinarsi alla mappa)
##   "ruota":   float    radianti di cui hanno girato le dita: POSITIVO = senso orario sullo schermo
##                       (la mappa deve girare nello stesso verso delle dita)
##   "inclina": float    pixel di cui sono salite (negativo) o scese (positivo) le due dita insieme (per le viste 3D)
##   "centro":  Vector2  punto fra le dita (o posizione del dito), utile per lo zoom attorno al punto
##   "clic":    bool     vero quando si stacca un dito che non si è mosso (tocco semplice)
##   "dita":    int      quante dita sono appoggiate
##
## Regole: un dito sposta; due dita pizzicano, ruotano, spostano col punto medio e (3D) inclinano
## quando salgono o scendono insieme. Dopo un gesto a due dita il dito rimasto NON sposta la mappa
## finché non si staccano tutte le dita (così la mappa non salta quando si alzano le dita).

const SOGLIA_CLIC := 12.0

var tocchi := {}            # indice del dito -> posizione
var _premuto := Vector2.ZERO
var _mosso := false
var _multiplo := false      # c'è stato un gesto con due o più dita da quando si è appoggiato il primo dito

func evento(e: InputEvent) -> Dictionary:
	var r := {"sposta": Vector2.ZERO, "zoom": 1.0, "ruota": 0.0, "inclina": 0.0, "centro": Vector2.ZERO, "clic": false, "dita": 0}
	if e is InputEventScreenTouch:
		if e.pressed:
			tocchi[e.index] = e.position
			if tocchi.size() == 1:
				_premuto = e.position
				_mosso = false
				_multiplo = false
			else:
				_multiplo = true
		else:
			if tocchi.size() == 1 and not _mosso and not _multiplo and tocchi.has(e.index):
				r["clic"] = true
			tocchi.erase(e.index)
		r["centro"] = e.position
		r["dita"] = tocchi.size()
		return r
	if e is InputEventScreenDrag:
		var vecchio: Vector2 = tocchi.get(e.index, e.position - e.relative)
		tocchi[e.index] = e.position
		r["dita"] = tocchi.size()
		r["centro"] = e.position
		if tocchi.size() >= 2:
			_multiplo = true
			_mosso = true
			var altro := Vector2.ZERO
			for k in tocchi:
				if k != e.index:
					altro = tocchi[k]
					break
			var prima: Vector2 = vecchio - altro
			var dopo: Vector2 = e.position - altro
			if prima.length() > 4.0 and dopo.length() > 4.0:
				r["zoom"] = dopo.length() / prima.length()
				r["ruota"] = prima.angle_to(dopo)
			var dm = (e.position - vecchio) / 2.0
			r["sposta"] = dm
			r["inclina"] = dm.y
			r["centro"] = (e.position + altro) / 2.0
		elif not _multiplo:
			if e.position.distance_to(_premuto) > SOGLIA_CLIC:
				_mosso = true
			r["sposta"] = e.relative
		return r
	return {}

## vero se in questo momento le dita stanno facendo un gesto (per ignorare i clic simulati dal mouse)
func attivo() -> bool:
	return not tocchi.is_empty()

## vero se l'evento del mouse è quello simulato dal tocco (da ignorare: il tocco è già gestito qui)
static func mouse_finto(e: InputEvent) -> bool:
	return (e is InputEventMouse) and e.device == InputEvent.DEVICE_ID_EMULATION
