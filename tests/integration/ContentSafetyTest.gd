class_name ContentSafetyTest
extends Node

var passed: int = 0
var failed: int = 0
var finished: bool = false

func is_test_finished() -> bool:
	return finished

func _ready() -> void:
	_run_all()

func _run_all() -> void:
	var browser: BrowserApp = load("res://scenes/apps/browser/BrowserApp.tscn").instantiate()
	get_tree().root.add_child(browser)
	await get_tree().process_frame
	var markup: String = browser._html_to_bbcode("<p>Literal [b]bold[/b] and [url=http://x]link[/url]</p>")
	_check("CSF-01: BBCode-like brackets in HTML escaped", not ("[b]bold" in markup) and "&#91;b&#93;bold&#91;/b&#93;" in markup)
	var normal: String = browser._html_to_bbcode('<h1>Title</h1><a href="local://browser_index">Home</a>')
	_check("CSF-02: supported HTML still converts", "[b][font_size=18]Title" in normal and "[url=local://browser_index]Home[/url]" in normal)
	get_tree().root.remove_child(browser)
	browser.free()

	var save: SaveService = get_node("/root/SaveService")
	var backup: String = _read_save()
	var f: FileAccess = FileAccess.open("user://save.json", FileAccess.WRITE)
	if f != null:
		f.store_string("   \n")
		f.close()
	_check("CSF-03: empty save triggers first run", not save.has_save())
	_restore_save(backup)
	_print_summary()
	finished = true

func _read_save() -> String:
	var f: FileAccess = FileAccess.open("user://save.json", FileAccess.READ)
	if f == null:
		return ""
	var text: String = f.get_as_text()
	f.close()
	return text

func _restore_save(backup: String) -> void:
	var f: FileAccess = FileAccess.open("user://save.json", FileAccess.WRITE)
	if f != null:
		f.store_string(backup)
		f.close()

func _check(name: String, ok: bool) -> void:
	if ok:
		passed += 1
		print("PASS: %s" % [name])
	else:
		failed += 1
		print("FAIL: %s" % [name])

func _print_summary() -> void:
	print("ContentSafetyTest: %d passed, %d failed" % [passed, failed])
