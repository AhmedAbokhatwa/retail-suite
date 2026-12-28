# Serial number lookup and validation for the POS.
# Reuses ERPNext data: Serial No, Stock Settings and get_auto_data.
import frappe
from erpnext.stock.doctype.batch.batch import get_batch_qty
from erpnext.stock.doctype.serial_and_batch_bundle.serial_and_batch_bundle import get_auto_data
from frappe import _
from frappe.utils import cint, flt, getdate


def _warehouse(pos_profile):
	frappe.has_permission("POS Profile", "read", doc=pos_profile, throw=True)
	return frappe.db.get_value("POS Profile", pos_profile, "warehouse")


def split_serials(value):
	return [s.strip() for s in (value or "").replace(",", "\n").split("\n") if s.strip()]


def _check(code, warehouse, item_code=None):
	row = frappe.db.get_value(
		"Serial No", code, ["name", "item_code", "warehouse", "status", "batch_no"], as_dict=True
	)
	if not row:
		return {
			"ok": False,
			"reason": "not_found",
			"serial_no": code,
			"message": _("Serial Number {0} does not exist").format(code),
		}

	result = {
		"ok": False,
		"type": "serial",
		"serial_no": row.name,
		"batch_no": row.batch_no,
		"item_code": row.item_code,
		"item_name": frappe.get_cached_value("Item", row.item_code, "item_name"),
		"in_warehouse": row.warehouse == warehouse,
		"status": row.status,
	}
	if item_code and row.item_code != item_code:
		result.update(
			reason="other_item",
			message=_("Serial Number {0} belongs to {1}").format(row.name, result["item_name"]),
		)
	elif row.status == "Delivered":
		result.update(reason="sold", message=_("Serial Number {0} is already sold").format(row.name))
	elif row.status != "Active":
		result.update(
			reason="inactive",
			message=_("Serial Number {0} is not available ({1})").format(row.name, _(row.status)),
		)
	elif row.warehouse != warehouse:
		result.update(
			reason="wrong_warehouse",
			message=_("Serial Number {0} is not in warehouse {1}").format(row.name, warehouse),
		)
	else:
		result.update(ok=True, message=_("Available"))
	return result


@frappe.whitelist()
def resolve_scan(code, pos_profile, item_code=None, mode="product"):
	"""Tell the POS what a scanned code is: a serial number or an item barcode."""
	code = (code or "").strip()
	warehouse = _warehouse(pos_profile)

	if mode != "serial" and not frappe.db.exists("Serial No", code):
		barcode = frappe.db.get_value("Item Barcode", {"barcode": code}, ["parent", "uom"], as_dict=True)
		if barcode:
			item = frappe.get_cached_doc("Item", barcode.parent)
			if item_code and item.name != item_code:
				return {
					"ok": False,
					"reason": "other_item",
					"message": _("Barcode belongs to {0}").format(item.item_name),
				}
			return {
				"ok": True,
				"type": "barcode",
				"item_code": item.name,
				"item_name": item.item_name,
				"uom": barcode.uom,
				"has_serial_no": item.has_serial_no,
			}
		batch = frappe.db.get_value("Batch", code, ["item", "disabled", "expiry_date"], as_dict=True)
		if batch:
			item = frappe.get_cached_doc("Item", batch.item)
			if batch.disabled or (batch.expiry_date and batch.expiry_date <= getdate()):
				return {
					"ok": False,
					"reason": "inactive",
					"message": _("Batch {0} is expired or disabled").format(code),
				}
			return {
				"ok": True,
				"type": "batch",
				"item_code": item.name,
				"item_name": item.item_name,
				"batch_no": code,
				"has_serial_no": item.has_serial_no,
			}
		return {"ok": False, "reason": "not_found", "message": _("Code {0} was not found").format(code)}

	return _check(code, warehouse, item_code)


@frappe.whitelist()
def validate_serials(serial_nos, pos_profile, item_code):
	"""Bulk assignment: check many serial numbers in one request."""
	warehouse = _warehouse(pos_profile)
	codes = list(dict.fromkeys(split_serials(serial_nos)))[:500]
	return [_check(code, warehouse, item_code) for code in codes]


@frappe.whitelist()
def get_available_serials(pos_profile, item_code, search="", limit=100, batch_no=None):
	filters = {"item_code": item_code, "status": "Active", "warehouse": _warehouse(pos_profile)}
	if batch_no:
		filters["batch_no"] = batch_no
	if search:
		filters["name"] = ["like", f"%{search}%"]
	return frappe.get_all(
		"Serial No", filters=filters, pluck="name", order_by="creation asc", limit=min(cint(limit), 500)
	)


@frappe.whitelist()
def get_available_batches(pos_profile, item_code):
	"""Batches with stock in the POS warehouse, not disabled or expired."""
	rows = []
	for batch in get_batch_qty(item_code=item_code, warehouse=_warehouse(pos_profile)) or []:
		if batch.qty <= 0 or not batch.batch_no:
			continue
		disabled, expiry = frappe.get_cached_value("Batch", batch.batch_no, ["disabled", "expiry_date"])
		if not disabled and (not expiry or expiry > getdate()):
			rows.append({"batch_no": batch.batch_no, "qty": batch.qty, "expiry_date": expiry})
	return rows


@frappe.whitelist()
def auto_fetch_serials(pos_profile, item_code, qty, exclude=None, batch_no=None):
	"""ERPNext Auto Fetch, using the FIFO / LIFO / Expiry rule in Stock Settings."""
	exclude = set(split_serials(exclude))
	rows = get_auto_data(
		item_code=item_code,
		warehouse=_warehouse(pos_profile),
		qty=cint(qty) + len(exclude),
		has_serial_no=1,
		has_batch_no=1 if batch_no else 0,
		batches=[batch_no] if batch_no else None,
		based_on=frappe.db.get_single_value("Stock Settings", "pick_serial_and_batch_based_on") or "FIFO",
	)
	return [r.serial_no for r in rows or [] if r.serial_no not in exclude][: cint(qty)]


def validate_invoice_serials(invoice_doc):
	"""Stop a sale that has missing, repeated or unavailable serial numbers."""
	if invoice_doc.get("is_return"):
		return

	seen = set()
	for row in invoice_doc.items:
		if row.serial_and_batch_bundle:
			continue
		has_serial_no, has_batch_no = frappe.get_cached_value(
			"Item", row.item_code, ["has_serial_no", "has_batch_no"]
		)
		if not has_serial_no:
			continue

		serials = split_serials(row.serial_no)
		required = cint(round(flt(row.qty) * flt(row.conversion_factor or 1)))
		if len(serials) != required:
			frappe.throw(
				_("Row {0}: {1} needs {2} serial numbers, {3} selected").format(
					row.idx, row.item_name, required, len(serials)
				)
			)

		for serial_no in serials:
			if serial_no in seen:
				frappe.throw(_("Serial Number {0} is used more than once").format(serial_no))
			seen.add(serial_no)
			result = _check(serial_no, row.warehouse, row.item_code)
			if not result["ok"]:
				frappe.throw(result["message"])
			if has_batch_no and result["batch_no"] != row.batch_no:
				frappe.throw(
					_("Row {0}: Serial Number {1} is not in batch {2}").format(
						row.idx, serial_no, row.batch_no or "-"
					)
				)
