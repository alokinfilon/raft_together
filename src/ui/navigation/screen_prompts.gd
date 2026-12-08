class_name ScreenPrompts
extends RefCounted
## Messages and yes-or-no questions, one at a time; a second waits its turn.


class Request extends RefCounted:
	var screen: ScreenId.Value
	var key: String
	var on_yes := Callable()


## The one on screen, or null.
var current: Request

var _router: ScreenRouter
var _waiting: Array[Request] = []


func _init(router: ScreenRouter) -> void:
	_router = router


## on_closed is called when the player has seen it.
func notice(key: String, on_closed := Callable()) -> void:
	_ask(ScreenId.Value.NOTICE, key, on_closed)


func confirm(key: String, on_yes: Callable) -> void:
	_ask(ScreenId.Value.CONFIRM, key, on_yes)


## Empty when nothing is shown.
func showing() -> String:
	return current.key if current != null else ""


func answer(yes: bool) -> void:
	if current == null:
		return
	var done := current
	current = null
	_router.remove(done.screen)
	if yes and done.on_yes.is_valid():
		done.on_yes.call()
	_next()


func _ask(screen: ScreenId.Value, key: String, on_yes: Callable) -> void:
	for request: Request in _waiting + ([current] if current != null else []):
		if request.key == key:
			return
	var request := Request.new()
	request.screen = screen
	request.key = key
	request.on_yes = on_yes
	_waiting.append(request)
	_next()


func _next() -> void:
	while current == null and not _waiting.is_empty():
		current = _waiting.pop_front()
		if not _router.push(current.screen):
			current = null
