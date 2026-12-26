import frappe


def execute():
	fields = [
		"posa_store_address",
		"posa_store_email",
		"posa_tax_id",
		"posa_store_phone",
		"posa_printer_ip",
		"posa_printer_port",
		"posa_printer_type",
		"posa_paper_size",
	]

	for fieldname in fields:
		frappe.db.set_value(
			"Custom Field",
			{"dt": "POS Profile", "fieldname": fieldname},
			"reqd",
			0,
		)

	frappe.clear_cache(doctype="POS Profile")
