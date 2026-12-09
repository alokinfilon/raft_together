extends "res://tests/test_case.gd"
## Procedural sound bank and AudioPlayerService behaviour.

const RecordingLog := preload("res://tests/support/recording_log.gd")


func test_sound_bank_has_all_cues_with_valid_waves() -> void:
	var bank := ProceduralSoundBank.new()
	for cue: String in ["ui.click", "ui.back", "run.countdown", "run.go", "run.checkpoint",
			"run.win", "run.lose", "hazard.block", "hazard.sweeper", "hazard.outofbounds",
			"pickup.energy", "raft.thrust", "music.menu", "music.run"]:
		check(bank.has_cue(cue), "has " + cue)
		var stream := bank.stream_for(cue)
		check(stream != null and not stream.data.is_empty(), "non-empty " + cue)
	equal(bank.stream_for("raft.thrust").loop_mode, AudioStreamWAV.LOOP_FORWARD, "thrust loops")
	equal(bank.stream_for("music.menu").loop_mode, AudioStreamWAV.LOOP_FORWARD, "menu music loops")
	equal(bank.stream_for("music.run").loop_mode, AudioStreamWAV.LOOP_FORWARD, "run music loops")
	equal(bank.stream_for("ui.click").loop_mode, AudioStreamWAV.LOOP_DISABLED, "sfx does not loop")


func test_audio_service_plays_warns_once_and_disposes_cleanly() -> void:
	var log := RecordingLog.new()
	var host := Node.new()
	spawned.append(host)
	tree.root.add_child(host)
	var service := AudioPlayerService.new(log)
	service.start(host)
	equal(host.get_child_count(), 1, "AudioHost added")
	service.play_sfx("ui.click")
	service.play_music("music.menu")
	service.set_thrusting(true)
	service.set_thrusting(false)
	service.stop_music()
	service.play_sfx("missing.cue")
	service.play_sfx("missing.cue")
	var warnings := 0
	for line in log.lines:
		if line.contains("Missing audio cue: missing.cue"):
			warnings += 1
	equal(warnings, 1, "missing cue warned once")
	service.dispose()
	equal(host.get_child_count(), 0, "AudioHost removed on dispose")
