extends "res://tests/test_case.gd"
## The tuning data becomes the rules of a run, every field of it.

const PATH := "res://data/tuning/tuning_default.tres"


func test_the_shipped_tuning_is_usable() -> void:
	var tuning := load(PATH) as TuningProfile
	equal(tuning.problems(), PackedStringArray(), "no problems")
	equal(tuning.id, "tuning.default", "id")


func test_every_rule_comes_from_the_profile() -> void:
	var tuning := TuningProfile.new()
	var changed := {&"countdown_seconds": 1.0, &"recovery_seconds": 2.0, &"attempt_limit": 4,
		&"win_beats_fail": false, &"energy_max": 90.0, &"energy_start": 80.0,
		&"thrust_drain_per_second": 7.0, &"passive_regen_per_second": 6.0,
		&"regen_delay_seconds": 0.25, &"min_energy_to_thrust": 3.0, &"empty_energy_ends_run": true}
	for property: StringName in changed:
		tuning.set(property, changed[property])
	var rules := tuning.to_rules()
	var mapped := 0
	for entry: Dictionary in rules.get_property_list():
		if entry.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var property := StringName(entry.name)
			check(changed.has(property), "RunRules.%s is not covered here" % property)
			equal(rules.get(property), changed.get(property), property)
			mapped += 1
	equal(mapped, changed.size(), "all fields")


func test_a_profile_without_an_id_or_with_bad_values_is_refused() -> void:
	var tuning := TuningProfile.new()
	tuning.energy_max = 0.0
	check(tuning.problems().size() >= 2, str(tuning.problems()))
