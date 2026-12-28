import frappe


def execute():
	"""Tracking now follows the Item (Has Serial No / Has Batch No), not the POS Profile."""
	for fieldname in ("posa_search_serial_no", "posa_search_batch_no"):
		name = frappe.db.get_value("Custom Field", {"dt": "POS Profile", "fieldname": fieldname})
		if name:
			frappe.delete_doc("Custom Field", name, force=True)

	name = frappe.db.get_value("Custom Field", {"dt": "POS Profile", "fieldname": "posa_tax_inclusive"})
	if name:
		frappe.db.set_value("Custom Field", name, "insert_after", "posa_allow_submissions_in_background_job")

	frappe.clear_cache(doctype="POS Profile")
