class_name KeyLabel
extends Label
## A label that shows the text of a key.

@export var text_key := ""


func bind(texts: ITextSource) -> void:
	text = texts.text_for(text_key)
