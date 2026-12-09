extends RefCounted
## Adds the development tools to a composed application. Absent from release builds.

const Readout := preload("res://src/dev/overlay/run_state_readout.gd")
const Cheats := preload("res://src/dev/cheats/run_cheats.gd")
const SaveCheats := preload("res://src/dev/cheats/save_cheats.gd")
const Signals := preload("res://src/dev/overlay/signal_diagnostics.gd")
const Menu := preload("res://src/dev/menu/debug_menu.gd")
const Stress := preload("res://src/dev/cheats/commit_stress_driver.gd")
const Hook := preload("res://src/boot/flow/play_any_scene_hook.gd")


func attach(context: DevContext) -> void:
	var readout := Readout.new()
	readout.construct(context)
	context.host.add_child(readout)
	var cheats := Cheats.new()
	cheats.construct(context)
	context.host.add_child(cheats)
	var save_cheats := SaveCheats.new()
	save_cheats.construct(context)
	context.host.add_child(save_cheats)
	var signals := Signals.new()
	signals.construct(context)
	context.host.add_child(signals)
	var menu := Menu.new()
	menu.construct(context)
	context.host.add_child(menu)
	var arguments := OS.get_cmdline_user_args()
	# accented, longer text, to find strings that are not from the table or do not fit
	if arguments.has("--pseudo-text"):
		TranslationServer.pseudolocalization_enabled = true
	if arguments.has("--commit-stress") or arguments.has("--check-save"):
		var stress := Stress.new()
		stress.construct(context, arguments.has("--check-save"))
		context.host.add_child(stress)
	_open_editor_level(context)


## After F6 on the play scene: one level, once the menu is up.
func _open_editor_level(context: DevContext) -> void:
	var window := context.host.get_tree().root
	if not window.has_meta(Hook.START_LEVEL):
		return
	var wanted: String = window.get_meta(Hook.START_LEVEL)
	window.remove_meta(Hook.START_LEVEL)
	var once: Array[Subscription] = []
	once.append(context.events.app_state_changed.subscribe(func(state: AppState.Value) -> void:
		if state == AppState.Value.MENU:
			once[0].dispose()
			once.clear()  # the handler holds this list: break the cycle
			var id := wanted if not wanted.is_empty() else context.scenes.catalogue.first_id()
			context.flow.play_level_async.call_deferred(id)))
