extends CanvasLayer
## Lauren loop (PRUEBA): small in-product feedback button.
## Scoped, short, English UI. Save = local only. A separate explicit
## "Review on GitHub" button opens the CLEAN issue form: note text and
## telemetry NEVER go in the URL or logs (Dot review 2026-12-18).
## Note is copied to clipboard for the player to paste after review.
## NO token in game/APK, ever. Silent auto-post needs backend relay
## approved by Angelo - none deployed.
var scope := "lobby"
var round_no := -1 # -1 = not started (null, never fake 0)
var phase := "lobby"
var button: Button
var panel: PanelContainer
var edit: LineEdit
var saved_label: Label
var last_note: Dictionary = {}

func _ready() -> void:
	button = Button.new()
	button.name = "FeedbackButton"
	button.text = "Feedback"
	button.focus_mode = Control.FOCUS_NONE
	button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	button.position = Vector2(-170, 16)
	button.size = Vector2(150, 48)
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(_toggle)
	add_child(button)
	panel = PanelContainer.new()
	panel.name = "FeedbackPanel"
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.position = Vector2(-470, 72)
	panel.size = Vector2(450, 150)
	panel.visible = false
	add_child(panel)
	var v := VBoxContainer.new()
	panel.add_child(v)
	var title := Label.new()
	title.text = "Short feedback"
	title.add_theme_font_size_override("font_size", 20)
	v.add_child(title)
	edit = LineEdit.new()
	edit.name = "FeedbackText"
	edit.max_length = 140
	edit.text_submitted.connect(func(_t): _save())
	edit.placeholder_text = "What happened? e.g. window round 5 too hard"
	v.add_child(edit)
	var row := HBoxContainer.new()
	v.add_child(row)
	var save := Button.new()
	save.name = "FeedbackSave"
	save.text = "Save note"
	save.custom_minimum_size = Vector2(170, 52)
	save.pressed.connect(_save)
	row.add_child(save)
	var cancel := Button.new()
	cancel.text = "Cancel"
	cancel.custom_minimum_size = Vector2(130, 52)
	cancel.pressed.connect(func() -> void: panel.visible = false; edit.release_focus())
	row.add_child(cancel)
	var review := Button.new()
	review.name = "FeedbackReview"
	review.text = "Review on GitHub"
	review.custom_minimum_size = Vector2(190, 52)
	review.pressed.connect(_review_on_github)
	row.add_child(review)
	saved_label = Label.new()
	saved_label.name = "FeedbackSaved"
	v.add_child(saved_label)

func _toggle() -> void:
	panel.visible = not panel.visible
	if panel.visible:
		edit.grab_focus()

func save_note(text: String) -> Dictionary:
	var note := {
		"timestamp": Time.get_datetime_string_from_system(true),
		"unix": int(Time.get_unix_time_from_system()),
		"scope": scope,
		"round": round_no if round_no >= 0 else null,
		"phase": phase,
		"camera": "shoulder",
		"text": text.strip_edges().substr(0, 140),
		"sent": false,
	}
	var f := FileAccess.open("user://feedback.jsonl", FileAccess.READ_WRITE)
	if f == null:
		f = FileAccess.open("user://feedback.jsonl", FileAccess.WRITE)
	note["saved_local"] = f != null
	if f:
		f.seek_end()
		f.store_line(JSON.stringify(note))
		f.close()
	return note

func _save() -> void:
	if edit.text.strip_edges() == "":
		saved_label.text = "Write something short first"
		return
	var note := save_note(edit.text)
	if not bool(note.get("saved_local", false)):
		saved_label.text = "Local save failed - try again"
		return
	last_note = note
	edit.text = ""
	edit.release_focus()
	saved_label.text = "Saved. Review on GitHub to send it."
	button.text = "✓ Saved"
	get_tree().create_timer(1.4).timeout.connect(func() -> void: button.text = "Feedback")

## Clean form only: no note text, no telemetry in the URL, ever.
func github_issue_url() -> String:
	return "https://github.com/Angelo0402/minimarket-zombie-rush/issues/new"

func _review_on_github() -> void:
	if last_note.is_empty():
		saved_label.text = "Save a note first"
		return
	DisplayServer.clipboard_set("%s\n\n---\nscope: %s | phase: %s | round: %s | camera: %s | %s" % [
		last_note["text"], last_note["scope"], last_note["phase"],
		str(last_note["round"]) if last_note["round"] != null else "lobby",
		last_note["camera"], last_note["timestamp"]])
	saved_label.text = "Note copied. Paste it in the issue."
	OS.shell_open(github_issue_url())
