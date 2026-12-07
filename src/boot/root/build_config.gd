class_name BuildConfig
extends Resource
## Stamped by the build script, read only at run time. Never holds a secret.

@export var channel := "editor"
@export var log_level: ILog.Level = ILog.Level.INFO
@export var version := "0.0.0"
@export var commit := "none"

@export_group("Deadlines in seconds (initial targets)")
@export var short_stage := 0.5
@export var profile_stage := 3.0
@export var content_stage := 1.5
@export var shell_stage := 2.0
@export var consent_stage := 1.0
@export var adapter := 2.0
@export var scene_load := 10.0

@export_group("Run, until Phase 7 moves it into the rules")
@export var countdown_ticks := 100

const DEADLINES: Array[StringName] = [&"short_stage", &"profile_stage", &"content_stage",
	&"shell_stage", &"consent_stage", &"adapter", &"scene_load"]


## A copy in which unusable deadlines carry the shipped default. Their names go into `replaced`.
func checked(replaced: Array[StringName]) -> BuildConfig:
	var copy: BuildConfig = duplicate()
	var shipped := BuildConfig.new()
	for property: StringName in DEADLINES:
		var seconds: float = copy.get(property)
		if not (seconds > 0.0 and is_finite(seconds)):
			copy.set(property, shipped.get(property))
			replaced.append(property)
	return copy
