class_name ProceduralSoundBank
extends RefCounted
## Generates lightweight 16-bit mono PCM WAV streams for all game audio cues.

const SAMPLE_RATE := 22050

var _streams: Dictionary = {}


func _init() -> void:
	_streams["ui.click"] = _tone_sequence([660.0], 0.045, 0.22, false)
	_streams["ui.back"] = _tone_sequence([440.0], 0.055, 0.20, false)
	_streams["run.countdown"] = _tone_sequence([523.25], 0.09, 0.25, false)
	_streams["run.go"] = _tone_sequence([523.25, 783.99], 0.16, 0.30, false)
	_streams["run.checkpoint"] = _tone_sequence([587.33, 880.0], 0.18, 0.28, false)
	_streams["run.win"] = _tone_sequence([523.25, 659.25, 783.99, 1046.5], 0.42, 0.30, false)
	_streams["run.lose"] = _tone_sequence([349.23, 293.66, 220.0], 0.42, 0.28, false)
	_streams["hazard.block"] = _noise_burst(0.18, 130.0, 0.35)
	_streams["hazard.sweeper"] = _noise_burst(0.20, 175.0, 0.35)
	_streams["hazard.outofbounds"] = _sweep(420.0, 140.0, 0.28, 0.30)
	_streams["pickup.energy"] = _tone_sequence([659.25, 987.77], 0.16, 0.28, false)
	_streams["raft.thrust"] = _thrust_loop(0.40, 0.18)
	_streams["music.menu"] = _music_loop([261.63, 329.63, 392.0, 329.63], 2.4, 0.10)
	_streams["music.run"] = _music_loop([293.66, 369.99, 440.0, 587.33], 2.0, 0.11)


func has_cue(cue: String) -> bool:
	return _streams.has(cue)


func stream_for(cue: String) -> AudioStreamWAV:
	return _streams.get(cue) as AudioStreamWAV


func _tone_sequence(freqs: Array[float], total_seconds: float, volume: float, loop: bool) -> AudioStreamWAV:
	var count := maxi(1, int(SAMPLE_RATE * total_seconds))
	var data := PackedByteArray()
	data.resize(count * 2)
	var note_len := maxi(1, count / maxi(1, freqs.size()))
	for i in count:
		var idx := mini(freqs.size() - 1, i / note_len)
		var freq := freqs[idx]
		var t := float(i) / float(SAMPLE_RATE)
		var env := 1.0 - float(i % note_len) / float(note_len)
		var sample := sin(TAU * freq * t) * volume * env
		_write_pcm16(data, i, sample)
	return _make_wav(data, loop)


func _sweep(start_hz: float, end_hz: float, seconds: float, volume: float) -> AudioStreamWAV:
	var count := maxi(1, int(SAMPLE_RATE * seconds))
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in count:
		var frac := float(i) / float(count)
		var freq := lerpf(start_hz, end_hz, frac)
		phase += TAU * freq / float(SAMPLE_RATE)
		var sample := sin(phase) * volume * (1.0 - frac)
		_write_pcm16(data, i, sample)
	return _make_wav(data, false)


func _noise_burst(seconds: float, base_hz: float, volume: float) -> AudioStreamWAV:
	var count := maxi(1, int(SAMPLE_RATE * seconds))
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 19019
	for i in count:
		var frac := float(i) / float(count)
		var t := float(i) / float(SAMPLE_RATE)
		var thud := sin(TAU * base_hz * (1.0 - 0.5 * frac) * t)
		var grit := rng.randf_range(-0.4, 0.4)
		var sample := (thud * 0.7 + grit * 0.3) * volume * (1.0 - frac)
		_write_pcm16(data, i, sample)
	return _make_wav(data, false)


func _thrust_loop(seconds: float, volume: float) -> AudioStreamWAV:
	var count := maxi(1, int(SAMPLE_RATE * seconds))
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var smooth := 0.0
	for i in count:
		var t := float(i) / float(SAMPLE_RATE)
		var rumble := sin(TAU * 75.0 * t) * 0.55 + sin(TAU * 112.5 * t) * 0.25
		smooth = lerpf(smooth, rng.randf_range(-1.0, 1.0), 0.15)
		var fade := minf(1.0, minf(float(i), float(count - 1 - i)) / 64.0)
		var sample := (rumble + smooth * 0.35) * volume * fade
		_write_pcm16(data, i, sample)
	return _make_wav(data, true)


func _music_loop(notes: Array[float], seconds: float, volume: float) -> AudioStreamWAV:
	var count := maxi(1, int(SAMPLE_RATE * seconds))
	var data := PackedByteArray()
	data.resize(count * 2)
	var note_len := maxi(1, count / maxi(1, notes.size()))
	for i in count:
		var idx := mini(notes.size() - 1, i / note_len)
		var freq := notes[idx]
		var t := float(i) / float(SAMPLE_RATE)
		var local := float(i % note_len) / float(note_len)
		var env := sin(PI * local)
		var wave := sin(TAU * freq * t) * 0.7 + sin(TAU * freq * 1.5 * t) * 0.3
		_write_pcm16(data, i, wave * volume * env)
	return _make_wav(data, true)


func _write_pcm16(data: PackedByteArray, index: int, value: float) -> void:
	var clamped := clampi(roundi(value * 32767.0), -32768, 32767)
	data.encode_s16(index * 2, clamped)


func _make_wav(data: PackedByteArray, loop: bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = data.size() / 2
	return wav
