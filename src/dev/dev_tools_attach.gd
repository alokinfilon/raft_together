extends RefCounted
## Adds the development tools to a composed application. Absent from release builds.

const Readout := preload("res://src/dev/overlay/run_state_readout.gd")
const Cheats := preload("res://src/dev/cheats/run_cheats.gd")


func attach(context: DevContext) -> void:
	var readout := Readout.new()
	readout.construct(context)
	context.host.add_child(readout)
	var cheats := Cheats.new()
	cheats.construct(context)
	context.host.add_child(cheats)
