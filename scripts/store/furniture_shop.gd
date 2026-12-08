class_name FurnitureShop
extends Interactable
## Henrik Dahl's furniture stall (CLAUDE.md section 4B). Talking to him opens a shop
## menu (StockingManager) listing the shelves in data/store/furniture_shop.json. Buying
## goes through StoreManager.buy_furniture: paid from business funds, delivered as a
## flat-pack box to Corner Stop with the next delivery.

const DATA_PATH := "res://data/store/furniture_shop.json"

static var _data: Dictionary = {}


static func get_data() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(DATA_PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file else null
		_data = parsed if parsed is Dictionary else {"name": "Furniture", "stock": []}
	return _data


## Furniture kinds for sale, in menu order.
static func get_stock() -> Array[String]:
	var out: Array[String] = []
	for kind: Variant in get_data().get("stock", []):
		if Furniture.get_kinds().has(str(kind)):
			out.append(str(kind))
	return out


func get_prompt_title() -> String:
	return str(get_data().get("owner", ""))
