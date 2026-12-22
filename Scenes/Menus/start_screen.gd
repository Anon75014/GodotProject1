extends CanvasLayer

@onready var play = $"BoxContainer/VBoxContainer/BaseHBoxContainer/BasePlayButton"
@onready var sim = $"BoxContainer/VBoxContainer/SimHBoxContainer/SimButton"
@onready var dev_row = $"BoxContainer/VBoxContainer/DevHBoxContainer"
@onready var map_row = $"BoxContainer/VBoxContainer/MapHBoxContainer"

# Called when the node enters the scene tree for the first time.
func _ready():
	play.text = "MAP TEST"
	sim.text = "COMBAT TEST"
	dev_row.visible = false
	map_row.visible = false
	play.grab_focus()

func _on_play_button_pressed():
	get_tree().change_scene_to_file("res://Scenes/Maps/map.tscn")

func _on_sim_button_pressed():
	get_tree().change_scene_to_file("res://Scenes/Maps/Fight_node_2.tscn")

func _on_devmap_button_pressed():
	get_tree().change_scene_to_file("res://Scenes/Maps/map.tscn")

func _on_map_button_pressed():
	get_tree().change_scene_to_file("res://Scenes/Maps/Fight_node_2.tscn")
	
	
# Processes keyboard events
func _input(_ev):
	if Input.is_key_pressed(KEY_ESCAPE):
		get_tree().quit()
