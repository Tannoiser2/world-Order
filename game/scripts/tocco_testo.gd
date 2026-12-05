extends Node
## Scrittura nei campi di testo su iPad, iPhone e telefoni (versione web).
## Nel browser dei dispositivi touch i campi di Godot non aprono la tastiera: toccandone uno si apre
## la finestra di inserimento del browser (che porta con sé la tastiera) e il testo scritto torna nel
## campo. Si aggancia da solo a ogni LineEdit e TextEdit modificabile del gioco; su computer non fa nulla.

var _ultimo := 0


func _ready() -> void:
	if not _touch_web():
		set_process(false)
		return
	get_tree().node_added.connect(_aggancia)
	_scansiona(get_tree().root)


func _touch_web() -> bool:
	if not OS.has_feature("web"):
		return false
	if OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return true
	var t = JavaScriptBridge.eval("(('ontouchstart' in window) || navigator.maxTouchPoints > 0) ? '1' : ''")
	return t != null and str(t) == "1"


func _scansiona(n: Node) -> void:
	_aggancia(n)
	for c in n.get_children():
		_scansiona(c)


func _aggancia(n: Node) -> void:
	if not (n is LineEdit or n is TextEdit) or n.has_meta("_tocco_testo"):
		return
	n.set_meta("_tocco_testo", true)
	if n is LineEdit:
		n.virtual_keyboard_enabled = false
	n.gui_input.connect(_tocco.bind(n))


func _tocco(ev: InputEvent, campo: Control) -> void:
	var giu: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) \
		or (ev is InputEventScreenTouch and ev.pressed)
	if not giu or not campo.editable:
		return
	# il tocco arriva anche come clic emulato: una sola finestra
	var ora := Time.get_ticks_msec()
	if ora - _ultimo < 600:
		return
	_ultimo = ora
	campo.accept_event()
	_chiedi.call_deferred(campo)


func _chiedi(campo: Control) -> void:
	if not is_instance_valid(campo):
		return
	var titolo: String = campo.placeholder_text
	if titolo.strip_edges() == "":
		titolo = campo.tooltip_text if campo.tooltip_text.strip_edges() != "" else "Scrivi il testo"
	var js := "(function(){var v = window.prompt(%s, %s); return v === null ? '__annulla__' : v;})()" % [JSON.stringify(titolo), JSON.stringify(campo.text)]
	var v = JavaScriptBridge.eval(js, true)
	campo.release_focus()
	_ultimo = Time.get_ticks_msec()
	if v == null or str(v) == "__annulla__":
		return
	var s := str(v)
	if campo is LineEdit:
		s = s.strip_edges()
		if campo.max_length > 0:
			s = s.substr(0, campo.max_length)
		campo.text = s
		campo.caret_column = s.length()
		campo.text_changed.emit(s)
		campo.text_submitted.emit(s)
	else:
		campo.text = s
		campo.text_changed.emit()
