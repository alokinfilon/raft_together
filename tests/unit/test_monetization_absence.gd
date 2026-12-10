extends "res://tests/test_case.gd"
## Phases 27 and 28: the game sells nothing and shows no advertising. Decisions 0027 and 0028.

const ProjectFiles := preload("res://tools/checks/project_files.gd")

## Whole words only, so event "subscription" never counts. Player text is scanned as well.
## "coin" is allowed: coins are a score picked up in a run (decision 0027, amended).
const WORDS := "admob|applovin|ironsource|unityads|adjust_sdk|billing|iap|wallet|currency|gems?|purchase[sd]?" \
		+ "|premium|advertis[a-z]*|banner_ad|interstitial|rewarded_ad|loot_?box"
const FORBIDDEN_PERMISSIONS := ["INTERNET", "ACCESS_NETWORK_STATE", "AD_ID", "BILLING", "ACCESS_FINE_LOCATION",
		"READ_PHONE_STATE", "GET_ACCOUNTS"]


func _hits(files: Dictionary) -> PackedStringArray:
	var found := PackedStringArray()
	var words := RegEx.create_from_string("(?i)(?<![a-z0-9_])(" + WORDS + ")(?![a-z0-9_])")
	for path: String in files:
		if path.begins_with("tests/") or path.begins_with("tools/") or path.begins_with("docs/"):
			continue
		var match_found := words.search(files[path])
		if match_found != null:
			found.append("%s: '%s'" % [path, match_found.get_string()])
	return found


func _shipped_files() -> Dictionary:
	var files := ProjectFiles.read()
	files["data/text/text.csv"] = FileAccess.get_file_as_string("res://data/text/text.csv")
	return files


func test_no_billing_wallet_or_advertising_word_ships() -> void:
	equal(_hits(_shipped_files()), PackedStringArray(), "monetization words")


func test_the_scan_catches_what_it_should() -> void:
	for sample: String in ["var wallet := 0", "# banner_ad", "Buy premium", "AdMob", "currency = 5", "Gems"]:
		check(_hits({"src/x.gd": sample}).size() == 1, "not caught: " + sample)
	check(_hits({"src/x.gd": "var subscription := 1"}).is_empty(), "event subscriptions are not a purchase")


func test_no_third_party_code_or_android_plugin_is_present() -> void:
	check(not DirAccess.dir_exists_absolute("res://addons"), "an addons folder appeared; it needs a register entry")
	check(not DirAccess.dir_exists_absolute("res://android"), "a custom Android template appeared")
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	for permission: String in FORBIDDEN_PERMISSIONS:
		check(not presets.contains("permissions/" + permission.to_lower() + "=true"), "permission " + permission)
	check(not presets.contains("gradle_build/use_gradle_build=true"), "a Gradle build can pull in libraries")


func test_the_profile_holds_no_currency_or_entitlement_field() -> void:
	var fields := PackedStringArray()
	for property: Dictionary in PlayerProfile.new().get_property_list():
		fields.append(String(property.name))
	for name: String in fields:
		check(RegEx.create_from_string("(?i)coin|gem|wallet|currency|entitle|purchase|premium").search(name) == null,
			"profile field " + name)
