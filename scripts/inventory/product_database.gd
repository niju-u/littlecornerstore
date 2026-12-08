class_name ProductDatabase
extends RefCounted
## The one product database (CLAUDE.md sections 4 and 4A). Read-only, loaded from
## data/products/*.json and data/store/shelf_types.json.
##
## Products are plain Dictionaries with the fields documented in products.json.
## Shelf compatibility is derived, not stored per product: a product fits every
## shelf type whose "categories" list contains the product's category.
## Stock levels never live here; InventoryManager tracks where units are.

const PRODUCTS_PATH := "res://data/products/products.json"
const CATEGORIES_PATH := "res://data/products/categories.json"
const SHELF_TYPES_PATH := "res://data/store/shelf_types.json"
const ICONS_PATH := "res://assets/items/product_icons.png"
const MINIS_PATH := "res://assets/items/product_minis.png"
const ICON_SIZE := 16
const MINI_SIZE := Vector2i(5, 7)

static var _products: Dictionary = {}
static var _order: Array[String] = []
static var _categories: Dictionary = {}       # category id -> entry
static var _category_order: Array[String] = []
static var _subcategories: Dictionary = {}    # subcategory id -> {"id", "name", "category"}
static var _storage_types: Dictionary = {}
static var _shelf_types: Dictionary = {}
static var _icon_cache: Dictionary = {}


static func _ensure_loaded() -> void:
	if not _products.is_empty():
		return
	var products: Variant = JSON.parse_string(FileAccess.get_file_as_string(PRODUCTS_PATH))
	var categories: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATEGORIES_PATH))
	var shelf_types: Variant = JSON.parse_string(FileAccess.get_file_as_string(SHELF_TYPES_PATH))
	if not (products is Dictionary and categories is Dictionary and shelf_types is Dictionary):
		push_error("ProductDatabase: could not read product data")
		return
	_storage_types = categories.get("storage_types", {})
	for cat: Dictionary in categories["categories"]:
		var cid := str(cat["id"])
		_categories[cid] = cat
		_category_order.append(cid)
		for sub: Dictionary in cat.get("subcategories", []):
			_subcategories[str(sub["id"])] = {"id": str(sub["id"]), "name": str(sub["name"]), "category": cid}
	_shelf_types = shelf_types["shelf_types"]
	for entry: Dictionary in products["products"]:
		_products[str(entry["id"])] = entry
		_order.append(str(entry["id"]))
	for problem in validate():
		push_error("ProductDatabase: " + problem)


static func has_product(product_id: String) -> bool:
	_ensure_loaded()
	return _products.has(product_id)


## The product's data, or an empty Dictionary for unknown ids.
static func get_product(product_id: String) -> Dictionary:
	_ensure_loaded()
	return _products.get(product_id, {})


## All product ids in file order.
static func get_ids() -> Array[String]:
	_ensure_loaded()
	return _order.duplicate()


static func get_product_name(product_id: String) -> String:
	return str(get_product(product_id).get("name", product_id))


static func get_category(product_id: String) -> String:
	return str(get_product(product_id).get("category", ""))


static func get_price(product_id: String) -> int:
	var p := get_product(product_id)
	var promo: Variant = p.get("promo_price")
	return int(promo) if promo != null else int(p.get("price", 0))


static func get_cost(product_id: String) -> int:
	return int(get_product(product_id).get("cost", 0))


static func get_case_size(product_id: String) -> int:
	return maxi(1, int(get_product(product_id).get("case_size", 1)))


static func get_max_stack(product_id: String) -> int:
	return maxi(1, int(get_product(product_id).get("max_stack", 1)))


## The product's subcategory id (e.g. "chips").
static func get_subcategory(product_id: String) -> String:
	return str(get_product(product_id).get("subcategory", ""))


## Storage requirement id: "ambient", "chilled" or "frozen".
static func get_storage(product_id: String) -> String:
	return str(get_product(product_id).get("storage", "ambient"))


static func get_description(product_id: String) -> String:
	return str(get_product(product_id).get("description", ""))


# ---------------------------------------------------------------- categories
## Main category ids in data order.
static func get_category_ids() -> Array[String]:
	_ensure_loaded()
	return _category_order.duplicate()


static func has_category(category_id: String) -> bool:
	_ensure_loaded()
	return _categories.has(category_id)


static func get_category_name(category_id: String) -> String:
	_ensure_loaded()
	return str(_categories.get(category_id, {}).get("name", category_id))


## The short word on a shelf sign for a category (its name in capitals when none is set).
static func get_category_sign(category_id: String) -> String:
	_ensure_loaded()
	return str(_categories.get(category_id, {}).get("sign", get_category_name(category_id).to_upper()))


## The sign board colour for a category.
static func get_category_color(category_id: String) -> Color:
	_ensure_loaded()
	return Color(str(_categories.get(category_id, {}).get("sign_color", "#6a6f86")))


## Subcategory ids of a main category, in data order.
static func get_subcategory_ids(category_id: String) -> Array[String]:
	_ensure_loaded()
	var ids: Array[String] = []
	for sub: Dictionary in _categories.get(category_id, {}).get("subcategories", []):
		ids.append(str(sub["id"]))
	return ids


static func has_subcategory(subcategory_id: String) -> bool:
	_ensure_loaded()
	return _subcategories.has(subcategory_id)


static func get_subcategory_name(subcategory_id: String) -> String:
	_ensure_loaded()
	return str(_subcategories.get(subcategory_id, {}).get("name", subcategory_id))


## The main category a subcategory belongs to ("" if unknown).
static func get_subcategory_parent(subcategory_id: String) -> String:
	_ensure_loaded()
	return str(_subcategories.get(subcategory_id, {}).get("category", ""))


static func get_storage_name(storage_id: String) -> String:
	_ensure_loaded()
	return str(_storage_types.get(storage_id, storage_id))


## Products in a category (and optionally one subcategory), in data order. An empty
## category means every product. from_ids limits the search to those products.
static func filter_products(category_id: String = "", subcategory_id: String = "", from_ids: Array = []) -> Array[String]:
	_ensure_loaded()
	var result: Array[String] = []
	for pid in (from_ids if not from_ids.is_empty() else _order):
		var p: Dictionary = _products.get(str(pid), {})
		if p.is_empty():
			continue
		if category_id != "" and p.get("category") != category_id:
			continue
		if subcategory_id != "" and p.get("subcategory") != subcategory_id:
			continue
		result.append(str(pid))
	return result


## Main categories that have at least one of the given products, in data order.
static func categories_of(product_ids: Array) -> Array[String]:
	var result: Array[String] = []
	for cid in get_category_ids():
		for pid in product_ids:
			if get_category(str(pid)) == cid:
				result.append(cid)
				break
	return result


## Data mistakes as readable sentences; empty when everything is consistent.
static func validate() -> Array[String]:
	_ensure_loaded()
	var problems: Array[String] = []
	var seen_subs := {}
	for cid in _category_order:
		for sid in get_subcategory_ids(cid):
			if seen_subs.has(sid):
				problems.append("subcategory '%s' is used by two categories" % sid)
			seen_subs[sid] = true
	for pid in _order:
		var p: Dictionary = _products[pid]
		var cat := str(p.get("category", ""))
		var sub := str(p.get("subcategory", ""))
		if not _categories.has(cat):
			problems.append("%s: unknown category '%s'" % [pid, cat])
		if not _subcategories.has(sub):
			problems.append("%s: unknown subcategory '%s'" % [pid, sub])
		elif _subcategories[sub]["category"] != cat:
			problems.append("%s: subcategory '%s' is not part of '%s'" % [pid, sub, cat])
		if not _storage_types.has(str(p.get("storage", ""))):
			problems.append("%s: unknown storage '%s'" % [pid, p.get("storage")])
	for type_id: String in _shelf_types:
		for cid: Variant in _shelf_types[type_id].get("categories", []):
			if not _categories.has(str(cid)):
				problems.append("shelf type %s: unknown category '%s'" % [type_id, cid])
		for sid: Variant in _shelf_types[type_id].get("subcategories", []):
			if not _subcategories.has(str(sid)):
				problems.append("shelf type %s: unknown subcategory '%s'" % [type_id, sid])
		for st: Variant in _shelf_types[type_id].get("storage", ["ambient"]):
			if not _storage_types.has(str(st)):
				problems.append("shelf type %s: unknown storage '%s'" % [type_id, st])
	return problems


static func get_shelf_types() -> Dictionary:
	_ensure_loaded()
	return _shelf_types


static func has_shelf_type(shelf_type: String) -> bool:
	_ensure_loaded()
	return _shelf_types.has(shelf_type)


static func get_shelf_type_name(shelf_type: String) -> String:
	_ensure_loaded()
	return str(_shelf_types.get(shelf_type, {}).get("name", shelf_type))


## True when the shelf type accepts the product (category or subcategory, and storage).
static func fits_shelf(product_id: String, shelf_type: String) -> bool:
	return shelf_refusal(product_id, shelf_type) == ""


## Why a shelf can't hold a product ("" when it can). Uses the shelf type's data and,
## when the player chose one while placing the shelf, its category (section 4B): then
## only that category fits, and the type's storage rule still applies. A shelf's
## display name never affects this.
static func shelf_refusal(product_id: String, shelf_type: String, category: String = "") -> String:
	_ensure_loaded()
	var shelf: Dictionary = _shelf_types.get(shelf_type, {})
	var p := get_product(product_id)
	if shelf.is_empty() or p.is_empty():
		return "This shelf cannot hold this product."
	if category != "":
		if p.get("category") != category:
			return "This shelf cannot hold this product. (It's set to %s.)" % get_category_name(category)
	elif not (shelf.get("categories", []).has(p.get("category")) or shelf.get("subcategories", []).has(p.get("subcategory"))):
		return "This shelf cannot hold this product."
	var storage := get_storage(product_id)
	if not shelf.get("storage", ["ambient"]).has(storage):
		return "This shelf cannot hold this product. (%s: %s)" % [get_product_name(product_id), get_storage_name(storage).to_lower()]
	return ""


## Accepted categories and subcategories of a shelf type, as display names.
static func get_shelf_type_accepts(shelf_type: String) -> Array[String]:
	_ensure_loaded()
	var names: Array[String] = []
	var shelf: Dictionary = _shelf_types.get(shelf_type, {})
	for cid: Variant in shelf.get("categories", []):
		names.append(get_category_name(str(cid)))
	for sid: Variant in shelf.get("subcategories", []):
		names.append(get_subcategory_name(str(sid)))
	return names


## Every shelf type this product can be placed on (its shelf compatibility).
static func get_compatible_shelf_types(product_id: String) -> Array[String]:
	_ensure_loaded()
	var result: Array[String] = []
	for shelf_type: String in _shelf_types:
		if fits_shelf(product_id, shelf_type):
			result.append(shelf_type)
	return result


## 16x16 icon for menus, the HUD and box labels.
static func get_icon(product_id: String) -> Texture2D:
	return _frame(product_id, ICONS_PATH, Vector2i(ICON_SIZE, ICON_SIZE), "icon")


## Small sprite drawn once per unit on shelves.
static func get_mini(product_id: String) -> Texture2D:
	return _frame(product_id, MINIS_PATH, MINI_SIZE, "mini")


static func _frame(product_id: String, path: String, size: Vector2i, kind: String) -> Texture2D:
	var key := kind + ":" + product_id
	if _icon_cache.has(key):
		return _icon_cache[key]
	var sheet := load(path) as Texture2D
	if sheet == null or not has_product(product_id):
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(Vector2(int(get_product(product_id).get("icon", 0)) * size.x, 0), Vector2(size))
	_icon_cache[key] = atlas
	return atlas
