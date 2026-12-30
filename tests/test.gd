extends SceneTree

class NarratorProbe extends "res://main.gd":
	var calls := []
	func send_to_voice(spoken: String, _voice_id: String, interrupt: bool) -> void:
		calls.append([spoken, interrupt])

var failures := 0
var checks := 0
var temp_file := "user://test_skip_urls_%s.json" % OS.get_process_id()

func check(actual, expected, label: String):
	checks += 1
	if actual != expected:
		failures += 1
		printerr("FAIL ", label, " got ", actual, " expected ", expected)

func instance():
	var scene = load("res://main.tscn").instantiate()
	scene.set_script(NarratorProbe)
	scene.save_path = temp_file
	root.add_child(scene)
	scene.set_process(false)
	var tree = scene.get_node("Tree")
	var voice = tree.create_item(tree.get_root())
	voice.set_metadata(0, "test")
	voice.select(0)
	return scene

func _initialize():
	run.call_deferred()

func run():
	var scene = instance()
	var button = scene.get_node("SkipURLs")
	check(button.button_pressed, true, "default")
	var cases := [
		["Read https://example.com/p?a=4&x=8#hello before continuing.", "Read before continuing."],
		["One WWW.EXAMPLE.COM Two Http://example.ca Three.", "One Two Three."],
		["https://example.ca", ""],
		["See https://example.ca. Next.", "See. Next."],
		["One (https://example.ca/q?a=1), two.", "One, two."],
		["A [useful page](https://example.ca/test_(abc)) here.", "A useful page here."],
		["[https://example.com](https://example.com) and a story", "and a story"],
		["www.test.com\n\nHi https://abc.ca\nBye", "Hi\nBye"],
		["<https://test.ca> [www.test.ca] (http://test.ca).", ""],
		["me@www.example.com and awWW.test", "me@www.example.com and awWW.test"],
		["HTTPS is secure. Example.org", "HTTPS is secure. Example.org"],
		["Read https://en.wikipedia.org/wiki/Test_(biology) now.", "Read now."],
		["See https://example.org/" + "a".repeat(20000) + " today", "See today"],
		["請看 https://example.com。下一段", "請看。下一段"],
		["One.  Two.\nThree.", "One.  Two.\nThree."],
	]
	for row in cases:
		check(scene.speech_text(row[0]), row[1], row[0].left(64))
	var text := "This https://example.ca/path is a test."
	scene.accept_copy(text)
	check(scene.calls, [["This is a test.", true]], "interrupt")
	check(scene.ut_map[0], "This is a test.", "highlight")
	check(scene.last_copy, text, "unchanged source")
	scene.accept_copy("www.test.com")
	check(scene.calls.size(), 1, "URL alone")
	check(scene.history[0], text, "last reading survives")
	scene.current_mode = 1
	scene.accept_copy("Good www.example.com morning.")
	check(scene.calls.back(), ["Good morning.", false], "queue")
	scene.accept_copy("https://example.com http://example.net www.example.com")
	check(scene.calls.size(), 2, "URL list skipped")
	scene.current_mode = 2
	scene.get_node("Utterance").text = text
	scene._on_button_int_speak_pressed()
	check(scene.calls.back(), ["This is a test.", true], "manual")
	check(scene.get_node("Utterance").text, text, "unchanged manual text")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_1
	scene._unhandled_input(key)
	check(scene.calls.back(), ["Good morning.", true], "replay")
	key.keycode = KEY_K
	scene._unhandled_input(key)
	check(button.button_pressed, false, "shortcut")
	key.keycode = KEY_1
	scene._unhandled_input(key)
	check(scene.calls.back(), ["Good www.example.com morning.", true], "unfiltered replay")
	scene.free()
	scene = instance()
	check(scene.speech_text(text), text, "preference persisted")
	scene.get_node("SkipURLs").button_pressed = true
	scene.free()
	scene = instance()
	check(scene.speech_text(text), "This is a test.", "checkbox persisted")
	scene.free()
	var legacy := FileAccess.open(temp_file, FileAccess.WRITE)
	legacy.store_string('{"tts volume": 37}')
	legacy.close()
	scene = instance()
	check(scene.get_node("SkipURLs").button_pressed, true, "legacy defaults")
	check(scene.get_node("HSliderVolume").value, 37.0, "legacy settings preserved")
	scene.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_file))
	print(checks, " checks, ", failures, " failures")
	quit(1 if failures else 0)
