extends CanvasLayer

@onready var battle = $"BoxContainer/VBoxContainer/BaseHBoxContainer/BasePlayButton"
@onready var skirmish = $"BoxContainer/VBoxContainer/SimHBoxContainer/SimButton"
@onready var campaign = $"BoxContainer/VBoxContainer/DevHBoxContainer/DevMapButton"
@onready var unused_row = $"BoxContainer/VBoxContainer/MapHBoxContainer"

# Called when the node enters the scene tree for the first time.
func _ready():
	battle.text = "BATTLE TEST"
	skirmish.text = "SKIRMISH TEST"
	# Not built yet: see docs/CAMPAIGN.md.
	campaign.text = "CAMPAIGN TEST (SOON)"
	campaign.disabled = true
	unused_row.visible = false
	battle.grab_focus()

func _on_play_button_pressed():
	get_tree().change_scene_to_file("res://Scenes/Maps/Fight_node_2.tscn")

func _on_sim_button_pressed():
	get_tree().change_scene_to_file("res://Scenes/Maps/Skirmish.tscn")

func _on_devmap_button_pressed():
	pass # Campaign test

func _on_map_button_pressed():
	pass
	
	
# Processes keyboard events
func _input(_ev):
	if Input.is_key_pressed(KEY_ESCAPE):
		get_tree().quit()
