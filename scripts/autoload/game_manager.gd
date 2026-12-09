extends Node
## Owns high level session state. Systems communicate through signals, not direct cycles.

signal chapter_changed(chapter_id: String)
signal ending_selected(ending_id: String)
signal item_added(item_id: String, amount: int)

var current_chapter: String = "chapter_01"
var current_ending: String = ""
var session_started: bool = false
var inventory: Dictionary = {}
var unlocked_chapters: Array[String] = ["chapter_01"]
var wake_intro_pending := false
var horror_flags: Dictionary = {}

func start_new_game() -> void:
	session_started = true
	current_ending = ""
	inventory.clear()
	horror_flags.clear()
	unlocked_chapters = ["chapter_01"]
	set_chapter("chapter_01")

func unlock_chapter(chapter_id: String) -> void:
	if not unlocked_chapters.has(chapter_id):
		unlocked_chapters.append(chapter_id)

func set_chapter(chapter_id: String) -> void:
	current_chapter = chapter_id
	chapter_changed.emit(chapter_id)

func choose_ending(ending_id: String) -> void:
	current_ending = ending_id
	ending_selected.emit(ending_id)

func add_item(item_id: String, amount: int = 1) -> void:
	if item_id.is_empty() or amount <= 0:
		return
	inventory[item_id] = int(inventory.get(item_id, 0)) + amount
	item_added.emit(item_id, amount)

func has_item(item_id: String, amount: int = 1) -> bool:
	return int(inventory.get(item_id, 0)) >= amount

func remove_item(item_id: String, amount: int = 1) -> bool:
	if not has_item(item_id, amount):
		return false
	inventory[item_id] = int(inventory[item_id]) - amount
	if int(inventory[item_id]) <= 0:
		inventory.erase(item_id)
	return true
