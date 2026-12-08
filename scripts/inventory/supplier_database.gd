class_name SupplierDatabase
extends RefCounted
## Read-only supplier data from data/suppliers/suppliers.json (CLAUDE.md section 4).

const SUPPLIERS_PATH := "res://data/suppliers/suppliers.json"

static var _suppliers: Dictionary = {}
static var _order: Array[String] = []


static func _ensure_loaded() -> void:
	if not _suppliers.is_empty():
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SUPPLIERS_PATH))
	if not (data is Dictionary):
		push_error("SupplierDatabase: could not read %s" % SUPPLIERS_PATH)
		return
	for entry: Dictionary in data["suppliers"]:
		_suppliers[str(entry["id"])] = entry
		_order.append(str(entry["id"]))


static func has_supplier(supplier_id: String) -> bool:
	_ensure_loaded()
	return _suppliers.has(supplier_id)


static func get_supplier(supplier_id: String) -> Dictionary:
	_ensure_loaded()
	return _suppliers.get(supplier_id, {})


static func get_ids() -> Array[String]:
	_ensure_loaded()
	return _order.duplicate()


static func get_products(supplier_id: String) -> Array:
	return get_supplier(supplier_id).get("products", [])


static func sells(supplier_id: String, product_id: String) -> bool:
	return get_products(supplier_id).has(product_id)
