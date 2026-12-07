extends Node
## Localization (autoload)
## Arabic-first string table loaded from res://data/locales.json.
## Arabic is the default language and sets the RTL layout direction.

const LOCALES_PATH := "res://data/locales.json"
const SUPPORTED := ["ar", "en"]

var language: String = "ar"
var _strings: Dictionary = {}


func _ready() -> void:
	_load_strings()
	set_language(String(SettingsManager.language))


func _load_strings() -> void:
	var file := FileAccess.open(LOCALES_PATH, FileAccess.READ)
	if file == null:
		push_error("Localization: res://data/locales.json missing")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		_strings = parsed


func set_language(lang: String) -> void:
	if not lang in SUPPORTED:
		lang = "ar"
	language = lang
	SettingsManager.language = lang
	var is_rtl := lang == "ar"
	get_tree().root.text_direction = Control.TEXT_DIRECTION_RTL if is_rtl else Control.TEXT_DIRECTION_LTR
	get_tree().root.layout_direction = Control.LAYOUT_DIRECTION_RTL if is_rtl else Control.LAYOUT_DIRECTION_LTR
	TranslationServer.set_locale(lang)


func toggle_language() -> void:
	set_language("en" if language == "ar" else "ar")
	SettingsManager.save_settings()


## t("hud.reload") -> localized string, falls back to English then to the key.
func t(key: String) -> String:
	var table: Dictionary = _strings.get(language, {})
	if table.has(key):
		return String(table[key])
	var fallback: Dictionary = _strings.get("en", {})
	if fallback.has(key):
		return String(fallback[key])
	return key


func is_rtl() -> bool:
	return language == "ar"


## Bind a Control to a translation key and refresh it on language change.
func bind_label(label: Control, key: String) -> void:
	label.set_meta("loc_key", key)
	if label is Label or label is Button:
		label.text = t(key)
	settings_changed_redraw(label)


func settings_changed_redraw(_label: Control) -> void:
	pass
