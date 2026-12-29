extends Node
## Start of the computer version: lays a downloaded update over what is inside the .exe,
## then opens the game. It must not name any class of the game, so that the game's scripts
## are first read after the update is in place.

const Updates := preload("updates.gd")


func _ready() -> void:
	# the version of the .exe itself, read before anything is laid over it
	var exe := Updates.version()
	var pack := Updates.pick()
	if pack != "" and not ProjectSettings.load_resource_pack(pack):
		print("could not open the update: ", pack)
	Engine.set_meta("faros_exe", exe)
	get_tree().change_scene_to_file.call_deferred("res://main.tscn")
