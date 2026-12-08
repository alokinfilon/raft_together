class_name ScreenRouter
extends RefCounted
## The one stack of screens, and the only thing that shows or hides them. A view is made when
## first wanted and kept; its presenter lives as long as it is on the stack.


class Entry extends RefCounted:
	var id: ScreenId.Value
	var view: ScreenView
	var presenter: ScreenPresenter


## Payload ScreenId.Value of the new top, or -1 for none.
var changed: EventSignal
## Called when back is pressed on a screen that asks before quitting.
var confirm_quit := Callable()
## Told true while a popup is on top, and false when it goes.
var modal_changed := Callable()

var _parents: Dictionary
var _log: ILog
var _factories := {}
var _views := {}
var _stack: Array[Entry] = []
var _modal := false


## parents: ScreenLayer.Value to the node views of that layer go under.
func _init(parents: Dictionary, log: ILog) -> void:
	_parents = parents
	_log = log
	changed = EventSignal.new("screen_changed", log)


## view returns a ScreenView, once; presenter takes it and returns a ScreenPresenter.
func register(id: ScreenId.Value, view: Callable, presenter: Callable) -> void:
	_factories[id] = [view, presenter]


## -1 when nothing is up.
func top() -> int:
	return -1 if _stack.is_empty() else _stack.back().id


func holds(id: ScreenId.Value) -> bool:
	return _index(id) >= 0


## Null until the screen has been made.
func view_of(id: ScreenId.Value) -> ScreenView:
	return _views.get(id)


## Makes a screen ahead of need, so showing it later costs nothing. Null when it has none.
func prepare(id: ScreenId.Value) -> ScreenView:
	var view := _view(id)
	if view != null and view.get_parent() == null:
		view.visible = false
		(_parents[view.layer] as Node).add_child(view)
	return view


func push(id: ScreenId.Value) -> bool:
	return _insert(id, _stack.size())


## Puts a screen under everything, so popups already up stay in front.
func push_under(id: ScreenId.Value) -> bool:
	return _insert(id, 0)


func pop() -> void:
	if not _stack.is_empty():
		remove(_stack.back().id)


func replace(id: ScreenId.Value) -> void:
	pop()
	push(id)


func remove(id: ScreenId.Value) -> void:
	var index := _index(id)
	if index < 0:
		return
	var entry := _stack[index]
	_stack.remove_at(index)
	entry.presenter.exit()
	entry.view.visible = false
	_settle()


## False when there is no screen to handle it.
func back() -> bool:
	if _stack.is_empty():
		return false
	var presenter := _stack.back().presenter as ScreenPresenter
	match presenter.back_behaviour():
		BackBehaviour.Value.POP:
			pop()
		BackBehaviour.Value.CONFIRM_QUIT:
			if confirm_quit.is_valid():
				confirm_quit.call()
		BackBehaviour.Value.CUSTOM:
			presenter.handle_back()
	return true


## For application quit.
func dispose() -> void:
	while not _stack.is_empty():
		pop()
	changed.dispose()


func _index(id: ScreenId.Value) -> int:
	for index in _stack.size():
		if _stack[index].id == id:
			return index
	return -1


func _insert(id: ScreenId.Value, at: int) -> bool:
	if holds(id):
		return false  # one of each, so a double tap opens one
	var view := _view(id)
	if view == null:
		_log.failure(ILog.Category.UI, ScreenId.Value.keys()[id], "no screen for it")
		return false
	var entry := Entry.new()
	entry.id = id
	entry.view = view
	entry.presenter = _factories[id][1].call(view)
	var layer := view.layer
	for index in at:
		if _stack[index].view.layer == ScreenLayer.Value.POPUPS:
			layer = ScreenLayer.Value.POPUPS
	var parent: Node = _parents[layer]
	if view.get_parent() == null:
		parent.add_child(view)
	elif view.get_parent() != parent:
		view.reparent(parent, false)
	_stack.insert(at, entry)
	# drawn in the order of the stack, also when a screen went in underneath
	for stacked in _stack:
		if stacked.view.get_parent() != null:
			stacked.view.get_parent().move_child(stacked.view, -1)
	view.visible = true
	# a script error in enter also reads as false
	if not entry.presenter.enter():
		_log.failure(ILog.Category.UI, ScreenId.Value.keys()[id], "could not be shown")
		remove(id)
		return false
	_settle()
	return true


func _view(id: ScreenId.Value) -> ScreenView:
	if not _views.has(id) and _factories.has(id):
		var made: ScreenView = _factories[id][0].call()
		if made != null:
			_views[id] = made
	return _views.get(id)


## Visible: the top screen, and under popups everything down to the first full screen.
func _settle() -> void:
	var showing := true
	for index in range(_stack.size() - 1, -1, -1):
		var view := _stack[index].view
		view.visible = showing
		showing = showing and view.layer == ScreenLayer.Value.POPUPS
	var modal: bool = not _stack.is_empty() and _stack.back().view.layer == ScreenLayer.Value.POPUPS
	if modal != _modal:
		_modal = modal
		if modal_changed.is_valid():
			modal_changed.call(modal)
	changed.publish(top())
