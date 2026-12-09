class_name AudioPlayerService
extends IAudio
## Pool of AudioStreamPlayers for UI/run SFX, music, and continuous thrust loop.

const SFX_POOL_SIZE := 6

var _log: ILog
var _bank: ProceduralSoundBank
var _host: Node
var _sfx: Array[AudioStreamPlayer] = []
var _next_sfx := 0
var _music: AudioStreamPlayer
var _thrust: AudioStreamPlayer
var _current_music := ""
var _thrusting := false
var _missing_logged := {}


func _init(log: ILog) -> void:
	_log = log


func start(host: Node) -> void:
	if _host != null or host == null:
		return
	_bank = ProceduralSoundBank.new()
	_host = Node.new()
	_host.name = "AudioHost"
	_host.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(_host)

	for i in SFX_POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.name = "Sfx%d" % i
		_host.add_child(player)
		_sfx.append(player)

	_music = AudioStreamPlayer.new()
	_music.name = "Music"
	_host.add_child(_music)

	_thrust = AudioStreamPlayer.new()
	_thrust.name = "Thrust"
	_thrust.stream = _bank.stream_for("raft.thrust")
	_host.add_child(_thrust)
	_log.write(ILog.Category.AUDIO, ILog.Level.INFO, "Audio ready (%d sfx players)" % SFX_POOL_SIZE)


func play_sfx(cue: String) -> void:
	if _host == null or _bank == null or cue.is_empty():
		return
	var stream := _bank.stream_for(cue)
	if stream == null:
		_warn_missing(cue)
		return
	var player := _sfx[_next_sfx]
	_next_sfx = (_next_sfx + 1) % _sfx.size()
	player.stream = stream
	player.play()


func play_music(cue: String) -> void:
	if _host == null or _bank == null or cue.is_empty():
		return
	if cue == _current_music and _music.playing:
		return
	var stream := _bank.stream_for(cue)
	if stream == null:
		_warn_missing(cue)
		return
	_current_music = cue
	_music.stream = stream
	_music.play()


func stop_music() -> void:
	_current_music = ""
	if _music != null:
		_music.stop()


func set_thrusting(active: bool) -> void:
	if _thrusting == active:
		return
	_thrusting = active
	if _thrust == null:
		return
	if active:
		if not _thrust.playing:
			_thrust.play()
	else:
		_thrust.stop()


func dispose() -> void:
	_thrusting = false
	_current_music = ""
	_sfx.clear()
	_music = null
	_thrust = null
	if _host != null:
		if _host.get_parent() != null:
			_host.get_parent().remove_child(_host)
		_host.queue_free()
		_host = null
	_bank = null


func _warn_missing(cue: String) -> void:
	if _missing_logged.has(cue):
		return
	_missing_logged[cue] = true
	_log.write(ILog.Category.AUDIO, ILog.Level.WARNING, "Missing audio cue: %s" % cue)
