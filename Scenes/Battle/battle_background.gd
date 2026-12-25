extends RefCounted
# Picks a random background image for a battle. Used by Battle test and Skirmish test.

const TEXTURES := [
	"res://Assets/Background/Starfield_background.png",
	"res://Assets/Background/stars_texture.png",
	"res://Assets/Background/galaxy.png"
]
const NEBULA_TEXTURES := [
	"res://Assets/Background/dark-nebula_nx.png",
	"res://Assets/Background/dark-nebula_ny.png",
	"res://Assets/Background/dark-nebula_nz.png",
	"res://Assets/Background/dark-nebula_px.png",
	"res://Assets/Background/dark-nebula_py.png",
	"res://Assets/Background/dark-nebula_pz.png"
]
# Chance of a nebula background; otherwise one of TEXTURES.
const NEBULA_CHANCE := 0.8
# Backgrounds too bright for the shots to stand out: 1 is unchanged, 0 is black.
const BACKGROUND_BRIGHTNESS := {"res://Assets/Background/dark-nebula_nz.png": 0.45}


static func randomize_image(background: TextureRect) -> void:
	var choices = NEBULA_TEXTURES if randf() < NEBULA_CHANCE else TEXTURES
	show_image(background, choices.pick_random())


static func show_image(background: TextureRect, path: String) -> void:
	background.texture = load(path)
	var brightness: float = BACKGROUND_BRIGHTNESS.get(path, 1.0)
	background.self_modulate = Color(brightness, brightness, brightness)
