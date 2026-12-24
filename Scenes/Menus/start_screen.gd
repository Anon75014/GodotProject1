extends CanvasLayer

@onready var combat = $"BoxContainer/VBoxContainer/BaseHBoxContainer/BasePlayButton"
@onready var crossfire = $"BoxContainer/VBoxContainer/SimHBoxContainer/SimButton"
@onready var roguelite = $"BoxContainer/VBoxContainer/DevHBoxContainer/DevMapButton"
@onready var unused_row = $"BoxContainer/VBoxContainer/MapHBoxContainer"

# Called when the node enters the scene tree for the first time.
func _ready():
	combat.text = "COMBAT TEST"
	crossfire.text = "CROSSFIRE TEST"
	# Not built yet: see "Next" in STATUS.md.
	roguelite.text = "ROGUELITE TEST (SOON)"
	roguelite.disabled = true
	unused_row.visible = false
	combat.grab_focus()

func _on_play_button_pressed():
	get_tree().change_scene_to_file("res://Scenes/Maps/Fight_node_2.tscn")

func _on_sim_button_pressed():
	get_tree().change_scene_to_file("res://Scenes/Maps/Crossfire.tscn")

func _on_devmap_button_pressed():
	pass # Roguelite Test

func _on_map_button_pressed():
	pass
	
	
# Processes keyboard events
func _input(_ev):
	if Input.is_key_pressed(KEY_ESCAPE):
		get_tree().quit()
