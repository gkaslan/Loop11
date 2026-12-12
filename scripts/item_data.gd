class_name ItemData
extends Resource

@export var id := ""
@export var display_name := "Item"
@export var color := Color(1, 0.8, 0.2)
@export_range(1, 2) var slot_size := 1
@export var single_use := false
@export var icon: Texture2D
