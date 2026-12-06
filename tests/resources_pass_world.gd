extends Node3D
## A bare world for tests/resources_pass_test.gd: just a lander to measure from.
var lander: Node3D
var known: Node
var said: Array = []
func show_chapter_messages(notes: Array) -> void: said.append_array(notes)
